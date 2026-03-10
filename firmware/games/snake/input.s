;============================================================================
; Input and Random Number Library for Snake Game
; File: input.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This file provides:
;   - PollKeyboard: Non-blocking keyboard input from UART
;   - GetRandom: 8-bit Galois LFSR random number generator
;   - GetRandomX: Random X coordinate (0-79)
;   - GetRandomY: Random Y coordinate (0-49)
;============================================================================

.setcpu "6502"

.include "constants.inc"

;----------------------------------------------------------------------------
; Exported Symbols
;----------------------------------------------------------------------------

.export PollKeyboard
.export GetRandom, GetRandomX, GetRandomY
.export DrainPS2Fifo

;----------------------------------------------------------------------------
; Code Segment
;----------------------------------------------------------------------------

.segment "CODE"

;============================================================================
; PollKeyboard - Non-blocking keyboard input from PS/2
;============================================================================
; Reads a key from the PS/2 keyboard if one is available.
; Translates PS/2 scancodes to ASCII for WASD keys.
; Handles break codes (0xF0 prefix) to detect key releases.
; This is non-blocking - returns immediately with 0 if no key pressed.
;
; Input:  None
; Output: A = ASCII key code (w/a/s/d), or 0 if no key available
; Clobbers: A
;============================================================================
.proc PollKeyboard
        ; Check if PS/2 data is available
        LDA PS2_STATUS          ; Read PS/2 status register ($C201)
        AND #$01                ; Check data_ready bit (bit 0)
        BEQ @no_key             ; Branch if no data available

        ; Read scancode from PS/2 FIFO
        LDA PS2_DATA            ; Read scancode from PS/2 data register ($C200)

        ; Check for break code prefix (0xF0)
        CMP #SC_BREAK           ; Is this a break prefix?
        BNE @not_break
        LDA #$01                ; Set break flag
        STA ps2_break
        LDA #$00                ; Return 0 (ignore break prefix)
        RTS

@not_break:
        ; Check if this scancode follows a break prefix (key release)
        LDX ps2_break           ; Load break flag
        BEQ @make_code          ; If flag is 0, this is a key press

        ; This is a key release - clear flag and ignore
        LDX #$00
        STX ps2_break           ; Clear break flag
        LDA #$00                ; Return 0 (ignore key releases)
        RTS

@make_code:
        ; Translate WASD scancodes to ASCII
        ; A register contains the scancode

        CMP #SC_W               ; W key (0x1D)?
        BNE @not_w
        LDA #KEY_W              ; Return 'w' (0x77)
        RTS
@not_w:
        CMP #SC_A               ; A key (0x1C)?
        BNE @not_a
        LDA #KEY_A              ; Return 'a' (0x61)
        RTS
@not_a:
        CMP #SC_S               ; S key (0x1B)?
        BNE @not_s
        LDA #KEY_S              ; Return 's' (0x73)
        RTS
@not_s:
        CMP #SC_D               ; D key (0x23)?
        BNE @unknown
        LDA #KEY_D              ; Return 'd' (0x64)
        RTS

@unknown:
        ; Unknown scancode - ignore it
        LDA #$00
        RTS

@no_key:
        LDA #$00                ; Return 0 = no key pressed
        RTS
.endproc

;============================================================================
; GetRandom - 8-bit Galois LFSR Random Number Generator
;============================================================================
; Generates a pseudo-random 8-bit value using a Galois LFSR.
; Uses polynomial $B8 (taps at bits 7,5,4,3 = x^8 + x^6 + x^5 + x^4 + 1)
; This polynomial provides a maximal-length sequence of 255 values.
;
; IMPORTANT: rng_seed must be initialized to a non-zero value before use!
;            The LFSR will lock up at 0 if seed ever becomes 0.
;
; Input:  rng_seed (zero page $17) must be non-zero
; Output: A = pseudo-random 8-bit value (1-255)
;         rng_seed updated with new state
; Clobbers: A
;============================================================================
.proc GetRandom
        LDA rng_seed            ; Load current LFSR state
        ASL A                   ; Shift left, MSB goes to carry
        BCC @no_tap             ; If carry clear, no XOR needed
        EOR #$B8                ; XOR with polynomial (feedback taps)
@no_tap:
        STA rng_seed            ; Store new LFSR state
        RTS                     ; Return random value in A
.endproc

;============================================================================
; GetRandomX - Random X coordinate (0-79)
;============================================================================
; Returns a random value in the range 0-79 for placing food on the grid.
; Uses modulo 80 via repeated subtraction.
;
; Input:  None (uses rng_seed internally)
; Output: A = random value 0-79
; Clobbers: A
;============================================================================
.proc GetRandomX
        JSR GetRandom           ; Get random 8-bit value (1-255)
        ; Now reduce to 0-79 range via repeated subtraction of 80
@loop:
        CMP #GRID_WIDTH         ; Compare with 80
        BCC @done               ; If A < 80, we're done
        SEC
        SBC #GRID_WIDTH         ; A = A - 80
        JMP @loop               ; Check again (might need multiple subtractions)
@done:
        RTS
.endproc

;============================================================================
; GetRandomY - Random Y coordinate (0-49)
;============================================================================
; Returns a random value in the range 0-49 for placing food on the grid.
; Uses modulo 50 via repeated subtraction.
;
; Input:  None (uses rng_seed internally)
; Output: A = random value 0-49
; Clobbers: A
;============================================================================
.proc GetRandomY
        JSR GetRandom           ; Get random 8-bit value (1-255)
        ; Now reduce to 0-49 range via repeated subtraction of 50
@loop:
        CMP #GRID_HEIGHT        ; Compare with 50
        BCC @done               ; If A < 50, we're done
        SEC
        SBC #GRID_HEIGHT        ; A = A - 50
        JMP @loop               ; Check again (might need multiple subtractions)
@done:
        RTS
.endproc

;============================================================================
; DrainPS2Fifo - Clear any pending scancodes from PS/2 FIFO
;============================================================================
; Reads and discards all pending scancodes to ensure clean state.
; Call this at game initialization to prevent stale input from causing issues.
;
; Input:  None
; Output: PS/2 FIFO emptied, ps2_break cleared
; Clobbers: A
;============================================================================
.proc DrainPS2Fifo
        ; Clear the break flag
        LDA #$00
        STA ps2_break

@drain_loop:
        ; Check if any data in FIFO
        LDA PS2_STATUS
        AND #$01                ; Check data_ready bit
        BEQ @done               ; If no data, we're done

        ; Read and discard the scancode
        LDA PS2_DATA
        JMP @drain_loop         ; Check for more

@done:
        RTS
.endproc

;============================================================================
; End of input.s
;============================================================================
