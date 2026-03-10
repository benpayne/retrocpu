;============================================================================
; Game Logic for Snake Game
; File: game.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; This file contains the core game logic:
;   - InitGame: Initialize snake, food, game state
;   - GameLoop: Main game loop
;   - MoveSnake: Update snake position
;   - CheckWallCollision: Detect wall boundaries
;   - CheckSelfCollision: Detect snake hitting itself
;   - CheckFoodCollision: Detect eating food
;   - SpawnFood: Generate random food position not on snake
;   - DrawSnake: Render snake segments
;   - DrawFood: Render food
;   - Delay: Game speed control
;   - GameOver: Handle game over state
;   - ReadInput: Process keyboard input
;============================================================================

.setcpu "6502"

.include "constants.inc"

;----------------------------------------------------------------------------
; Imports
;----------------------------------------------------------------------------
.import PlotCell, ClearScreen
.import PollKeyboard, GetRandomX, GetRandomY, DrainPS2Fifo
.import direction_dx, direction_dy
.import FoodFlash, DeathAnimation
.import DrawScore, UpdateScore

;----------------------------------------------------------------------------
; Exports
;----------------------------------------------------------------------------
.export InitGame, GameLoop, GameOver
.export MoveSnake, ReadInput, SpawnFood
.export CheckWallCollision, CheckSelfCollision, CheckFoodCollision
.export DrawSnake, DrawFood, Delay

;----------------------------------------------------------------------------
; Local zero-page variables (use temp2/temp3 for old tail position)
;----------------------------------------------------------------------------
old_tail_x      = temp2         ; Old tail X for erasing
old_tail_y      = temp3         ; Old tail Y for erasing

; Additional temp for loop counter (use effect_cnt which is available)
loop_idx        = effect_cnt    ; Reuse effect_cnt as loop index

;============================================================================
; CODE SEGMENT
;============================================================================
.segment "CODE"

;----------------------------------------------------------------------------
; InitGame - Initialize game state for a new game
;----------------------------------------------------------------------------
; Sets up the snake at center (40,25) with 4 segments moving right.
; Spawns the first food item at a random location.
;
; Input: None
; Output: Game state initialized, snake drawn, food spawned
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc InitGame
    ; Initialize RNG seed FIRST (before clearing score)
    ; XOR previous seed with old score to get different sequences each game
    ; On first boot, rng_seed is 0, so we start with $A5
    LDA rng_seed
    BNE @seed_ok            ; If non-zero, keep existing seed
    LDA #$A5                ; First boot: use default seed
@seed_ok:
    EOR score_lo            ; XOR with old score for variation
    ORA #$01                ; Ensure non-zero (LFSR would lock at 0)
    STA rng_seed

    ; Initialize game state
    LDA #STATE_PLAY
    STA game_state

    ; Initialize score to 0
    LDA #$00
    STA score_lo
    STA score_hi

    ; Initialize frame counter
    STA frame_cnt

    ; Initialize game speed (start slow)
    LDA #SPEED_START
    STA game_speed

    ; Drain PS/2 FIFO and clear break flag (prevents stale input on restart)
    JSR DrainPS2Fifo

    ; Initialize snake direction: moving right
    LDA #DIR_RIGHT
    STA snake_dir
    STA prev_dir            ; Previous direction also right

    ; Initialize snake length to 4
    LDA #INITIAL_LENGTH
    STA snake_len

    ; Initialize snake segments at center (40,25)
    ; Head at index 0, body follows behind
    ; snake_x[0]=40, snake_x[1]=39, snake_x[2]=38, snake_x[3]=37
    ; snake_y[0..3]=25

    LDA #40
    STA snake_x             ; Head X = 40
    LDA #39
    STA snake_x+1           ; Body 1 X = 39
    LDA #38
    STA snake_x+2           ; Body 2 X = 38
    LDA #37
    STA snake_x+3           ; Body 3 X = 37

    LDA #25
    STA snake_y             ; Head Y = 25
    STA snake_y+1           ; Body 1 Y = 25
    STA snake_y+2           ; Body 2 Y = 25
    STA snake_y+3           ; Body 3 Y = 25

    ; Clear the screen
    JSR ClearScreen

    ; Spawn first food
    JSR SpawnFood

    ; Draw initial food
    JSR DrawFood

    ; Draw initial snake
    JSR DrawSnakeInitial

    ; Draw initial score (000)
    JSR DrawScore

    RTS
