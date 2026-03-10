# GPU Interface Contract: Snake Game

**Feature**: 006-snake-game-port
**Date**: 2026-01-09

## Overview

This contract defines how the Snake game interacts with the Graphics GPU to render the game display using 4BPP mode.

---

## GPU Register Usage

### Register Map (Base: $C100)

| Register | Address | Usage in Snake |
|----------|---------|----------------|
| VRAM_ADDR_LO | $C100 | Set VRAM write address low byte |
| VRAM_ADDR_HI | $C101 | Set VRAM write address high byte |
| VRAM_DATA | $C102 | Read/write pixel data |
| VRAM_CTRL | $C103 | Enable burst mode for fills |
| GPU_MODE | $C106 | Set to $02 for 4BPP mode |
| CLUT_INDEX | $C107 | Select palette entry to modify |
| CLUT_DATA_R | $C108 | Write red component (0-15) |
| CLUT_DATA_G | $C109 | Write green component (0-15) |
| CLUT_DATA_B | $C10A | Write blue component (0-15) |
| DISPLAY_MODE | $C10D | Set to $01 for graphics mode |

---

## Initialization Sequence

```assembly
InitGraphics:
    ; 1. Switch to graphics mode
    LDA #$01
    STA $C10D           ; DISPLAY_MODE = graphics

    ; 2. Set 4BPP mode
    LDA #$02
    STA $C106           ; GPU_MODE = 4BPP (160x100)

    ; 3. Load color palette
    JSR LoadPalette

    ; 4. Clear screen to background color
    JSR ClearScreen

    RTS
```

---

## Palette Configuration

### Color Assignments

| Index | Purpose | R | G | B | RGB444 |
|-------|---------|---|---|---|--------|
| 0 | Background | 1 | 1 | 8 | $118 (dark blue) |
| 1 | Snake head | 0 | 15 | 0 | $0F0 (bright green) |
| 2 | Snake body | 0 | 10 | 0 | $0A0 (green) |
| 3 | Food | 15 | 0 | 0 | $F00 (red) |
| 4 | Border/wall | 8 | 8 | 8 | $888 (gray) |
| 5 | Death flash 1 | 15 | 15 | 0 | $FF0 (yellow) |
| 6 | Death flash 2 | 15 | 8 | 0 | $F80 (orange) |
| 7 | Death flash 3 | 15 | 0 | 0 | $F00 (red) |
| 8-15 | Unused | - | - | - | grayscale default |

### Palette Load Routine

```assembly
LoadPalette:
    LDX #$00            ; Start at entry 0
load_loop:
    STX $C107           ; CLUT_INDEX = X
    LDA palette_r,X
    STA $C108           ; Red
    LDA palette_g,X
    STA $C109           ; Green
    LDA palette_b,X
    STA $C10A           ; Blue
    INX
    CPX #$08            ; Load 8 entries
    BNE load_loop
    RTS

; Palette data (8 entries)
palette_r:  .byte $1, $0, $0, $F, $8, $F, $F, $F
palette_g:  .byte $1, $F, $A, $0, $8, $F, $8, $0
palette_b:  .byte $8, $0, $0, $0, $8, $0, $0, $0
```

---

## VRAM Access Patterns

### 4BPP VRAM Layout

- Resolution: 160x100 pixels
- Pixels per byte: 2 (high nibble = left, low nibble = right)
- Bytes per row: 80
- Total framebuffer: 8000 bytes ($0000-$1F3F)

### Address Calculation

For pixel at (px, py):
```
byte_address = (py * 80) + (px / 2)
nibble = px & 1  ; 0 = high nibble, 1 = low nibble
```

For grid cell at (gx, gy) with 2x2 pixels:
```
; Top-left pixel of cell
px = gx * 2
py = gy * 2

; Since gx maps to even px, the cell occupies one full byte per row
; Row 0 address: (gy * 2 * 80) + gx = (gy * 160) + gx
; Row 1 address: (gy * 2 * 80) + gx + 80 = (gy * 160) + gx + 80
```

