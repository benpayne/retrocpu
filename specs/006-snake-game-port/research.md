# Research: Snake Game Port

**Feature**: 006-snake-game-port
**Date**: 2026-01-09

## Research Topics

1. GPU VRAM Access Pattern for 2x2 Cells
2. Non-blocking UART Input
3. LFSR Pseudo-Random Number Generator
4. Memory Layout Optimization

---

## 1. GPU VRAM Access Pattern for 2x2 Cells

### Decision
Use burst mode writes to draw 2x2 pixel cells, calculating VRAM addresses based on grid coordinates.

### Rationale
The 4BPP mode stores 2 pixels per byte (high nibble = left pixel, low nibble = right pixel). A 2x2 cell spans 2 rows and 2 horizontal pixels, requiring writes to 2 bytes on consecutive rows.

### VRAM Address Calculation

**4BPP Mode Layout**:
- Resolution: 160x100 pixels
- Bytes per row: 80 (160 pixels / 2 pixels per byte)
- Total VRAM: 8000 bytes (80 × 100)

**Grid to VRAM mapping** (80x50 grid with 2x2 cells):
```
Grid (x, y) → Pixel (px, py) = (x*2, y*2)
Pixel (px, py) → VRAM address = (py * 80) + (px / 2)
                             = (y * 2 * 80) + (x * 2 / 2)
                             = (y * 160) + x
```

**PlotCell Algorithm**:
```
; Input: X = grid x (0-79), Y = grid y (0-49), A = color (0-15)
PlotCell:
    ; Calculate VRAM address for top-left pixel
    ; Address = y * 160 + x

    ; Store color in both nibbles (same color for both pixels in byte)
    ; color_byte = (color << 4) | color

    ; Write to row 0: address = y*160 + x
    ; Write to row 1: address = y*160 + x + 80

    ; Since each grid cell maps to exactly 1 byte per row (2 pixels),
    ; we write the same byte to two consecutive rows
```

**Optimized Assembly Approach**:
```assembly
; VRAM address = y * 160 + x
; y * 160 = y * 128 + y * 32 = (y << 7) + (y << 5)
;
; Using multiplication by 160:
;   1. Multiply y by 160 (use lookup table or shift-add)
;   2. Add x
;   3. Set VRAM address registers
;   4. Write color byte (both nibbles same color)
;   5. Add 80 to address for second row
;   6. Write color byte again
```

### Alternatives Considered
- **Direct address math each time**: Slower but uses less memory
- **Lookup table for y*160**: Faster but uses 100 bytes for table
- **Pre-computed row starts**: Best balance - 100-word table for row addresses

**Selected**: Pre-computed row address table (200 bytes) for fastest access during gameplay.

---

## 2. Non-blocking UART Input

### Decision
Poll UART status register ($C001) bit 1 (RX ready) and read data from $C000 if available.

### Rationale
Non-blocking input allows the game loop to continue smoothly without waiting for keypresses. The snake must keep moving regardless of input.

### Implementation
```assembly
; Check if key available (non-blocking)
PollKeyboard:
    LDA $C001       ; UART status
    AND #$02        ; Check RX ready (bit 1)
    BEQ no_key      ; No key available
    LDA $C000       ; Read key (clears RX ready)
    RTS
no_key:
    LDA #$00        ; Return 0 = no key
    RTS
```

### Key Mapping
| Key | ASCII | Direction |
|-----|-------|-----------|
| W / w | $57 / $77 | Up |
| A / a | $41 / $61 | Left |
| S / s | $53 / $73 | Down |
| D / d | $44 / $64 | Right |

Both uppercase and lowercase should be accepted for usability.

### Alternatives Considered
- **Interrupt-driven input**: More complex, not needed for simple game loop
- **Blocking wait**: Would freeze snake movement

**Selected**: Non-blocking poll with case-insensitive WASD detection.

---

## 3. LFSR Pseudo-Random Number Generator

### Decision
Use an 8-bit Galois LFSR with feedback polynomial x^8 + x^6 + x^5 + x^4 + 1.

### Rationale
Standard technique for 6502 games. The polynomial $B8 (10111000) provides a maximal-length sequence of 255 values before repeating.

