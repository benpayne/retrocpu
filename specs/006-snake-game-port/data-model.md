# Data Model: Snake Game Port

**Feature**: 006-snake-game-port
**Date**: 2026-01-09

## Overview

This document defines the data structures, memory layout, and state management for the Snake game on the RetroCPU platform.

---

## Entities

### 1. Snake

The snake is the player-controlled entity that moves around the grid.

**Attributes**:
| Attribute | Type | Range | Description |
|-----------|------|-------|-------------|
| segments_x | array[80] | 0-79 | X coordinates of each segment |
| segments_y | array[80] | 0-49 | Y coordinates of each segment |
| length | uint8 | 1-80 | Number of segments (head + body) |
| direction | uint8 | 1,2,4,8 | Current movement direction |

**Direction Encoding**:
| Value | Direction | Delta X | Delta Y |
|-------|-----------|---------|---------|
| 1 | Up | 0 | -1 |
| 2 | Right | +1 | 0 |
| 4 | Down | 0 | +1 |
| 8 | Left | -1 | 0 |

**Invariants**:
- `length >= 1` (always has at least a head)
- `length <= 80` (maximum snake length)
- `segments_x[0], segments_y[0]` is always the head
- Segments are contiguous (no gaps in array)

### 2. Food

A single food item on the grid that the snake can eat.

**Attributes**:
| Attribute | Type | Range | Description |
|-----------|------|-------|-------------|
| x | uint8 | 0-79 | X grid coordinate |
| y | uint8 | 0-49 | Y grid coordinate |

**Invariants**:
- Food never spawns on a snake segment
- Exactly one food item exists at any time

### 3. Game State

Global state managing the game lifecycle.

**Attributes**:
| Attribute | Type | Range | Description |
|-----------|------|-------|-------------|
| state | uint8 | 0-2 | 0=playing, 1=game_over, 2=paused |
| score | uint16 | 0-65535 | Current score (food eaten) |
| frame_counter | uint8 | 0-255 | Frame counter for effects |
| random_seed | uint8 | 1-255 | LFSR state (never 0) |

**State Transitions**:
```
                    ┌─────────────┐
        reset ──────│   PLAYING   │◄─────────────┐
                    └──────┬──────┘              │
                           │                     │
                    collision                    │
                           │                     │
                    ┌──────▼──────┐              │
                    │  GAME_OVER  │──── delay ───┘
                    └─────────────┘
```

### 4. Grid Cell

Logical unit representing a 2x2 pixel area on the display.

**Attributes**:
| Attribute | Type | Range | Description |
|-----------|------|-------|-------------|
| x | uint8 | 0-79 | Horizontal position |
| y | uint8 | 0-49 | Vertical position |
| color | uint4 | 0-15 | Palette index |

**Cell Contents**:
| Color Index | Meaning | RGB444 (default) |
|-------------|---------|------------------|
| 0 | Background (dark blue) | $118 |
| 1 | Snake head (bright green) | $0F0 |
| 2 | Snake body (green) | $0A0 |
| 3 | Food (red) | $F00 |
| 4 | Wall/border (gray) | $888 |
| 5-7 | Death effect colors | various |
| 8-15 | Reserved/unused | grayscale |

---

## Memory Layout

### Zero Page ($00-$FF)

```
Offset  Size  Name              Description
------  ----  ----------------  ----------------------------------
$00     2     vram_ptr          VRAM address pointer (temp)
$02     2     temp              General temporaries
$04     12    reserved          Reserved for subroutines

$10     1     snake_direction   Movement direction (1/2/4/8)
$11     1     snake_length      Number of segments
$12     1     food_x            Food X coordinate
$13     1     food_y            Food Y coordinate
$14     1     game_state        Current game state
$15     1     score_lo          Score low byte
$16     1     score_hi          Score high byte
$17     1     random_seed       LFSR state
$18     1     frame_counter     Animation frame counter
$19     1     last_direction    Previous direction (anti-reverse)
$1A-$1F 6     reserved          Reserved

$20     80    snake_x           Snake X coordinates array
$70     80    snake_y           Snake Y coordinates array

$C0     16    palette_cache     Local palette copy (optional)
$D0     16    effect_state      Visual effect state
$E0-$FF 32    reserved          System/stack proximity
```

### Code Space ($0300+)

```
Offset  Size  Name              Description
------  ----  ----------------  ----------------------------------
$0300   3     entry             JMP main
$0303   ~1500 code              Game code
$xxxx   200   row_table         Pre-computed row addresses (y*160)
$xxxx   48    palette_data      RGB444 values (16 entries × 3)
```

### GPU VRAM (via $C100-$C102)

```
Offset  Size  Name              Description
------  ----  ----------------  ----------------------------------
$0000   8000  framebuffer       160x100 4BPP pixels (80 bytes/row)
$1F40+  unused                  Rest of 32KB VRAM available
```

---

## Data Access Patterns

### Snake Movement (Per Frame)

1. **Read direction input** → update `snake_direction` if valid
2. **Shift body segments**:
   ```
   for i = length-1 down to 1:
       snake_x[i] = snake_x[i-1]
       snake_y[i] = snake_y[i-1]
   ```
3. **Update head** based on direction:
   ```
   snake_x[0] += dx[direction]
   snake_y[0] += dy[direction]
   ```
4. **Check collisions** → wall, self, food
5. **Update display** → erase old tail, draw new head

### Food Spawning

1. **Generate random (x, y)**
2. **Check collision with snake**:
   ```
   for i = 0 to length-1:
       if snake_x[i] == x AND snake_y[i] == y:
           goto step 1  ; retry
   ```
3. **Store food position**
4. **Draw food cell**

### Collision Detection

**Wall collision**:
```
if snake_x[0] < 0 OR snake_x[0] >= 80:
    game_over()
if snake_y[0] < 0 OR snake_y[0] >= 50:
    game_over()
```

**Self collision**:
```
for i = 1 to length-1:
    if snake_x[0] == snake_x[i] AND snake_y[0] == snake_y[i]:
        game_over()
```

**Food collision**:
```
if snake_x[0] == food_x AND snake_y[0] == food_y:
    length++
    score++
    spawn_food()
```

---

## Validation Rules

### Direction Change
- Cannot reverse direction (would cause immediate self-collision)
- Validation: `new_direction != opposite(current_direction)`
- Opposite pairs: up↔down (1↔4), left↔right (8↔2)

### Grid Bounds
- Valid X: 0-79 (80 cells)
- Valid Y: 0-49 (50 cells)
- Wrapping: Not used (wall collision triggers game over)

### Snake Length
- Minimum: 3 segments (start)
- Maximum: 80 segments (limited by array size)
- Growth: +1 segment per food eaten

### Score
- Increments by 1 per food eaten
- Displayed as decimal (optional P3 feature)
- No persistence (resets on game over)

---

## Initialization Values

| Variable | Initial Value | Notes |
|----------|---------------|-------|
| snake_direction | 2 (right) | Start moving right |
| snake_length | 4 | Head + 3 body segments |
| snake_x[0-3] | 40, 39, 38, 37 | Head at center, body to left |
| snake_y[0-3] | 25, 25, 25, 25 | All on same row |
| food_x | random(0-79) | First food position |
| food_y | random(0-49) | First food position |
| game_state | 0 (playing) | Start in playing state |
| score_lo | 0 | Score starts at 0 |
| score_hi | 0 | Score starts at 0 |
| random_seed | $A5 | Non-zero LFSR seed |
| frame_counter | 0 | Effect timing |
