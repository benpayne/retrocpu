;============================================================================
; Graphics Library for Snake Game
; File: graphics.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This library provides graphics initialization and palette management
; for the Snake game running in 4BPP graphics mode.
;============================================================================

.setcpu "6502"

.include "constants.inc"

.export InitGraphics
.export LoadPalette
.export ClearScreen
.export PlotCell

.import row_table

;============================================================================
; CODE SEGMENT
;============================================================================
.segment "CODE"

;----------------------------------------------------------------------------
; InitGraphics - Initialize graphics mode for Snake game
;----------------------------------------------------------------------------
; Sets up the GPU for 4BPP graphics mode (160x100 pixels, 16 colors)
; and loads the game color palette.
;
; Input: None
; Output: Graphics mode enabled, 4BPP mode set, palette loaded
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc InitGraphics
    ; Switch to graphics display mode
    LDA #$01
    STA DISPLAY_MODE        ; Enable graphics mode (bit 0 = 1)

    ; Set 4BPP graphics mode
    ; GPU_MODE: $00 = 1BPP, $01 = 2BPP, $02 = 4BPP
    LDA #$02
    STA GPU_MODE            ; 4BPP mode (160x100, 16 colors)

    ; Load the game color palette
    JSR LoadPalette

    RTS
.endproc

;----------------------------------------------------------------------------
; LoadPalette - Load the 8-color Snake game palette
;----------------------------------------------------------------------------
; Loads the predefined 8-color palette into GPU CLUT (Color Look-Up Table).
; Palette is stored in RODATA as sequential R, G, B triplets.
;
; Input: None
; Output: Palette entries 0-7 loaded
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc LoadPalette
    LDX #0                  ; Palette index counter (0-7)
    LDY #0                  ; Palette data offset

@loop:
    ; Set CLUT index for this color
    STX CLUT_INDEX

    ; Load and store Red component
    LDA palette_data,Y
    STA CLUT_DATA_R
    INY

    ; Load and store Green component
    LDA palette_data,Y
    STA CLUT_DATA_G
    INY

    ; Load and store Blue component
    LDA palette_data,Y
    STA CLUT_DATA_B
    INY

    ; Next palette entry
    INX
    CPX #8                  ; Loaded all 8 colors?
    BNE @loop

    RTS
.endproc

;--------------------------------------------
; ClearScreen - Fill screen with background color
; Input: None
; Output: Screen cleared to COLOR_BG
; Destroys: A, X, Y
;--------------------------------------------
.proc ClearScreen
    ; Set VRAM address to 0
    LDA #$00
    STA VRAM_ADDR_LO        ; $C100
    STA VRAM_ADDR_HI        ; $C101

    ; Enable burst mode for auto-increment
    LDA #$01
    STA VRAM_CTRL           ; $C103

    ; Color byte = $00 (color 0 in both nibbles for 4BPP)
    LDA #$00

    ; Write 8000 bytes (32 outer × 250 inner)
    LDY #32
@outer:
    LDX #250
@inner:
    STA VRAM_DATA           ; Write and auto-increment
    DEX
    BNE @inner
    DEY
    BNE @outer

    ; Disable burst mode
    LDA #$00
    STA VRAM_CTRL

    RTS
.endproc

;----------------------------------------------------------------------------
; PlotCell - Draw a 2x2 pixel cell at grid position
;----------------------------------------------------------------------------
; Draws a 2x2 pixel cell at the specified grid position with the given color.
; Grid is 80x50 cells, each cell is 2x2 pixels in the 160x100 4BPP framebuffer.
;
; Input:
;   X = grid x (0-79)
;   Y = grid y (0-49)
;   A = color (0-15)
; Output: Cell drawn to VRAM
; Destroys: A, X, Y, temp0, temp1, vram_ptr_lo, vram_ptr_hi
;----------------------------------------------------------------------------
.proc PlotCell
    ; Bounds check: skip if coordinates are out of range
    ; This prevents crashes from invalid coordinates (e.g., $FF after wrap)
    CPX #GRID_WIDTH
    BCS @skip           ; X >= 80, skip
    CPY #GRID_HEIGHT
    BCS @skip           ; Y >= 50, skip

    ; Save grid X coordinate
    STX temp0

    ; Create color byte (same color in both nibbles)
    AND #$0F            ; Mask to valid color
    STA temp1           ; Save color
    ASL A
    ASL A
    ASL A
    ASL A               ; Color << 4
    ORA temp1           ; (color << 4) | color
    STA temp1           ; Save color byte

    ; Look up row address: row_table[Y]
    TYA
    ASL A               ; Y * 2 (word index)
    TAY
    LDA row_table,Y     ; Low byte
    CLC
    ADC temp0           ; Add X
    STA vram_ptr_lo
    LDA row_table+1,Y   ; High byte
    ADC #$00            ; Add carry
    STA vram_ptr_hi

    ; Set VRAM address for row 0
    LDA vram_ptr_lo
    STA VRAM_ADDR_LO
    LDA vram_ptr_hi
    STA VRAM_ADDR_HI

    ; Write row 0 (top row of cell)
    LDA temp1
    STA VRAM_DATA

    ; Calculate row 1 address (add 80)
    LDA vram_ptr_lo
    CLC
    ADC #80
    STA VRAM_ADDR_LO
    LDA vram_ptr_hi
    ADC #$00
    STA VRAM_ADDR_HI

    ; Write row 1 (bottom row of cell)
    LDA temp1
    STA VRAM_DATA

@skip:
    RTS
.endproc

;============================================================================
; READ-ONLY DATA SEGMENT
;============================================================================
.segment "RODATA"

;----------------------------------------------------------------------------
; Palette Data - 8 colors for Snake game
;----------------------------------------------------------------------------
; Format: R, G, B triplets (4-bit values: 0-15)
;
; | Index | Purpose       | R  | G  | B  |
; |-------|---------------|----|----|-----|
; | 0     | Background    | 1  | 1  | 8   |
; | 1     | Snake head    | 0  | 15 | 0   |
; | 2     | Snake body    | 0  | 10 | 0   |
; | 3     | Food          | 15 | 0  | 0   |
; | 4     | Border/wall   | 8  | 8  | 8   |
; | 5     | Death flash 1 | 15 | 15 | 0   |
; | 6     | Death flash 2 | 15 | 8  | 0   |
; | 7     | Death flash 3 | 15 | 0  | 0   |
;----------------------------------------------------------------------------
palette_data:
    .byte 1, 1, 8           ; 0: Background (dark blue)
    .byte 0, 15, 0          ; 1: Snake head (bright green)
    .byte 0, 10, 0          ; 2: Snake body (green)
    .byte 15, 0, 0          ; 3: Food (red)
    .byte 8, 8, 8           ; 4: Border/wall (gray)
    .byte 15, 15, 0         ; 5: Death flash 1 (yellow)
    .byte 15, 8, 0          ; 6: Death flash 2 (orange)
    .byte 15, 0, 0          ; 7: Death flash 3 (red)

;============================================================================
; End of graphics.s
;============================================================================
