# Feature Specification: Snake Game Port

**Feature Branch**: `006-snake-game-port`
**Created**: 2026-01-09
**Status**: Draft
**Input**: User description: "Port Snake game to retrocpu platform using 4BPP graphics mode with 80x50 grid (2x2 cells), including visual effects for collisions and death"

## Overview

Port the classic Snake game to the retrocpu platform, adapting the open-source 6502-Snake-Game to use our GPU's 4BPP graphics mode. The game will feature an 80x50 playable grid (each cell rendered as 2x2 pixels on the 160x100 4BPP display), keyboard controls via PS/2 or UART, and enhanced visual effects leveraging the 16-color palette for game events like eating food, collisions, and game over states.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play Basic Snake Game (Priority: P1)

As a user, I want to play a functional Snake game where I control a snake that moves around the screen, eats food to grow longer, and must avoid hitting walls or itself.

**Why this priority**: This is the core game loop - without this, there is no game. Everything else builds on top of functional snake movement and collision detection.

**Independent Test**: Can be fully tested by loading the game, using arrow keys or WASD to control the snake, eating food, and observing growth. Delivers a playable Snake experience.

**Acceptance Scenarios**:

1. **Given** the game has started, **When** the user presses an arrow key or WASD, **Then** the snake changes direction accordingly (unless reversing into itself)
2. **Given** the snake is moving, **When** the snake head reaches the food, **Then** the snake grows by one segment and new food appears randomly
3. **Given** the snake is moving, **When** the snake head hits a wall, **Then** the game ends
4. **Given** the snake is moving, **When** the snake head hits its own body, **Then** the game ends
5. **Given** the game has ended, **When** a short delay passes, **Then** a new game starts automatically

---

### User Story 2 - Visual Feedback and Effects (Priority: P2)

As a user, I want visual feedback using colors to indicate game events like eating food, dying, and game status, making the game more engaging and polished.

**Why this priority**: Leverages the 16-color palette to enhance user experience beyond basic functionality. Not essential for playability but significantly improves the game feel.

**Independent Test**: Can be tested by triggering each game event and observing color changes - food collection changes food color briefly, death triggers screen flash or snake color change.

**Acceptance Scenarios**:

1. **Given** the snake eats food, **When** collision occurs, **Then** a brief visual effect is displayed (color flash or pulse)
2. **Given** the snake dies, **When** collision with wall or self occurs, **Then** a death animation plays (screen flash, snake color change, or fade effect)
3. **Given** the game is running, **When** displaying game elements, **Then** snake head, body, food, and background use distinct colors from the 16-color palette

---

### User Story 3 - Score Display (Priority: P3)

As a user, I want to see my current score (snake length or food eaten) displayed on screen so I can track my progress.

**Why this priority**: Adds game feedback but requires either character overlay or a dedicated screen area. Nice to have but not essential for gameplay.

**Independent Test**: Can be tested by eating food and verifying the displayed score increments correctly.

**Acceptance Scenarios**:

1. **Given** the game is running, **When** displaying the game screen, **Then** the current score is visible
2. **Given** the snake eats food, **When** the score updates, **Then** the displayed score increments by one

---

### Edge Cases

- What happens when the snake fills most of the screen? Game continues until collision; player effectively "wins" if they fill the entire grid.
- How does the system handle rapid key presses? Only the most recent valid direction change is applied per game tick to prevent self-collision from buffered inputs.
- What happens if food spawns on the snake body? Food position is regenerated until it lands on an empty cell.
- How does the game handle if no keyboard input is available? Snake continues moving in current direction.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Game MUST render the playing field as an 80x50 grid using 4BPP graphics mode (160x100 pixels, 2x2 pixels per cell)
- **FR-002**: Game MUST display a snake that starts with 3-4 segments at a defined starting position
- **FR-003**: Snake MUST move continuously in the current direction at a consistent speed
- **FR-004**: Game MUST accept directional input via keyboard (WASD or arrow keys) to change snake direction
- **FR-005**: Game MUST prevent the snake from reversing direction directly into itself (e.g., cannot go left when moving right)
- **FR-006**: Game MUST detect collision between snake head and food, causing snake growth and food respawn
- **FR-007**: Game MUST detect collision between snake head and walls (screen boundaries), triggering game over
- **FR-008**: Game MUST detect collision between snake head and snake body, triggering game over
- **FR-009**: Game MUST generate food at random positions that do not overlap with the snake body
- **FR-010**: Game MUST display distinct colors for: background, snake head, snake body, food
- **FR-011**: Game MUST implement a game over state with visual indication before restarting
- **FR-012**: Game MUST use software-based pseudo-random number generation for food placement
- **FR-013**: Game MUST be loadable via the existing program loader (XMODEM upload to $0300)

### Key Entities

- **Snake**: Collection of grid positions representing head and body segments; has direction, length, and color attributes
- **Food**: Single grid position with random placement; has type/color for potential variety
- **Game State**: Current mode (playing, game over), score, snake data, food position
- **Grid Cell**: Logical unit (2x2 pixels) that can contain: empty, snake head, snake body, food, or wall

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Game loads and starts successfully via the standard program loader within 5 seconds
- **SC-002**: Snake responds to directional input within one game tick (smooth, responsive controls)
- **SC-003**: Game runs at a playable speed (approximately 5-10 moves per second, adjustable via delay loop)
- **SC-004**: All 80x50 grid cells are usable for gameplay without visual artifacts
- **SC-005**: Game can be played for at least 5 minutes without crashes or graphical glitches
- **SC-006**: Visual distinction between game elements (snake, food, background) is clear to the player
- **SC-007**: Game correctly detects all collision types (wall, self, food) without false positives or misses

## Assumptions

- PS/2 keyboard input is available via the existing keyboard handler, or UART input can be used as fallback
- The 4BPP GPU mode (160x100, 16 colors) is fully functional from feature 005
- A simple LFSR-based PRNG will provide sufficient randomness for food placement
- Game speed can be controlled via CPU delay loops at 12MHz without need for VBlank timing
- The game will be written in 6502 assembly, based on the 6502-Snake-Game open source code
- Binary will fit within available RAM when loaded at $0300

## Out of Scope

- Sound effects (no audio hardware currently)
- High score persistence (no filesystem)
- Multiple difficulty levels (can be added later)
- Two-player mode
- Hardware sprites (using framebuffer-only approach)