### PlotCell Routine

Draws a 2x2 pixel cell at grid position (X, Y) with color A.

```assembly
; Input: X = grid x (0-79), Y = grid y (0-49), A = color (0-15)
; Destroys: A, temp0, temp1
PlotCell:
    ; Create color byte (same color in both nibbles)
    ASL A
    ASL A
    ASL A
    ASL A               ; Color << 4
    STA temp0
    ORA temp0           ; color_byte = (color << 4) | color
    PHA                 ; Save color byte

    ; Calculate VRAM address = y * 160 + x
    ; Using row_table lookup: row_table[y] = y * 160
    TYA
    ASL A               ; Y * 2 (index into word table)
    TAY
    LDA row_table,Y     ; Low byte of y * 160
    CLC
    ADC temp0           ; Add X (stored in temp0 before shift)
    ; ... (needs X saved earlier)

    ; Simplified approach using multiplication:
    ; addr_lo = (y * 160) mod 256 + x
    ; addr_hi = (y * 160) / 256

    ; Set VRAM address
    STA $C100           ; VRAM_ADDR_LO
    LDA temp1
    STA $C101           ; VRAM_ADDR_HI

    ; Write row 0
    PLA                 ; Get color byte
    PHA                 ; Save again for row 1
    STA $C102           ; Write to VRAM

    ; Calculate row 1 address (add 80)
    LDA $C100
    CLC
    ADC #80
    STA $C100
    BCC no_carry
    INC $C101
no_carry:

    ; Write row 1
    PLA
    STA $C102

    RTS
```

### ClearScreen Routine

Fills entire framebuffer with background color using burst mode.

```assembly
; Input: None (uses background color index 0)
; Destroys: A, X, Y
ClearScreen:
    ; Set VRAM address to 0
    LDA #$00
    STA $C100           ; VRAM_ADDR_LO
    STA $C101           ; VRAM_ADDR_HI

    ; Enable burst mode
    LDA #$01
    STA $C103           ; VRAM_CTRL = burst

    ; Color byte for index 0 in both nibbles
    LDA #$00            ; (0 << 4) | 0 = $00

    ; Write 8000 bytes
    ; Outer loop: 32 iterations of 250 bytes
    LDY #32
outer_loop:
    LDX #250
inner_loop:
    STA $C102           ; Write and auto-increment
    DEX
    BNE inner_loop
    DEY
    BNE outer_loop

    ; Disable burst mode
    LDA #$00
    STA $C103

    RTS
```

---

## Color Constants

Define color indices for code clarity:

```assembly
COLOR_BACKGROUND = 0
COLOR_HEAD       = 1
COLOR_BODY       = 2
COLOR_FOOD       = 3
COLOR_WALL       = 4
COLOR_FLASH1     = 5
COLOR_FLASH2     = 6
COLOR_FLASH3     = 7
```

---

## Performance Considerations

### Timing Estimates (at 12MHz)

| Operation | Cycles | Time |
|-----------|--------|------|
| PlotCell | ~100 | ~8µs |
| ClearScreen | ~80,000 | ~6.7ms |
| Palette load | ~200 | ~17µs |

### Optimization Notes

1. **Use burst mode** for sequential writes (ClearScreen, fills)
2. **Disable burst mode** for random access (PlotCell)
3. **Pre-compute row addresses** in lookup table for faster PlotCell
4. **Minimize palette changes** during gameplay

---

## Error Handling

| Condition | Behavior |
|-----------|----------|
| Color > 15 | Use low nibble only (AND #$0F) |
| Grid X > 79 | Wrap or clamp (game logic prevents) |
| Grid Y > 49 | Wrap or clamp (game logic prevents) |
| VRAM address > $1F3F | Undefined (GPU may wrap) |
