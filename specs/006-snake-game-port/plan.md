# Implementation Plan: Snake Game Port

**Branch**: `006-snake-game-port` | **Date**: 2026-01-09 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/006-snake-game-port/spec.md`

## Summary

Port the classic Snake game to the retrocpu platform by adapting 6502-Snake-Game to use our GPU's 4BPP graphics mode. The game will feature an 80x50 playable grid (each cell rendered as 2x2 pixels on the 160x100 4BPP display), keyboard input via UART, and visual effects using the 16-color palette.

## Technical Context

**Language**: 6502 Assembly (ca65 assembler, ld65 linker)
**Target Architecture**: M65C02 CPU @ ~12MHz on ColorLight i5 ECP5 FPGA
**Graphics**: GPU 4BPP mode (160x100 pixels, 16-color palette) at $C100-$C10F
**Input**: UART at $C000-$C001 (non-blocking polling)
**Load Address**: $0300 (via XMODEM program loader)
**Available RAM**: ~48KB ($0000-$BFFF, with zero page and stack reserved)
**Testing**: Manual gameplay testing on hardware, potential cocotb tests for GPU integration

**Source Material**: 6502-Snake-Game from `temp/game-eval/6502-Snake-Game/Snake.asm`
- Original: 32x32 grid, direct framebuffer at $0200-$05FF
- Target: 80x50 grid, GPU VRAM via registers at $C100-$C10F

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

Verify compliance with RetroCPU Constitution (.specify/memory/constitution.md):

- [x] **Test-Driven Design**: Manual gameplay testing; optional cocotb tests for GPU pixel routines
- [x] **Simplicity Over Performance**: Game logic prioritizes clarity; delay loops for timing
- [x] **Module Reusability**: Graphics routines (PlotPixel, ClearScreen) designed as reusable library
- [x] **Educational Clarity**: Code documented with comments explaining game logic and GPU interaction
- [x] **Open Source Tooling**: ca65/ld65 (cc65 suite), open source assembler/linker
- [x] **Quality Gates**: Manual testing on hardware, code review for clarity
- [x] **Technology Stack**: 6502 assembly, existing GPU infrastructure from feature 005

**Note**: This is primarily a software feature (assembly game code), not HDL. TDD via cocotb applies to any new Verilog modules; the game itself is tested via manual gameplay.

## Project Structure

### Documentation (this feature)

```text
specs/006-snake-game-port/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output (game state structure)
├── quickstart.md        # Phase 1 output (build & run instructions)
├── contracts/           # Phase 1 output (GPU interface, memory map)
└── tasks.md             # Phase 2 output (/speckit.tasks command)
```

### Source Code (repository root)

```text
firmware/
├── games/
│   └── snake/
│       ├── snake.s          # Main game source
│       ├── snake.cfg        # Linker configuration
│       ├── Makefile         # Build automation
│       └── README.md        # Game documentation
└── examples/                # Existing examples (reference)

