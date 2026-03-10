;============================================================================
; Visual Effects for Snake Game
; File: effects.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This file contains visual effects for enhanced game feedback:
;   - FoodFlash: Brief color change when food is eaten
;   - DeathAnimation: Snake death animation with color transitions
;============================================================================

.setcpu "6502"

.include "constants.inc"

;----------------------------------------------------------------------------
; Imports
;----------------------------------------------------------------------------
.import PlotCell
.import Delay

;----------------------------------------------------------------------------
; Exports
;----------------------------------------------------------------------------
.export FoodFlash
.export DeathAnimation

;----------------------------------------------------------------------------
; Local constants
;----------------------------------------------------------------------------
FLASH_FRAMES    = 3             ; Number of food flash cycles
DEATH_FRAMES    = 8             ; Number of death animation cycles

;============================================================================
; CODE SEGMENT
;============================================================================
.segment "CODE"

;----------------------------------------------------------------------------
; FoodFlash - Brief flash effect when food is collected
;----------------------------------------------------------------------------
; Creates a quick flash at the new food position to draw attention.
; Flashes yellow briefly, then leaves the cell for the caller to draw
; the actual food color.
;
; Input: food_x, food_y must be set to new food position
; Output: Flash effect displayed
; Destroys: A, X, Y, effect_cnt
;----------------------------------------------------------------------------
.proc FoodFlash
    ; Flash cycle: yellow -> brief delay -> repeat
    LDA #FLASH_FRAMES
    STA effect_cnt

@flash_loop:
    ; Draw flash color (bright yellow)
    LDA #COLOR_FLASH1
    LDX food_x
    LDY food_y
    JSR PlotCell

    ; Short delay for flash visibility
    JSR ShortDelay

    ; Draw background to create blink effect
    LDA #COLOR_BG
    LDX food_x
    LDY food_y
    JSR PlotCell

    ; Very short delay
    JSR ShortDelay

    ; Decrement flash counter
    DEC effect_cnt
    BNE @flash_loop

    ; Final flash - draw with food color preview then leave for caller
    LDA #COLOR_FLASH1
    LDX food_x
    LDY food_y
    JSR PlotCell

    JSR ShortDelay

    ; Leave the cell ready for caller to draw actual food
    RTS
.endproc

;----------------------------------------------------------------------------
; DeathAnimation - Elaborate death effect with color transitions
;----------------------------------------------------------------------------
; Creates a dramatic death sequence:
;   1. Flash entire snake through yellow -> orange -> red
;   2. Each color held briefly for visual impact
;
; Input: snake_x[], snake_y[], snake_len must be valid
; Output: Death animation displayed, snake flashed
; Destroys: A, X, Y, effect_cnt, effect_type, temp0, temp1
;----------------------------------------------------------------------------
.proc DeathAnimation
    ; Cycle through death colors multiple times
    LDA #DEATH_FRAMES
    STA effect_cnt

@death_loop:
    ; Determine color based on counter (cycle through 3 colors)
    LDA effect_cnt
    AND #$03                    ; Mask to 0-3
    CMP #$00
    BEQ @color_red
    CMP #$01
    BEQ @color_orange
    ; Default: yellow (values 2 and 3)

@color_yellow:
    LDA #COLOR_FLASH1           ; Yellow
    JMP @draw_snake

@color_orange:
    LDA #COLOR_FLASH2           ; Orange
    JMP @draw_snake

@color_red:
    LDA #COLOR_FLASH3           ; Red
    ; Fall through to draw_snake

@draw_snake:
    ; Save color to use
    STA effect_type

    ; Draw all snake segments with this color
    LDX #0                      ; Start at head (index 0)

@segment_loop:
    CPX snake_len
    BCS @segment_done           ; Done if X >= snake_len

    ; Save segment index
    STX temp0

    ; Get segment coordinates
    LDA snake_x,X
    TAX                         ; X = grid_x
    LDY temp0
    LDA snake_y,Y               ; A = grid_y
    TAY                         ; Y = grid_y

    ; Draw segment with current death color
    LDA effect_type
    JSR PlotCell

    ; Restore and increment segment index
    LDX temp0
    INX
    JMP @segment_loop

@segment_done:
    ; Delay between color changes
    JSR Delay

    ; Decrement animation counter
    DEC effect_cnt
    BNE @death_loop

    ; Final state: leave snake in red (death color)
    LDA #COLOR_FLASH3
    STA effect_type

    ; One more pass to leave snake in final color
    LDX #0

@final_loop:
    CPX snake_len
    BCS @done

    STX temp0
    LDA snake_x,X
    TAX
    LDY temp0
    LDA snake_y,Y
    TAY

    LDA effect_type
    JSR PlotCell

    LDX temp0
    INX
    JMP @final_loop

@done:
    RTS
.endproc

;----------------------------------------------------------------------------
; ShortDelay - Quick delay for flash effects
;----------------------------------------------------------------------------
; A shorter delay than the main game delay, suitable for flash effects.
;
; Input: None
; Output: None (just burns cycles)
; Destroys: X, Y
;----------------------------------------------------------------------------
.proc ShortDelay
    ; Outer loop
    LDY #$20                    ; Shorter than DELAY_COUNT
@outer:
    ; Inner loop
    LDX #$FF
@inner:
    DEX
    BNE @inner
    DEY
    BNE @outer
    RTS
.endproc

;============================================================================
; End of effects.s
;============================================================================
