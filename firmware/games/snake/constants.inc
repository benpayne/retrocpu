;============================================================================
; Snake Game - Constants Include File
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This file defines all memory addresses, constants, and magic numbers
; used by the Snake game. Include this file in all game source files.
;============================================================================

;----------------------------------------------------------------------------
; Zero Page - Temporary Storage ($00-$0F)
;----------------------------------------------------------------------------

vram_ptr_lo     = $00           ; VRAM pointer low byte
vram_ptr_hi     = $01           ; VRAM pointer high byte
temp0           = $02           ; General temporary 0
temp1           = $03           ; General temporary 1
temp2           = $04           ; General temporary 2
temp3           = $05           ; General temporary 3
; $06-$0F reserved for subroutines

;----------------------------------------------------------------------------
; Zero Page - Game State ($10-$1F)
;----------------------------------------------------------------------------

snake_dir       = $10           ; Current direction (bitmask)
snake_len       = $11           ; Number of segments (1-80)
food_x          = $12           ; Food X coordinate (0-79)
food_y          = $13           ; Food Y coordinate (0-49)
game_state      = $14           ; Game state (play/over/pause)
score_lo        = $15           ; Score low byte
score_hi        = $16           ; Score high byte
rng_seed        = $17           ; LFSR random seed (must be non-zero)
frame_cnt       = $18           ; Frame counter for timing
prev_dir        = $19           ; Previous direction (prevents 180-degree turns)
effect_cnt      = $1A           ; Effect frame counter
effect_type     = $1B           ; Current effect type
ps2_break       = $1C           ; PS/2 break code flag (1 = next scancode is release)
game_speed      = $1D           ; Current game speed (delay value, lower = faster)
; $1E-$1F reserved

;----------------------------------------------------------------------------
; Zero Page - Snake Segment Arrays ($20-$BF)
;----------------------------------------------------------------------------

snake_x         = $20           ; X coordinates array (80 bytes: $20-$6F)
snake_y         = $70           ; Y coordinates array (80 bytes: $70-$BF)

; Array layout:
;   Index 0 = head position
;   Index 1 to (length-1) = body segments
;   Index length and beyond = unused

;----------------------------------------------------------------------------
; Direction Constants (bitmask for easy opposite-direction checking)
;----------------------------------------------------------------------------

DIR_UP          = 1             ; %0001
DIR_RIGHT       = 2             ; %0010
DIR_DOWN        = 4             ; %0100
DIR_LEFT        = 8             ; %1000

; Note: Opposite directions differ by 2 bits, allowing XOR check:
;   UP (1) XOR DOWN (4) = 5, RIGHT (2) XOR LEFT (8) = 10

;----------------------------------------------------------------------------
; Game State Constants
;----------------------------------------------------------------------------

STATE_PLAY      = 0             ; Game is running
STATE_OVER      = 1             ; Game over screen
STATE_PAUSE     = 2             ; Game paused

;----------------------------------------------------------------------------
; Grid Constants
;----------------------------------------------------------------------------

GRID_WIDTH      = 80            ; Grid width in cells (matches 4BPP 160px / 2)
GRID_HEIGHT     = 50            ; Grid height in cells (matches 4BPP 100px / 2)
MAX_SNAKE       = 80            ; Maximum snake length (fits in zero page arrays)

;----------------------------------------------------------------------------
; Color Palette Indices (4BPP mode = 16 colors available)
;----------------------------------------------------------------------------

COLOR_BG        = 0             ; Background color (black)
COLOR_HEAD      = 1             ; Snake head (bright green)
COLOR_BODY      = 2             ; Snake body (green)
COLOR_FOOD      = 3             ; Food (red)
COLOR_WALL      = 4             ; Wall/border (gray) - optional
COLOR_FLASH1    = 5             ; Flash effect color 1
COLOR_FLASH2    = 6             ; Flash effect color 2
COLOR_FLASH3    = 7             ; Flash effect color 3

;----------------------------------------------------------------------------
; I/O Addresses - UART
;----------------------------------------------------------------------------

UART_DATA       = $C000         ; UART data register (R/W)
UART_STATUS     = $C001         ; UART status register (R)
                                ; Bit 1: RX ready (data available)