# GPU infrastructure (already exists from feature 005)
rtl/peripherals/video/
├── gpu_graphics_registers.v
├── gpu_graphics_vram.v
├── gpu_pixel_renderer.v
└── gpu_graphics_palette.v
```

**Structure Decision**: Game code goes in `firmware/games/snake/` as a standalone, buildable game separate from examples. Uses existing GPU infrastructure; no new Verilog modules required.

## Complexity Tracking

> No constitution violations identified. This feature builds on existing infrastructure.

| Aspect | Approach | Justification |
|--------|----------|---------------|
| Graphics | Use existing 4BPP GPU | No new HDL needed; leverage feature 005 |
| Input | Poll UART directly | Simpler than interrupt-driven for game loop |
| Random | Software LFSR | Standard 8-bit game technique; no HW needed |
| Timing | Delay loops | Simple, predictable at 12MHz; no VBlank sync needed |

---

## Phase 0: Research

See [research.md](research.md) for detailed findings.

### Research Topics

1. **GPU VRAM Access Pattern** - How to efficiently write 2x2 pixel cells to 4BPP VRAM
2. **Input Handling** - Non-blocking UART read for responsive game controls
3. **LFSR Implementation** - Standard 8-bit pseudo-random number generator
4. **Memory Layout** - Optimal zero-page and RAM allocation for snake data

---

## Phase 1: Design

### Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Grid size | 80x50 | Full 160x100 4BPP resolution, 2x2 pixel cells |
| Snake storage | Parallel X/Y arrays | Matches original design, simple segment tracking |
| VRAM access | Burst mode writes | Efficient for clearing and cell updates |
| Color palette | Custom 16 colors | Background, snake head, body, food, death effects |
| Game loop | Poll-based | Simple, no interrupts needed at 12MHz |

### Output Artifacts

- [data-model.md](data-model.md) - Game state, snake segment storage, memory map
- [quickstart.md](quickstart.md) - Build, upload, and play instructions
- [contracts/gpu-interface.md](contracts/gpu-interface.md) - GPU register usage for snake
- [contracts/memory-map.md](contracts/memory-map.md) - Zero-page and RAM allocation

---

## Implementation Overview

### Core Modules (Assembly Routines)

1. **GPU Graphics Library** (`gpu_lib.s`)
   - `InitGraphics` - Set 4BPP mode, load palette
   - `PlotCell` - Draw 2x2 pixel cell at (x,y) with color
   - `ReadCell` - Read color at (x,y) for collision detection
   - `ClearScreen` - Fill VRAM with background color
   - `SetVRAMAddr` - Calculate VRAM address from grid coordinates

2. **Input Handler** (`input.s`)
   - `PollKeyboard` - Non-blocking UART read, return key or 0
   - `GetRandom` - 8-bit LFSR for random numbers

3. **Game Logic** (`snake.s`)
   - `InitGame` - Reset snake, spawn food, clear screen
   - `GameLoop` - Main loop: input, move, collision, draw
   - `MoveSnake` - Update snake position based on direction
   - `CheckCollision` - Wall, self, food collision detection
   - `DrawSnake` - Render snake head and body cells
   - `SpawnFood` - Place food at random empty cell
   - `GameOver` - Death animation and restart

4. **Visual Effects** (`effects.s`)
   - `FlashScreen` - Brief palette change for death
   - `PulseFood` - Optional food color animation

### Porting Strategy

| Original (6502-Snake-Game) | Port (RetroCPU) |
|---------------------------|-----------------|
| `$0200-$05FF` framebuffer | GPU VRAM via `$C100-$C102` |
| `$FF` keyboard read | UART poll `$C001` status, `$C000` data |
| `$FE` random byte | Software LFSR |
| 32x32 grid | 80x50 grid |
| Direct pixel write | `PlotCell` routine (2x2 pixels) |
| `PlotPixel(x,y,color)` | `PlotCell(x,y,color)` with VRAM math |
| `ReadPixel(x,y)` → color | `ReadCell(x,y)` → color |
| `ClearScreen` (fills $200-$5FF) | `ClearScreen` (fills 8000 bytes via burst) |

### Memory Budget

| Range | Size | Usage |
|-------|------|-------|
| `$00-$0F` | 16 bytes | Temporaries, pointers |
| `$10-$1F` | 16 bytes | Game state (direction, score, flags) |
| `$20-$6F` | 80 bytes | Snake X coordinates (max 80 segments) |
| `$70-$BF` | 80 bytes | Snake Y coordinates (max 80 segments) |
| `$C0-$FF` | 64 bytes | PRNG seed, food position, colors |
| `$0300+` | ~2KB | Code and data |
| VRAM | 8000 bytes | 4BPP framebuffer (GPU managed) |

---

## Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| GPU VRAM timing issues | Low | Medium | Use burst mode, test on hardware early |
| UART input lag | Low | Low | Non-blocking poll, buffer single key |
| Snake too fast/slow | Medium | Low | Tunable delay loop constant |
| Code size exceeds RAM | Low | High | Monitor binary size, optimize if needed |

---

## Next Steps

1. **Phase 0**: Complete research.md with GPU VRAM access patterns and LFSR implementation
2. **Phase 1**: Generate data-model.md, contracts/, and quickstart.md
3. **Phase 2**: Run `/speckit.tasks` to generate implementation tasks
4. **Implementation**: Build and test incrementally on hardware
