# Memory Map Contract: Snake Game

**Feature**: 006-snake-game-port
**Date**: 2026-01-09

## Overview

This contract defines the complete memory layout for the Snake game on the RetroCPU platform.

---

## System Memory Map

### CPU Address Space

| Range | Size | Type | Usage |
|-------|------|------|-------|
| $0000-$00FF | 256B | RAM | Zero page (game variables) |
| $0100-$01FF | 256B | RAM | Stack |
| $0200-$02FF | 256B | RAM | Available |
| $0300-$7FFF | ~31KB | RAM | Game code + data |
| $8000-$BFFF | 16KB | RAM | EhBASIC / available |
| $C000-$C00F | 16B | I/O | UART registers |
| $C100-$C10F | 16B | I/O | GPU graphics registers |
| $E000-$FFFF | 8KB | ROM | Monitor + vectors |

---

## Zero Page Allocation ($00-$FF)

### Temporary Storage ($00-$0F)

| Address | Name | Description |
|---------|------|-------------|
| $00 | vram_ptr_lo | VRAM pointer low byte |
| $01 | vram_ptr_hi | VRAM pointer high byte |
| $02 | temp0 | General temporary |
| $03 | temp1 | General temporary |
| $04 | temp2 | General temporary |
| $05 | temp3 | General temporary |
| $06-$0F | reserved | Reserved for subroutines |

### Game State ($10-$1F)

| Address | Name | Description |
|---------|------|-------------|
| $10 | snake_dir | Direction (1=up, 2=right, 4=down, 8=left) |
| $11 | snake_len | Number of segments (1-80) |
| $12 | food_x | Food X coordinate (0-79) |
| $13 | food_y | Food Y coordinate (0-49) |
| $14 | game_state | State (0=play, 1=over, 2=pause) |
| $15 | score_lo | Score low byte |
| $16 | score_hi | Score high byte |
| $17 | rng_seed | LFSR random seed (non-zero) |
| $18 | frame_cnt | Frame counter for timing |
| $19 | prev_dir | Previous direction (anti-reverse) |
| $1A | effect_cnt | Effect frame counter |
| $1B | effect_type | Current effect type |
| $1C-$1F | reserved | Reserved |

### Snake Segment Arrays ($20-$BF)

| Address | Name | Description |
|---------|------|-------------|
| $20-$6F | snake_x | X coordinates (80 bytes max) |
| $70-$BF | snake_y | Y coordinates (80 bytes max) |

**Array Usage**:
- Index 0 = head position
- Index 1 to (length-1) = body segments
- Index `length` and beyond = unused

### Reserved/Effects ($C0-$FF)

| Address | Name | Description |
|---------|------|-------------|
| $C0-$CF | colors | Color index cache |
| $D0-$DF | effect | Effect state variables |
| $E0-$EF | reserved | Reserved |
| $F0-$FF | reserved | Reserved (system use) |

---

## Code Space ($0300+)

### Memory Layout

```
$0300: Entry Point
       JMP main              ; 3 bytes

$0303: Main Code
       InitGame:             ; ~200 bytes
       GameLoop:             ; ~400 bytes
       MoveSnake:            ; ~150 bytes
       CheckCollision:       ; ~200 bytes
       DrawSnake:            ; ~100 bytes
       SpawnFood:            ; ~100 bytes
       GameOver:             ; ~100 bytes

$07xx: Graphics Library
       InitGraphics:         ; ~50 bytes
       PlotCell:             ; ~80 bytes
       ReadCell:             ; ~60 bytes
       ClearScreen:          ; ~50 bytes
       LoadPalette:          ; ~40 bytes

$08xx: Input/Random
       PollKeyboard:         ; ~20 bytes
       GetRandom:            ; ~15 bytes
       GetRandomX:           ; ~20 bytes
       GetRandomY:           ; ~20 bytes

$09xx: Effects
       FlashScreen:          ; ~50 bytes
       DeathAnimation:       ; ~80 bytes

$0Axx: Data Tables
       row_table:            ; 200 bytes (100 words)
       palette_data:         ; 48 bytes (16 × 3)
       direction_dx:         ; 4 bytes
       direction_dy:         ; 4 bytes
```

### Estimated Code Size

