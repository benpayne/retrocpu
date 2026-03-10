# Quickstart Guide: Snake Game

**Feature**: 006-snake-game-port
**Date**: 2026-01-09

## Prerequisites

- RetroCPU hardware with GPU bitstream loaded
- Serial connection to `/dev/ttyACM0` at 9600 baud
- cc65 toolchain installed (`ca65`, `ld65`)
- Program loader tool (`tools/load_program.py`)

---

## Building the Game

### From Source

```bash
cd firmware/games/snake

# Build the binary
make clean
make

# Output: snake.bin
```

### Manual Build

```bash
# Assemble all modules
ca65 --cpu 6502 -o snake.o snake.s
ca65 --cpu 6502 -o graphics.o graphics.s
ca65 --cpu 6502 -o input.o input.s
ca65 --cpu 6502 -o game.o game.s
ca65 --cpu 6502 -o data.o data.s
ca65 --cpu 6502 -o effects.o effects.s
ca65 --cpu 6502 -o score.o score.s

# Link all modules
ld65 -C snake.cfg -o snake.bin snake.o graphics.o input.o game.o data.o effects.o score.o

# Check size (should be < 4KB)
ls -la snake.bin
```

---

## Loading and Running

### Using Program Loader

```bash
# Load and auto-execute
/opt/wip/retrocpu/tools/load_program.py firmware/games/snake/snake.bin --execute

# Or load without executing
/opt/wip/retrocpu/tools/load_program.py firmware/games/snake/snake.bin
# Then in monitor: J (jump to $0300)
```

### Manual XMODEM Upload

1. Connect to serial terminal:
   ```bash
   screen /dev/ttyACM0 9600
   ```

2. At monitor prompt (`>`), type `L` for load

3. Send file via XMODEM (Ctrl+A, then `:exec !! sx snake.bin` in screen, or use external tool)

4. After upload completes, type `J` to jump to $0300

---

## Playing the Game

### Controls

**Input: PS/2 Keyboard** (directly connected to RetroCPU hardware)

| Key | Action |
|-----|--------|
| W | Move up |
| A | Move left |
| S | Move down |
| D | Move right |

The game reads directly from the PS/2 keyboard interface, not the serial terminal.

### Gameplay

1. **Objective**: Eat food (red squares) to grow the snake
2. **Avoid**: Walls (screen edges) and your own body
3. **Scoring**: +1 point per food eaten
4. **Game Over**: Collision with wall or self triggers death animation, then auto-restart

### Display

- **Dark blue**: Background
- **Bright green**: Snake head
- **Green**: Snake body
- **Red**: Food
- **Flashing colors**: Death animation

---

## Troubleshooting

### Game Doesn't Start

1. **Check display mode**: Ensure GPU is in graphics mode
   - From monitor: `D C10D 01` (set graphics mode)

2. **Reset and reload**: If display is garbled, reload FPGA bitstream and retry

### Controls Not Responding

1. **Check PS/2 keyboard connection**: Ensure keyboard is connected to PS/2 port
2. **Verify keyboard works**: Try typing at monitor prompt before loading game

### Display Issues

1. **Wrong colors**: Palette may not have loaded; restart game
2. **Blank screen**: GPU mode may be wrong; check $C106 is $02 (4BPP mode)
3. **Artifacts**: May need to reload bitstream and restart

---

## Development Workflow

### Edit-Build-Test Cycle

```bash
# 1. Edit source
vim firmware/games/snake/snake.s

# 2. Build
cd firmware/games/snake && make

# 3. Load and run
/opt/wip/retrocpu/tools/load_program.py snake.bin --execute
```

### Debugging Tips

1. **Use character mode for debug output**:
   ```assembly
   ; Temporarily switch to char mode
   LDA #$00
   STA $C10D
   ; Print debug message via CHROUT ($FFF3)
   ```

2. **Check memory with monitor**:
   ```
   > E 0010    ; Examine game state at $10
   > E 0020    ; Examine snake_x array
   ```

3. **Single-step through code**:
   - Add BRK instructions at checkpoints
   - Monitor will display registers on break

---

## Customization

### Adjusting Game Speed

In `constants.inc`, modify the delay constant:

```assembly
; Slower (higher value = slower)
DELAY_COUNT = $FF

; Faster (lower value = faster)
DELAY_COUNT = $80
```

### Changing Colors

Edit palette data in `graphics.s`:

```assembly
palette_r:  .byte $1, $0, $0, $F, ...  ; Red components
palette_g:  .byte $1, $F, $A, $0, ...  ; Green components
palette_b:  .byte $8, $0, $0, $0, ...  ; Blue components
```

### Grid Size

The game uses an 80x50 grid by default. To change:

1. Update `GRID_WIDTH` and `GRID_HEIGHT` constants
2. Adjust `row_table` size if needed
3. Modify boundary checks in collision code

---

## File Structure

```
firmware/games/snake/
├── snake.s         # Main entry point
├── graphics.s      # GPU interface (InitGraphics, PlotCell, etc.)
├── input.s         # Keyboard polling and RNG
├── game.s          # Core game logic
├── effects.s       # Visual effects
├── score.s         # Score display routines
├── data.s          # Lookup tables
├── constants.inc   # Memory map, constants, colors
├── snake.cfg       # Linker configuration
├── Makefile        # Build automation
├── snake.bin       # Built binary (generated)
└── README.md       # Game documentation
```

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2026-01-09 | Initial release with core gameplay, visual effects, and score display |