### Implementation
```assembly
; 8-bit Galois LFSR
; Taps at bits 7, 5, 4, 3 (polynomial $B8)
GetRandom:
    LDA random_seed
    LSR A           ; Shift right, carry = bit 0
    BCC no_eor
    EOR #$B8        ; XOR with taps if carry set
no_eor:
    STA random_seed
    RTS
```

### Seeding
- Initial seed from timer or first keypress
- Alternatively: use a fixed non-zero seed (e.g., $A5)
- Seed must not be zero (LFSR would stay at zero)

### Range Limiting
For grid coordinates (0-79 for X, 0-49 for Y):
```assembly
; Get random X (0-79)
GetRandomX:
    JSR GetRandom
    ; Mod 80: repeatedly subtract 80 until < 80
    SEC
mod80_loop:
    SBC #80
    BCS mod80_loop
    ADC #80         ; Restore (went negative)
    RTS

; Get random Y (0-49)
GetRandomY:
    JSR GetRandom
    ; Mod 50
    SEC
mod50_loop:
    SBC #50
    BCS mod50_loop
    ADC #50
    RTS
```

### Alternatives Considered
- **Read uninitialized RAM**: Unpredictable, not portable
- **Hardware timer-based**: Not available without VBlank counter
- **Multiple LFSRs combined**: Overkill for snake game

**Selected**: Single 8-bit LFSR with modulo reduction for coordinates.

---

## 4. Memory Layout Optimization

### Decision
Use zero-page for all frequently-accessed game state; snake segment arrays in zero-page $20-$BF.

### Rationale
Zero-page addressing modes are faster (2 cycles vs 4 for absolute) and shorter (2 bytes vs 3). Snake segments are accessed every frame during movement.

### Memory Map

**Zero Page ($00-$FF)**:
```
$00-$01: Temporary pointers (VRAM address calculation)
$02-$03: Temporary working registers
$04-$0F: Reserved for subroutine temporaries

$10: snake_direction  (1=up, 2=right, 4=down, 8=left)
$11: snake_length     (number of segments, 1-80)
$12: food_x           (0-79)
$13: food_y           (0-49)
$14: game_state       (0=playing, 1=game_over)
$15: score_lo         (low byte of score)
$16: score_hi         (high byte of score)
$17: random_seed      (LFSR state)
$18: frame_counter    (for timing effects)
$19-$1F: Reserved

$20-$6F: snake_x[80]  (X coordinates of segments)
$70-$BF: snake_y[80]  (Y coordinates of segments)

$C0-$CF: Color definitions
$D0-$DF: Reserved for effects
$E0-$EF: Reserved
$F0-$FF: Reserved (some 6502 systems use this)
```

**Code and Data ($0300+)**:
```
$0300: Entry point (JSR InitGame, JMP GameLoop)
$0303+: Code
$xxxx: Row address lookup table (200 bytes)
$xxxx: Palette data (48 bytes for 16 entries × 3 components)
```

### Snake Segment Storage

The snake is stored as two parallel arrays:
- `snake_x[$20-$6F]`: X coordinate of each segment
- `snake_y[$70-$BF]`: Y coordinate of each segment

Index 0 = head, indices 1 to (length-1) = body segments.

**Movement Update**:
```assembly
; Move body: copy position[i] ← position[i-1] from tail to head
; Then update head position based on direction
MoveSnake:
    LDX snake_length
    DEX                 ; Start at last segment
move_loop:
    LDA snake_x-1,X     ; Get previous segment X
    STA snake_x,X       ; Copy to current
    LDA snake_y-1,X
    STA snake_y,X
    DEX
    BNE move_loop
    ; Update head based on direction
    ; ... (direction handling)
```

### Alternatives Considered
- **Linked list**: More complex, slower traversal
- **Ring buffer**: Good for infinite snake but harder to implement
- **Storing direction deltas**: Would require reconstruction for collision

**Selected**: Parallel arrays with indexed access; simple and fast.

---

## Summary of Decisions

| Topic | Decision | Key Benefit |
|-------|----------|-------------|
| VRAM Access | Row address table + burst writes | Fast cell updates |
| Input | Non-blocking UART poll | Responsive controls |
| Random | 8-bit Galois LFSR ($B8) | Simple, proven technique |
| Memory | Zero-page arrays for snake | Fast indexed access |

All research topics resolved. Ready for Phase 1 design artifacts.
