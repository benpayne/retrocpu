;============================================================================
; Score Display for Snake Game
; File: score.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This file contains score rendering routines:
;   - DrawDigit: Render single digit (0-9) as 3x5 pixel pattern
;   - DrawScore: Convert score to decimal and display 3-digit score
;   - UpdateScore: Refresh score display (call after eating food)
;
; Score is displayed in the top-right corner of the screen.
; Each digit is 3 cells wide x 5 cells tall.
; We display a 3-digit score (000-255), which is sufficient for snake.
;============================================================================

.setcpu "6502"

.include "constants.inc"

;----------------------------------------------------------------------------
; Imports
;----------------------------------------------------------------------------
.import PlotCell

;----------------------------------------------------------------------------
; Exports
;----------------------------------------------------------------------------
.export DrawDigit
.export DrawScore
.export UpdateScore

;----------------------------------------------------------------------------
; Constants for score display
;----------------------------------------------------------------------------
; Score position: top-right corner
; 3 digits x 4 cells each (3 cells + 1 space) = 12 cells from right
; Grid is 80 wide, so start at X = 80 - 12 = 68
; Hundreds at X=68, Tens at X=72, Units at X=76
; (4 cells spacing: 3 wide + 1 gap)

SCORE_Y         = 1             ; Y position (top of screen, row 1)
SCORE_HUNDREDS_X = 68           ; X position for hundreds digit
SCORE_TENS_X    = 72            ; X position for tens digit
SCORE_UNITS_X   = 76            ; X position for units digit
DIGIT_WIDTH     = 3             ; Width of each digit in cells
DIGIT_HEIGHT    = 5             ; Height of each digit in cells

;----------------------------------------------------------------------------
; Zero page temporaries for digit drawing
; Using reserved area $06-$0F for subroutines (see constants.inc)
;----------------------------------------------------------------------------
digit_val       = $06           ; Current digit value (0-9)
digit_row       = $07           ; Current row (0-4)
digit_col       = $08           ; Current column (0-2)
digit_pattern   = $09           ; Current row's pattern byte
base_x          = $0A           ; Base X position
base_y          = $0B           ; Base Y position
pattern_idx     = $0C           ; Index into pattern data

; Temporaries for decimal conversion
hundreds        = $0D           ; Hundreds digit
tens            = $0E           ; Tens digit
units           = $0F           ; Units digit

;============================================================================
; CODE SEGMENT
;============================================================================
.segment "CODE"

;----------------------------------------------------------------------------
; DrawDigit - Draw a single digit at specified position
;----------------------------------------------------------------------------
; Draws a 3x5 cell digit pattern at the given grid position.
;
; Input:
;   A = digit value (0-9)
;   X = base X position (left edge of digit)
;   Y = base Y position (top edge of digit)
; Output: Digit drawn to screen
; Destroys: A, X, Y, zero page temps ($06-$0C)
;----------------------------------------------------------------------------
.proc DrawDigit
    ; Save parameters
    STA digit_val           ; digit value (0-9)
    STX base_x              ; base X position
    STY base_y              ; base Y position

    ; Calculate pattern table index: digit * 5
    ; (5 bytes per digit)
    ASL A                   ; * 2
    ASL A                   ; * 4
    CLC
    ADC digit_val           ; * 5
    STA pattern_idx         ; pattern table offset

    ; Initialize row counter
    LDA #0
    STA digit_row

@row_loop:
    ; Get pattern byte for this row
    LDA digit_row
    CLC
    ADC pattern_idx
    TAX
    LDA digit_patterns,X
    STA digit_pattern       ; Save pattern for this row

    ; Initialize column counter
    LDA #0
    STA digit_col

@col_loop:
    ; Determine if pixel is on or off
    ; Pattern bits: bit 2=col0, bit 1=col1, bit 0=col2
    LDA digit_pattern
    LDX digit_col

    ; Shift and mask based on column
    CPX #0
    BNE @check_col1
    ; Column 0: check bit 2
    LSR A
    LSR A
    JMP @check_bit

@check_col1:
    CPX #1
    BNE @check_col2
    ; Column 1: check bit 1
    LSR A
    JMP @check_bit

@check_col2:
    ; Column 2: check bit 0 (no shift needed)

@check_bit:
    AND #$01
    BEQ @draw_bg

    ; Pixel ON - use score color (bright green like head)
    LDA #COLOR_HEAD
    JMP @draw_cell

@draw_bg:
    ; Pixel OFF - use background color
    LDA #COLOR_BG

@draw_cell:
    ; A = color
    ; Calculate screen position:
    ; X = base_x + digit_col
    ; Y = base_y + digit_row

    PHA                     ; Save color

    LDA base_x
    CLC
    ADC digit_col
    TAX                     ; X register = screen X

    LDA base_y
    CLC
    ADC digit_row
    TAY                     ; Y register = screen Y

    PLA                     ; A = color
    JSR PlotCell            ; Draw the cell

    ; Next column
    INC digit_col
    LDA digit_col
    CMP #DIGIT_WIDTH        ; 3 columns
    BCC @col_loop

    ; Next row
    INC digit_row
    LDA digit_row
    CMP #DIGIT_HEIGHT       ; 5 rows
    BCC @row_loop

    RTS
.endproc