.endproc

;----------------------------------------------------------------------------
; DrawSnakeInitial - Draw all snake segments at game start
;----------------------------------------------------------------------------
; Used by InitGame to draw the complete snake.
; During gameplay, we only redraw head and erase tail.
;
; Input: None (uses snake_x[], snake_y[], snake_len)
; Output: All snake segments drawn
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc DrawSnakeInitial
    ; Draw head (index 0) with head color
    LDA #COLOR_HEAD
    LDX snake_x
    LDY snake_y
    JSR PlotCell

    ; Draw body segments (indices 1 to length-1)
    LDA #1
    STA loop_idx            ; Start at index 1

@loop:
    LDA loop_idx
    CMP snake_len           ; Compare with length
    BCS @done               ; If loop_idx >= length, done

    ; Get segment coordinates using loop_idx as index
    TAX                     ; X = loop_idx
    LDA snake_x,X           ; Get X coordinate
    STA temp0               ; Save in temp0
    LDA snake_y,X           ; Get Y coordinate
    TAY                     ; Y = grid_y

    LDX temp0               ; X = grid_x
    LDA #COLOR_BODY
    JSR PlotCell

    ; Next segment
    INC loop_idx
    JMP @loop

@done:
    RTS
.endproc

;----------------------------------------------------------------------------
; GameLoop - Main game loop
;----------------------------------------------------------------------------
; Runs the game: read input, move snake, check collisions, draw, delay.
; Loops forever until game over, then restarts.
;
; Input: None
; Output: Never returns (loops forever)
;----------------------------------------------------------------------------
.proc GameLoop
@main_loop:
    ; Check if game is over
    LDA game_state
    CMP #STATE_OVER
    BEQ @handle_game_over

    ; 1. Read keyboard input
    JSR ReadInput

    ; 2. Move the snake
    JSR MoveSnake

    ; 3. Check wall collision
    JSR CheckWallCollision
    LDA game_state
    CMP #STATE_OVER
    BEQ @handle_game_over

    ; 4. Check self collision
    JSR CheckSelfCollision
    LDA game_state
    CMP #STATE_OVER
    BEQ @handle_game_over

    ; 5. Check food collision (eating)
    JSR CheckFoodCollision

    ; 6. Draw the snake (head and erase old tail)
    JSR DrawSnake

    ; 7. Game speed delay
    JSR Delay

    ; Loop back
    JMP @main_loop

@handle_game_over:
    JSR GameOver
    JMP @main_loop
.endproc

