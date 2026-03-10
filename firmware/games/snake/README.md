# Snake Game for RetroCPU

A classic Snake game implementation for the RetroCPU 6502-based system, featuring 4BPP graphics mode with smooth gameplay and visual effects.

## Overview

Navigate a growing snake around an 80x50 grid, collecting food to increase your score. The game ends when you collide with a wall or your own tail.

## Controls

**Input: PS/2 Keyboard** (directly connected to RetroCPU)

- **W** - Move up
- **A** - Move left
- **S** - Move down
- **D** - Move right

## Gameplay

- The snake starts in the center of the screen moving right
- Food appears as flashing cells on the grid
- Eating food grows the snake by one segment and increases your score
- The game speeds up slightly as you progress
- Avoid colliding with the border walls or your own body
- Your score is displayed in the top-right corner (3-digit decimal)

## Build Instructions

```bash
cd firmware/games/snake
make clean && make
```

This produces `snake.bin` ready for loading onto hardware.

## Loading on Hardware

```bash
/opt/wip/retrocpu/tools/load_program.py snake.bin --execute
```

Ensure the RetroCPU is at the monitor prompt before loading.

## Technical Details

- **Graphics Mode**: 4BPP (160x100 pixels, 16 colors)
- **Grid Size**: 80x50 cells (2x2 pixel cells)
- **Load Address**: $0300
- **Binary Size**: ~1.2KB (well under 4KB limit)
- **Display**: Uses GPU burst mode for efficient VRAM writes
- **Score**: Real-time 3-digit decimal display in top-right corner

## Files

| File | Description |
|------|-------------|
| `snake.s` | Main entry point and game loop |
| `graphics.s` | GPU interface (InitGraphics, PlotCell, ClearScreen, etc.) |
| `input.s` | Keyboard polling and random number generation |
| `game.s` | Core game logic (movement, collision, food spawning) |
| `effects.s` | Visual effects (FoodFlash, DeathAnimation) |
| `score.s` | Score display and conversion routines |
| `data.s` | Lookup tables (row_table, direction deltas) |
| `constants.inc` | Memory map, I/O addresses, color definitions |
| `Makefile` | Build configuration |

## Customization

Game timing can be adjusted by modifying the `DELAY_COUNT` constant in `constants.inc`. Lower values make the game faster, higher values make it slower.

Color definitions for the snake, food, background, and border can also be customized in `constants.inc`.