;----------------------------------------------------------------------------
; DrawScore - Display the current score
;----------------------------------------------------------------------------
; Converts score_lo to decimal and displays 3 digits.
; Score is limited to 0-255 (8-bit) for simplicity.
; Displays at fixed position in top-right corner.
;
; Input: None (uses score_lo)
; Output: Score displayed on screen
; Destroys: A, X, Y, zero page temps
;----------------------------------------------------------------------------
.proc DrawScore
    ; Convert score_lo to decimal (0-255)
    ; For snake, score rarely exceeds 255 (max snake length is 80)

    LDA score_lo

    ; Divide by 100 to get hundreds digit
    LDX #0                  ; Hundreds counter
@hundreds_loop:
    CMP #100
    BCC @done_hundreds
    SEC
    SBC #100
    INX
    JMP @hundreds_loop
@done_hundreds:
    STX hundreds            ; Save hundreds digit

    ; Divide remainder by 10 to get tens digit
    LDX #0                  ; Tens counter
@tens_loop:
    CMP #10
    BCC @done_tens
    SEC
    SBC #10
    INX
    JMP @tens_loop
@done_tens:
    STX tens                ; Save tens digit
    STA units               ; Remainder is units digit

    ; Draw hundreds digit
    LDA hundreds
    LDX #SCORE_HUNDREDS_X
    LDY #SCORE_Y
    JSR DrawDigit

    ; Draw tens digit
    LDA tens
    LDX #SCORE_TENS_X
    LDY #SCORE_Y
    JSR DrawDigit

    ; Draw units digit
    LDA units
    LDX #SCORE_UNITS_X
    LDY #SCORE_Y
    JSR DrawDigit

    RTS
.endproc

;----------------------------------------------------------------------------
; UpdateScore - Call this after eating food to update score display
;----------------------------------------------------------------------------
; Simply redraws the score. Call after incrementing score_lo/score_hi.
;
; Input: None
; Output: Score display updated
; Destroys: A, X, Y, temps
;----------------------------------------------------------------------------
.proc UpdateScore
    JMP DrawScore           ; Tail call optimization
.endproc

;============================================================================
; READ-ONLY DATA SEGMENT
;============================================================================
.segment "RODATA"

;----------------------------------------------------------------------------
; Digit Patterns - 3 columns x 5 rows per digit
;----------------------------------------------------------------------------
; Each byte represents one row of a digit.
; Bit 2 = left pixel, Bit 1 = center pixel, Bit 0 = right pixel
;
; Visual representation:
;   %111 = ###
;   %101 = # #
;   %100 = #
;   %010 =  #
;   %001 =   #
;   %110 = ##
;   %011 =  ##
;----------------------------------------------------------------------------
digit_patterns:
    ; Digit 0: ###
    ;          # #
    ;          # #
    ;          # #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %101      ; Row 1: # #
    .byte %101      ; Row 2: # #
    .byte %101      ; Row 3: # #
    .byte %111      ; Row 4: ###

    ; Digit 1:  #
    ;          ##
    ;           #
    ;           #
    ;          ###
    .byte %010      ; Row 0:  #
    .byte %110      ; Row 1: ##
    .byte %010      ; Row 2:  #
    .byte %010      ; Row 3:  #
    .byte %111      ; Row 4: ###

    ; Digit 2: ###
    ;            #
    ;          ###
    ;          #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %001      ; Row 1:   #
    .byte %111      ; Row 2: ###
    .byte %100      ; Row 3: #
    .byte %111      ; Row 4: ###

    ; Digit 3: ###
    ;            #
    ;          ###
    ;            #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %001      ; Row 1:   #
    .byte %111      ; Row 2: ###
    .byte %001      ; Row 3:   #
    .byte %111      ; Row 4: ###

    ; Digit 4: # #
    ;          # #
    ;          ###
    ;            #
    ;            #
    .byte %101      ; Row 0: # #
    .byte %101      ; Row 1: # #
    .byte %111      ; Row 2: ###
    .byte %001      ; Row 3:   #
    .byte %001      ; Row 4:   #

    ; Digit 5: ###
    ;          #
    ;          ###
    ;            #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %100      ; Row 1: #
    .byte %111      ; Row 2: ###
    .byte %001      ; Row 3:   #
    .byte %111      ; Row 4: ###

    ; Digit 6: ###
    ;          #
    ;          ###
    ;          # #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %100      ; Row 1: #
    .byte %111      ; Row 2: ###
    .byte %101      ; Row 3: # #
    .byte %111      ; Row 4: ###

    ; Digit 7: ###
    ;            #
    ;            #
    ;            #
    ;            #
    .byte %111      ; Row 0: ###
    .byte %001      ; Row 1:   #
    .byte %001      ; Row 2:   #
    .byte %001      ; Row 3:   #
    .byte %001      ; Row 4:   #

    ; Digit 8: ###
    ;          # #
    ;          ###
    ;          # #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %101      ; Row 1: # #
    .byte %111      ; Row 2: ###
    .byte %101      ; Row 3: # #
    .byte %111      ; Row 4: ###

    ; Digit 9: ###
    ;          # #
    ;          ###
    ;            #
    ;          ###
    .byte %111      ; Row 0: ###
    .byte %101      ; Row 1: # #
    .byte %111      ; Row 2: ###
    .byte %001      ; Row 3:   #
    .byte %111      ; Row 4: ###

;============================================================================
; End of score.s
;============================================================================