;----------------------------------------------------------------------------
; ReadInput - Read keyboard and update direction
;----------------------------------------------------------------------------
; Polls keyboard for WASD keys and updates snake direction.
; Prevents 180-degree reversal (can't go opposite to current direction).
;
; Input: None (reads from UART)
; Output: snake_dir updated if valid key pressed
; Destroys: A, X
;----------------------------------------------------------------------------
.proc ReadInput
    ; Poll keyboard (non-blocking)
    JSR PollKeyboard
    CMP #$00
    BEQ @done               ; No key pressed

    ; Check for direction keys and map to direction
    ; W/w = UP
    CMP #KEY_W
    BEQ @set_up
    CMP #KEY_W_UP
    BEQ @set_up

    ; A/a = LEFT
    CMP #KEY_A
    BEQ @set_left
    CMP #KEY_A_UP
    BEQ @set_left

    ; S/s = DOWN
    CMP #KEY_S
    BEQ @set_down
    CMP #KEY_S_UP
    BEQ @set_down

    ; D/d = RIGHT
    CMP #KEY_D
    BEQ @set_right
    CMP #KEY_D_UP
    BEQ @set_right

    ; Unknown key, ignore
    JMP @done

@set_up:
    LDA #DIR_UP
    JMP @check_reversal

@set_down:
    LDA #DIR_DOWN
    JMP @check_reversal

@set_left:
    LDA #DIR_LEFT
    JMP @check_reversal

@set_right:
    LDA #DIR_RIGHT
    ; Fall through to check_reversal

@check_reversal:
    ; A contains new direction
    ; Check if it's opposite to prev_dir (180-degree turn not allowed)
    ; Opposite pairs: UP(1) <-> DOWN(4), LEFT(8) <-> RIGHT(2)
    ; If new_dir XOR prev_dir equals 5 (UP+DOWN) or 10 (LEFT+RIGHT), it's a reversal

    STA temp0               ; Save new direction
    EOR prev_dir            ; XOR with previous direction

    ; Check for UP<->DOWN reversal (1 XOR 4 = 5)
    CMP #5
    BEQ @done               ; Reversal, ignore input

    ; Check for LEFT<->RIGHT reversal (8 XOR 2 = 10)
    CMP #10
    BEQ @done               ; Reversal, ignore input

    ; Valid direction change
    LDA temp0
    STA snake_dir

@done:
    RTS
.endproc

;----------------------------------------------------------------------------
; MoveSnake - Move snake one step in current direction
;----------------------------------------------------------------------------
; Saves old tail position, shifts body segments, updates head position.
;
; Input: None (uses snake_dir, snake_len, snake_x[], snake_y[])
; Output: Snake segments updated, old_tail_x/y saved
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc MoveSnake
    ; Save current direction as previous (for reversal check next frame)
    LDA snake_dir
    STA prev_dir

    ; Save old tail position for erasing
    LDX snake_len
    DEX                     ; X = length - 1 (tail index)
    LDA snake_x,X
    STA old_tail_x
    LDA snake_y,X
    STA old_tail_y

    ; Shift body segments: copy each segment to the next position
    ; For i = length-1 downto 1: snake[i] = snake[i-1]
@shift_loop:
    CPX #$00
    BEQ @shift_done         ; Stop when X = 0 (head)

    ; snake_x[X] = snake_x[X-1]
    DEX                     ; X = i-1
    LDA snake_x,X           ; Load snake_x[i-1]
    INX                     ; X = i
    STA snake_x,X           ; Store to snake_x[i]

    ; snake_y[X] = snake_y[X-1]
    DEX                     ; X = i-1
    LDA snake_y,X           ; Load snake_y[i-1]
    INX                     ; X = i
    STA snake_y,X           ; Store to snake_y[i]

    DEX                     ; X = i-1 for next iteration
    JMP @shift_loop

@shift_done:
    ; Update head position based on direction
    ; Use direction lookup tables
    LDX snake_dir

    ; Update X coordinate: snake_x[0] += direction_dx[dir]
    LDA snake_x             ; Current head X
    CLC
    ADC direction_dx,X      ; Add delta (signed, but ADC works for small deltas)
    STA snake_x             ; New head X

    ; Update Y coordinate: snake_y[0] += direction_dy[dir]
    LDA snake_y             ; Current head Y
    CLC
    ADC direction_dy,X      ; Add delta
    STA snake_y             ; New head Y

    RTS
.endproc

;----------------------------------------------------------------------------
; CheckWallCollision - Check if snake hit a wall
;----------------------------------------------------------------------------
; Checks if head position is out of bounds.
; Sets game_state to STATE_OVER if collision detected.
;
; Input: None (uses snake_x[0], snake_y[0])
; Output: game_state = STATE_OVER if collision
; Destroys: A
;----------------------------------------------------------------------------
.proc CheckWallCollision
    ; Check X bounds: 0 <= x < 80
    ; Since values are unsigned, x >= 80 OR x "negative" (wrapped around) means collision
    LDA snake_x
    CMP #GRID_WIDTH         ; Compare with 80
    BCS @collision          ; If X >= 80, collision (also catches wrap-around to 255)

    ; Check Y bounds: 0 <= y < 50
    LDA snake_y
    CMP #GRID_HEIGHT        ; Compare with 50
    BCS @collision          ; If Y >= 50, collision

    ; No collision
    RTS

@collision:
    LDA #STATE_OVER
    STA game_state
    RTS
.endproc

;----------------------------------------------------------------------------
; CheckSelfCollision - Check if snake hit itself
;----------------------------------------------------------------------------
; Compares head position against all body segments.
; Sets game_state to STATE_OVER if collision detected.
;
; Input: None (uses snake_x[], snake_y[], snake_len)
; Output: game_state = STATE_OVER if collision
; Destroys: A, X
;----------------------------------------------------------------------------
.proc CheckSelfCollision
    ; Compare head (index 0) against body segments (indices 1 to length-1)
    LDX #1                  ; Start at first body segment

@loop:
    CPX snake_len
    BCS @no_collision       ; If X >= length, no more segments to check

    ; Compare X coordinates
    LDA snake_x             ; Head X
    CMP snake_x,X           ; Body segment X
    BNE @next               ; Different, check next segment

    ; X matches, compare Y coordinates
    LDA snake_y             ; Head Y
    CMP snake_y,X           ; Body segment Y
    BNE @next               ; Different, check next segment

    ; Both X and Y match - collision!
    LDA #STATE_OVER
    STA game_state
    RTS

@next:
    INX
    JMP @loop

@no_collision:
    RTS
.endproc

;----------------------------------------------------------------------------
; CheckFoodCollision - Check if snake ate food
;----------------------------------------------------------------------------
; Compares head position with food position.
; If collision: grow snake, increment score, spawn new food.
;
; Input: None (uses snake_x[0], snake_y[0], food_x, food_y)
; Output: Snake grown if food eaten, new food spawned
; Destroys: A, X
;----------------------------------------------------------------------------
.proc CheckFoodCollision
    ; Compare head with food position
    LDA snake_x             ; Head X
    CMP food_x
    BNE @no_food            ; Not eating food

    LDA snake_y             ; Head Y
    CMP food_y
    BNE @no_food            ; Not eating food

    ; Food eaten! Grow snake (if room)
    LDA snake_len
    CMP #MAX_SNAKE          ; Already at max length?
    BCS @no_grow            ; Don't grow past max

    ; Grow snake: increment length
    ; The "new" tail segment will be at the old tail position
    ; (which we saved and would have erased, but now we keep it)
    INC snake_len

    ; Add new tail segment at old tail position
    LDX snake_len
    DEX                     ; X = new tail index
    LDA old_tail_x
    STA snake_x,X
    LDA old_tail_y
    STA snake_y,X

@no_grow:
    ; Increment score
    INC score_lo
    BNE @update_display
    INC score_hi            ; Carry to high byte

@update_display:
    ; Update score display
    JSR UpdateScore

    ; Increase speed (decrease delay) - game gets faster with each food
    LDA game_speed
    SEC
    SBC #SPEED_DECREASE     ; Decrease delay
    CMP #SPEED_MIN          ; Check if below minimum
    BCS @speed_ok           ; If >= minimum, use it
    LDA #SPEED_MIN          ; Otherwise clamp to minimum
@speed_ok:
    STA game_speed

@spawn_food:
    ; Spawn new food
    JSR SpawnFood

    ; Flash effect at new food location
    JSR FoodFlash

    ; Draw new food
    JSR DrawFood

@no_food:
    RTS
.endproc

;----------------------------------------------------------------------------
; SpawnFood - Generate random food position not on snake
;----------------------------------------------------------------------------
; Generates random (x,y) coordinates for food.
; Retries if position overlaps with snake.
;
; Input: None
; Output: food_x, food_y set to valid position
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc SpawnFood
@retry:
    ; Generate random X (0-79)
    JSR GetRandomX
    STA food_x

    ; Generate random Y (0-49)
    JSR GetRandomY
    STA food_y

    ; Check if position overlaps with snake
    LDX #0                  ; Start at head

@check_loop:
    CPX snake_len
    BCS @valid              ; Checked all segments, position is valid

    ; Compare food position with this segment
    LDA food_x
    CMP snake_x,X
    BNE @next_segment       ; X doesn't match, try next segment

    LDA food_y
    CMP snake_y,X
    BNE @next_segment       ; Y doesn't match, try next segment

    ; Position overlaps with snake! Retry.
    JMP @retry

@next_segment:
    INX
    JMP @check_loop

@valid:
    RTS
.endproc

;----------------------------------------------------------------------------
; DrawSnake - Draw snake head and erase old tail
;----------------------------------------------------------------------------
; Optimized drawing: only updates head and erases old tail.
; Full snake is drawn by DrawSnakeInitial at game start.
;
; Input: None (uses snake_x[0], snake_y[0], old_tail_x, old_tail_y)
; Output: Head drawn, old tail erased
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc DrawSnake
    ; First, redraw segment 1 (if exists) as body color
    ; (it was previously the head, now it's body)
    LDA snake_len
    CMP #2
    BCC @draw_head          ; Only head exists, skip body redraw

    LDA #COLOR_BODY
    LDX snake_x+1           ; Previous head X (now body)
    LDY snake_y+1           ; Previous head Y
    JSR PlotCell

@draw_head:
    ; Draw new head position
    LDA #COLOR_HEAD
    LDX snake_x             ; Head X
    LDY snake_y             ; Head Y
    JSR PlotCell

    ; Erase old tail (only if we didn't grow)
    ; If we grew, the old tail is now part of the snake
    ; We detect this by checking if the new tail position equals old tail
    LDX snake_len
    DEX                     ; X = tail index
    LDA snake_x,X
    CMP old_tail_x
    BNE @erase_tail         ; Different position, erase it
    LDA snake_y,X
    CMP old_tail_y
    BEQ @done               ; Same position, snake grew, don't erase

@erase_tail:
    ; Erase old tail with background color
    LDA #COLOR_BG
    LDX old_tail_x
    LDY old_tail_y
    JSR PlotCell

@done:
    RTS
.endproc

;----------------------------------------------------------------------------
; DrawFood - Draw food at current position
;----------------------------------------------------------------------------
; Draws food with COLOR_FOOD at (food_x, food_y).
;
; Input: None (uses food_x, food_y)
; Output: Food drawn
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc DrawFood
    LDA #COLOR_FOOD
    LDX food_x
    LDY food_y
    JSR PlotCell
    RTS
.endproc

;----------------------------------------------------------------------------
; Delay - Game speed delay loop
;----------------------------------------------------------------------------
; Simple nested loop delay for controlling game speed.
; Tune DELAY_COUNT constant for desired speed.
;
; Input: None
; Output: None (just burns cycles)
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc Delay
    ; Outer loop - uses game_speed variable for dynamic speed
    LDY game_speed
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

;----------------------------------------------------------------------------
; GameOver - Handle game over state
;----------------------------------------------------------------------------
; Displays death effect, waits, then restarts the game.
;
; Input: None
; Output: Game restarted
; Destroys: A, X, Y
;----------------------------------------------------------------------------
.proc GameOver
    ; Play death animation (flashes entire snake through colors)
    JSR DeathAnimation

    ; Longer delay before restart
    JSR Delay
    JSR Delay
    JSR Delay

    ; Restart the game
    LDA #STATE_PLAY
    STA game_state
    JSR InitGame

    RTS
.endproc

;============================================================================
; End of game.s
;============================================================================