| Section | Size | Notes |
|---------|------|-------|
| Game logic | ~1200 bytes | Core gameplay |
| Graphics lib | ~300 bytes | GPU interaction |
| Input/random | ~100 bytes | I/O routines |
| Effects | ~150 bytes | Visual effects |
| Data tables | ~260 bytes | Lookup tables |
| **Total** | **~2000 bytes** | Fits easily in RAM |

---

## I/O Register Usage

### UART ($C000-$C001)

| Address | Register | Access | Usage |
|---------|----------|--------|-------|
| $C000 | UART_DATA | R/W | Read keyboard input |
| $C001 | UART_STATUS | R | Check RX ready (bit 1) |

**Input Polling**:
```assembly
PollKeyboard:
    LDA $C001       ; Status register
    AND #$02        ; RX ready bit
    BEQ no_key
    LDA $C000       ; Read key
    RTS
no_key:
    LDA #$00
    RTS
```

### GPU Graphics ($C100-$C10F)

| Address | Register | Access | Usage |
|---------|----------|--------|-------|
| $C100 | VRAM_ADDR_LO | W | Set VRAM address low |
| $C101 | VRAM_ADDR_HI | W | Set VRAM address high |
| $C102 | VRAM_DATA | R/W | Read/write pixel data |
| $C103 | VRAM_CTRL | W | Burst mode control |
| $C106 | GPU_MODE | W | Set 4BPP mode ($02) |
| $C107 | CLUT_INDEX | W | Select palette entry |
| $C108 | CLUT_DATA_R | W | Set red component |
| $C109 | CLUT_DATA_G | W | Set green component |
| $C10A | CLUT_DATA_B | W | Set blue component |
| $C10D | DISPLAY_MODE | W | Enable graphics ($01) |

---

## Constants Definition File

```assembly
;--------------------------------------------
; Memory Map Constants for Snake Game
;--------------------------------------------

; Zero Page - Temporaries
vram_ptr_lo = $00
vram_ptr_hi = $01
temp0       = $02
temp1       = $03
temp2       = $04
temp3       = $05

; Zero Page - Game State
snake_dir   = $10
snake_len   = $11
food_x      = $12
food_y      = $13
game_state  = $14
score_lo    = $15
score_hi    = $16
rng_seed    = $17
frame_cnt   = $18
prev_dir    = $19
effect_cnt  = $1A
effect_type = $1B

; Zero Page - Snake Arrays
snake_x     = $20       ; 80 bytes: $20-$6F
snake_y     = $70       ; 80 bytes: $70-$BF

; Direction Constants
DIR_UP      = 1
DIR_RIGHT   = 2
DIR_DOWN    = 4
DIR_LEFT    = 8

; Game State Constants
STATE_PLAY  = 0
STATE_OVER  = 1
STATE_PAUSE = 2

; Grid Constants
GRID_WIDTH  = 80
GRID_HEIGHT = 50
MAX_SNAKE   = 80

; Color Constants
COLOR_BG    = 0
COLOR_HEAD  = 1
COLOR_BODY  = 2
COLOR_FOOD  = 3
COLOR_WALL  = 4

; I/O Addresses
UART_DATA   = $C000
UART_STATUS = $C001
GPU_BASE    = $C100

; Key Codes (ASCII)
KEY_W       = $77       ; 'w'
KEY_A       = $61       ; 'a'
KEY_S       = $73       ; 's'
KEY_D       = $64       ; 'd'
KEY_W_UP    = $57       ; 'W'
KEY_A_UP    = $41       ; 'A'
KEY_S_UP    = $53       ; 'S'
KEY_D_UP    = $44       ; 'D'
```

---

## Linker Configuration

```
# snake.cfg - Linker configuration for Snake game

MEMORY {
    ZP:     start = $00,    size = $100, type = rw;
    RAM:    start = $0300,  size = $7D00, type = rw;
}

SEGMENTS {
    ZEROPAGE: load = ZP,   type = zp;
    CODE:     load = RAM,  type = rw;
    RODATA:   load = RAM,  type = rw;
    DATA:     load = RAM,  type = rw;
    BSS:      load = RAM,  type = bss;
}
```

---

## Memory Safety Notes

1. **Stack overflow**: Monitor stack usage; keep subroutine depth < 32 levels
2. **Array bounds**: Snake arrays limited to 80 entries; length check required
3. **VRAM bounds**: Address calculation must stay within $0000-$1F3F (8000 bytes)
4. **Zero page conflicts**: Avoid $F0-$FF if system uses them
5. **Code/data separation**: Ensure code doesn't overwrite data tables
