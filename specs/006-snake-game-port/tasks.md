# Tasks: Snake Game Port

**Input**: Design documents from `/specs/006-snake-game-port/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: Manual gameplay testing on hardware. No automated cocotb tests required for this software-only feature.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Game code**: `firmware/games/snake/` for all game source files
- **Assembly**: `.s` files for 6502 assembly source
- **Build**: Makefile and `.cfg` linker configuration

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and build system setup

- [x] T001 Create directory structure `firmware/games/snake/`
- [x] T002 Create linker configuration in `firmware/games/snake/snake.cfg` per memory-map contract
- [x] T003 [P] Create Makefile in `firmware/games/snake/Makefile` with ca65/ld65 build rules
- [x] T004 [P] Create constants header in `firmware/games/snake/constants.inc` with memory map, I/O addresses, and color definitions per contracts/memory-map.md

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Graphics library and utilities that ALL user stories depend on

**CRITICAL**: No user story work can begin until this phase is complete

- [x] T005 Implement `InitGraphics` routine in `firmware/games/snake/graphics.s` - switch to 4BPP mode, enable graphics display per contracts/gpu-interface.md
- [x] T006 Implement `LoadPalette` routine in `firmware/games/snake/graphics.s` - load 8-color palette (background, head, body, food, wall, death effects) per contracts/gpu-interface.md
- [x] T007 [P] Implement `ClearScreen` routine in `firmware/games/snake/graphics.s` - fill VRAM with background color using burst mode per contracts/gpu-interface.md
- [x] T008 Implement `PlotCell` routine in `firmware/games/snake/graphics.s` - draw 2x2 pixel cell at grid (x,y) with color, using row address table per contracts/gpu-interface.md
- [x] T009 [P] Generate `row_table` data (100 entries × 2 bytes = y*160 values) in `firmware/games/snake/data.s`
- [x] T010 [P] Implement `PollKeyboard` routine in `firmware/games/snake/input.s` - non-blocking UART read returning key or 0 per contracts/memory-map.md
- [x] T011 [P] Implement `GetRandom` routine in `firmware/games/snake/input.s` - 8-bit Galois LFSR (polynomial $B8) per research.md
- [x] T012 [P] Implement `GetRandomX` and `GetRandomY` routines in `firmware/games/snake/input.s` - modulo 80 and 50 respectively per research.md
- [x] T013 Create main entry point and includes in `firmware/games/snake/snake.s` - organize file with .include directives for all modules

**Checkpoint**: Graphics library ready - game implementation can now begin

---

## Phase 3: User Story 1 - Play Basic Snake Game (Priority: P1)

**Goal**: Deliver a fully playable Snake game with movement, food collection, growth, and collision detection

**Independent Test**: Load game, control snake with WASD, eat food to grow, hit wall/self to trigger game over and auto-restart

### Core Game State (US1)

- [x] T014 [US1] Implement `InitGame` routine in `firmware/games/snake/game.s` - initialize snake at center (40,25) with 4 segments moving right, spawn first food, clear screen, set game_state to playing per data-model.md
- [x] T015 [US1] Implement snake segment array initialization in `firmware/games/snake/game.s` - set snake_x[0-3] = 40,39,38,37 and snake_y[0-3] = 25,25,25,25 per data-model.md

### Input Handling (US1)

- [x] T016 [US1] Implement `ReadInput` routine in `firmware/games/snake/game.s` - call PollKeyboard, map WASD (both cases) to direction, validate no reversal (up↔down, left↔right) per spec.md FR-004, FR-005

### Snake Movement (US1)

- [x] T017 [US1] Implement `MoveSnake` routine in `firmware/games/snake/game.s` - shift body segments (tail to head-1), update head position based on direction per data-model.md movement algorithm
- [x] T018 [US1] Implement direction delta lookup in `firmware/games/snake/data.s` - direction_dx and direction_dy tables (1→0/-1, 2→+1/0, 4→0/+1, 8→-1/0)

### Collision Detection (US1)

- [x] T019 [US1] Implement `CheckWallCollision` routine in `firmware/games/snake/game.s` - check head x<0, x>=80, y<0, y>=50, set game_state=1 if true per spec.md FR-007
- [x] T020 [US1] Implement `CheckSelfCollision` routine in `firmware/games/snake/game.s` - compare head position against all body segments, set game_state=1 if match per spec.md FR-008
- [x] T021 [US1] Implement `CheckFoodCollision` routine in `firmware/games/snake/game.s` - compare head with food position, if match: increment length, increment score, call SpawnFood per spec.md FR-006

### Food Spawning (US1)

- [x] T022 [US1] Implement `SpawnFood` routine in `firmware/games/snake/game.s` - generate random x,y, check against all snake segments, retry if collision, draw food cell per spec.md FR-009

### Rendering (US1)

- [x] T023 [US1] Implement `DrawSnake` routine in `firmware/games/snake/game.s` - draw head with COLOR_HEAD, draw body segments with COLOR_BODY, erase old tail position with COLOR_BG per spec.md FR-010
- [x] T024 [US1] Implement `DrawFood` routine in `firmware/games/snake/game.s` - draw food cell with COLOR_FOOD per spec.md FR-010

### Game Loop (US1)

- [x] T025 [US1] Implement `GameLoop` routine in `firmware/games/snake/game.s` - call ReadInput, MoveSnake, CheckCollision (all types), update display, delay loop, check game_state, branch to GameOver or loop per spec.md FR-003
- [x] T026 [US1] Implement `Delay` routine in `firmware/games/snake/game.s` - tunable delay loop for ~100-200ms game tick (adjustable constant DELAY_COUNT) per spec.md SC-003

### Game Over (US1)

- [x] T027 [US1] Implement `GameOver` routine in `firmware/games/snake/game.s` - simple delay then jump to InitGame for auto-restart per spec.md acceptance scenario 5

### Main Entry (US1)

- [x] T028 [US1] Implement `main` in `firmware/games/snake/snake.s` - call InitGraphics, InitGame, jump to GameLoop per plan.md entry point at $0300
- [x] T029 [US1] Build and test basic gameplay on hardware - verify movement, food collection, growth, wall collision, self collision, auto-restart per spec.md SC-001 through SC-007

**Checkpoint**: User Story 1 complete - fully playable Snake game with core mechanics

---

## Phase 4: User Story 2 - Visual Feedback and Effects (Priority: P2)

**Goal**: Add visual polish with distinct colors and death animations

**Independent Test**: Trigger game events (eat food, die) and observe visual effects - color flash on food collection, death animation on collision

### Enhanced Color Palette (US2)

- [x] T030 [P] [US2] Verify palette includes all effect colors in `firmware/games/snake/graphics.s` - confirm COLOR_FLASH1 (yellow), COLOR_FLASH2 (orange), COLOR_FLASH3 (red) are loaded per contracts/gpu-interface.md

### Food Collection Effect (US2)

- [x] T031 [US2] Implement `FoodFlash` routine in `firmware/games/snake/effects.s` - brief color change on food cell when eaten (optional pulse using frame_counter) per spec.md US2 acceptance scenario 1

### Death Animation (US2)

- [x] T032 [US2] Implement `DeathAnimation` routine in `firmware/games/snake/effects.s` - flash snake from green to yellow/orange/red over several frames, or flash background per spec.md US2 acceptance scenario 2
- [x] T033 [US2] Update `GameOver` in `firmware/games/snake/game.s` - call DeathAnimation before restart delay per spec.md FR-011

### Integration (US2)

- [x] T034 [US2] Update `CheckFoodCollision` in `firmware/games/snake/game.s` - call FoodFlash when food eaten
- [x] T035 [US2] Test visual effects on hardware - verify food flash and death animation are visible and distinct per spec.md SC-006

**Checkpoint**: User Story 2 complete - game has visual polish with color effects

---

## Phase 5: User Story 3 - Score Display (Priority: P3)

**Goal**: Display current score on screen

**Independent Test**: Eat food and verify displayed score increments correctly

### Score Rendering (US3)

- [x] T036 [US3] Implement `DrawDigit` routine in `firmware/games/snake/score.s` - render single digit (0-9) as 3x5 pixel pattern in VRAM at specified position
- [x] T037 [P] [US3] Create digit bitmap data in `firmware/games/snake/data.s` - 10 digit patterns (0-9) as 3x5 pixel bitmaps (15 bytes each or compressed)
- [x] T038 [US3] Implement `DrawScore` routine in `firmware/games/snake/score.s` - convert score_lo/score_hi to decimal digits, draw at fixed screen position (e.g., top-left corner) per spec.md US3 acceptance scenario 1

### Score Integration (US3)

- [x] T039 [US3] Reserve score display area in grid - e.g., top row (y=0) excluded from gameplay, or overlay in corner
- [x] T040 [US3] Update `InitGame` in `firmware/games/snake/game.s` - call DrawScore after screen clear
- [x] T041 [US3] Update `CheckFoodCollision` in `firmware/games/snake/game.s` - call DrawScore after score increment per spec.md US3 acceptance scenario 2
- [x] T042 [US3] Test score display on hardware - verify score appears and increments correctly

**Checkpoint**: User Story 3 complete - score is displayed and updated during gameplay

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, cleanup, and final verification

- [x] T043 [P] Create README.md in `firmware/games/snake/README.md` - document build instructions, controls, gameplay, and customization options
- [x] T044 [P] Add inline comments to all assembly source files explaining key algorithms (movement, collision, VRAM access) per constitution educational clarity principle
- [x] T045 Code review for clarity - verify variable names are descriptive, magic numbers are replaced with constants
- [x] T046 Verify binary size fits in RAM - check snake.bin is under 4KB to fit at $0300 with room for stack/heap
- [x] T047 Test extended gameplay session (5+ minutes) - verify no crashes, memory corruption, or graphical glitches per spec.md SC-005
- [x] T048 Update `specs/006-snake-game-port/quickstart.md` with final build and run instructions if changed

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Foundational - core gameplay
- **User Story 2 (Phase 4)**: Depends on User Story 1 - visual effects build on working game
- **User Story 3 (Phase 5)**: Depends on User Story 1 - score display needs working game loop
- **Polish (Phase 6)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Depends on User Story 1 - effects integrate with collision handlers
- **User Story 3 (P3)**: Depends on User Story 1 - score integrates with food collection

### Within Each Phase

- Graphics routines (InitGraphics → LoadPalette → ClearScreen → PlotCell)
- Game state initialization before game loop
- Collision detection before game over handling
- Core gameplay before visual effects

### Parallel Opportunities

**Phase 1 (Setup)**:
- T003 (Makefile) and T004 (constants) can run in parallel

**Phase 2 (Foundational)**:
- T007 (ClearScreen), T009 (row_table), T010 (PollKeyboard), T011 (GetRandom), T012 (GetRandomX/Y) can all run in parallel after T005/T006

**Phase 4 (US2)**:
- T030 (verify palette) can run in parallel with other tasks

**Phase 5 (US3)**:
- T037 (digit bitmaps) can run in parallel with T036 (DrawDigit implementation)

**Phase 6 (Polish)**:
- T043 (README), T044 (comments) can run in parallel

---

## Parallel Example: Foundational Phase

```bash
# After T005/T006 complete, launch these in parallel:
Task: "Implement ClearScreen routine in firmware/games/snake/graphics.s"
Task: "Generate row_table data in firmware/games/snake/data.s"
Task: "Implement PollKeyboard routine in firmware/games/snake/input.s"
Task: "Implement GetRandom routine in firmware/games/snake/input.s"
Task: "Implement GetRandomX and GetRandomY routines in firmware/games/snake/input.s"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T004)
2. Complete Phase 2: Foundational (T005-T013)
3. Complete Phase 3: User Story 1 (T014-T029)
4. **STOP and VALIDATE**: Test on hardware - should have fully playable Snake
5. Deploy/demo MVP

### Incremental Delivery

1. Complete Setup + Foundational → Graphics library ready
2. Add User Story 1 → Test on hardware → **MVP Ready!**
3. Add User Story 2 → Test visual effects → Enhanced experience
4. Add User Story 3 → Test score display → Complete feature
5. Polish phase → Documentation and cleanup

### Estimated Task Distribution

| Phase | Tasks | Parallel Opportunities |
|-------|-------|----------------------|
| Setup | 4 | 2 parallel |
| Foundational | 9 | 5 parallel |
| User Story 1 | 16 | Sequential (dependencies) |
| User Story 2 | 6 | 1 parallel |
| User Story 3 | 7 | 1 parallel |
| Polish | 6 | 2 parallel |
| **Total** | **48** | |

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story builds on previous (US2/US3 require US1 working)
- Manual testing on hardware is the primary validation method
- Assembly code should be well-commented for educational value
- Commit after each task or logical group completes
