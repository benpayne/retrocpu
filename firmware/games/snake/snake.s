;============================================================================
; Snake Game - Main Entry Point
; File: snake.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;============================================================================

.setcpu "6502"

.include "constants.inc"

;----------------------------------------------------------------------------
; Imports from other modules
;----------------------------------------------------------------------------
; Graphics
.import InitGraphics, LoadPalette, ClearScreen, PlotCell

; Input and RNG
.import PollKeyboard, GetRandom, GetRandomX, GetRandomY

; Data tables
.import row_table, direction_dx, direction_dy

; Game logic (from game.s)
.import InitGame, GameLoop, GameOver
.import MoveSnake, ReadInput, SpawnFood
.import CheckWallCollision, CheckSelfCollision, CheckFoodCollision
.import DrawSnake, DrawFood, Delay

;----------------------------------------------------------------------------
; Entry Point
;----------------------------------------------------------------------------
.segment "CODE"

;============================================================================
; main - Game entry point (loaded at $0300)
;============================================================================
; Called by monitor 'J' command after XMODEM upload.
; Initializes graphics, game state, and enters main game loop.
;
; Input:  None
; Output: Never returns (game loops forever)
;============================================================================
.proc main
    ; Initialize graphics mode and palette
    JSR InitGraphics

    ; Initialize game state (clears screen, draws initial snake and food)
    JSR InitGame

    ; Enter main game loop (never returns)
    JMP GameLoop
.endproc

;============================================================================
; End of snake.s
;============================================================================