;----------------------------------------------------------------------------
; I/O Addresses - PS/2 Keyboard
;----------------------------------------------------------------------------

PS2_DATA        = $C200         ; PS/2 data register - read scancode from FIFO
PS2_STATUS      = $C201         ; PS/2 status register (R)
                                ; Bit 0: data_ready (1 = data available)
                                ; Bit 1: interrupt flag

;----------------------------------------------------------------------------
; PS/2 Scancode Constants (Scancode Set 2)
;----------------------------------------------------------------------------

SC_W            = $1D           ; W key scancode
SC_A            = $1C           ; A key scancode
SC_S            = $1B           ; S key scancode
SC_D            = $23           ; D key scancode
SC_BREAK        = $F0           ; Break code prefix (key release)

;----------------------------------------------------------------------------
; I/O Addresses - GPU Graphics Registers
;----------------------------------------------------------------------------

GPU_BASE        = $C100         ; GPU register base address

VRAM_ADDR_LO    = $C100         ; VRAM address low byte (W)
VRAM_ADDR_HI    = $C101         ; VRAM address high byte (W)
VRAM_DATA       = $C102         ; VRAM data read/write (R/W, auto-increment)
VRAM_CTRL       = $C103         ; VRAM control (burst mode)
GPU_MODE        = $C106         ; Graphics mode select (W)
                                ; $00 = 1BPP, $01 = 2BPP, $02 = 4BPP
CLUT_INDEX      = $C107         ; Palette entry index (W)
CLUT_DATA_R     = $C108         ; Palette red component (W)
CLUT_DATA_G     = $C109         ; Palette green component (W)
CLUT_DATA_B     = $C10A         ; Palette blue component (W)
DISPLAY_MODE    = $C10D         ; Display mode (W)
                                ; Bit 0: 0=character, 1=graphics

;----------------------------------------------------------------------------
; Key Codes (ASCII values)
;----------------------------------------------------------------------------

; Lowercase WASD
KEY_W           = $77           ; 'w' - move up
KEY_A           = $61           ; 'a' - move left
KEY_S           = $73           ; 's' - move down
KEY_D           = $64           ; 'd' - move right

; Uppercase WASD (also accepted)
KEY_W_UP        = $57           ; 'W' - move up
KEY_A_UP        = $41           ; 'A' - move left
KEY_S_UP        = $53           ; 'S' - move down
KEY_D_UP        = $44           ; 'D' - move right

; Additional control keys
KEY_P           = $70           ; 'p' - pause (lowercase)
KEY_P_UP        = $50           ; 'P' - pause (uppercase)
KEY_R           = $72           ; 'r' - restart (lowercase)
KEY_R_UP        = $52           ; 'R' - restart (uppercase)
KEY_Q           = $71           ; 'q' - quit (lowercase)
KEY_Q_UP        = $51           ; 'Q' - quit (uppercase)
KEY_SPACE       = $20           ; Space - alternative pause

;----------------------------------------------------------------------------
; Game Tuning Constants
;----------------------------------------------------------------------------

DELAY_COUNT     = $FF           ; Main loop delay (higher = slower snake)
                                ; Adjust for desired game speed
INITIAL_LENGTH  = 4             ; Starting snake length

;----------------------------------------------------------------------------
; Speed Progression Constants
;----------------------------------------------------------------------------

SPEED_START     = $FF           ; Starting speed (very slow - high delay)
SPEED_MIN       = $20           ; Minimum delay (maximum speed) - don't go below this
SPEED_DECREASE  = $08           ; How much to decrease delay per food eaten

;----------------------------------------------------------------------------
; VRAM Constants (for 4BPP mode)
;----------------------------------------------------------------------------

; In 4BPP mode: 160x100 pixels, 2 pixels per byte = 8000 bytes total
; VRAM layout: row-major, each row = 80 bytes (160 pixels / 2)
VRAM_ROW_BYTES  = 80            ; Bytes per row in 4BPP mode
VRAM_SIZE       = 8000          ; Total VRAM size: 100 rows * 80 bytes

;============================================================================
; End of constants.inc
;============================================================================
