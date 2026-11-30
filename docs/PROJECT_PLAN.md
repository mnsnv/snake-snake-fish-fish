# Team Implementation Plan

## Phase 0 — Repository & System Design

**Target: Nov 30 – Dec 3**

| Member | Responsibilities |
|---|---|
| Phrommin | Define VGA resolution, grid rendering, and display interfaces |
| Phudit | Define keyboard scan codes, control signals, and UI layout |
| Manatsanan | Define FSM states, game timing, testbench structure, and module interfaces |
| Tanakorn | Define snake data structures, movement rules, food logic, and collision rules |
| Prapavarin | Define top-level connections, clock-enable signals, and hardware constraints |

**Deliverables:** GitHub repository, README, project plan, block diagram, and agreed module interfaces.

## Phase 1 — Core Game Implementation

**Target: Dec 4 – Dec 6**

| Member | Responsibilities |
|---|---|
| Phrommin | Implement VGA timing, basic renderer, and seven-segment score display |
| Phudit | Implement keyboard input decoding and basic game UI |
| Manatsanan | Verify Game FSM, implement game timer, and develop FSM/collision testbenches |
| Tanakorn | Implement two-player snake movement, wrap-around, normal food, growth, and collision detection |
| Prapavarin | Implement top-level integration and game tick; connect and test core modules |

**Deliverables:**

- Two-player movement and wrap-around
- Normal food collection, growth, and score updates
- Basic collision detection and game-over logic
- Basic VGA graphics and seven-segment display
- Verified core modules with simulation evidence

**Milestone:** Core gameplay works in simulation, with hardware integration in progress.

## Phase 2 — Core Integration & Verification

**Target: Dec 7 – Dec 9**

| Member | Responsibilities |
|---|---|
| Phrommin | Integrate VGA renderer and seven-segment driver with live game data |
| Phudit | Integrate keyboard controls, menu inputs, and game screen UI |
| Manatsanan | Expand FSM and collision testbenches, debug integration, and record verification results |
| Tanakorn | Fix snake movement, food generation, growth, and collision edge cases |
| Prapavarin | Integrate modules into `snake_top.v` and test on Nexys A7 hardware |

**Deliverables:**

- Two-player playable game on the VGA monitor
- Working keyboard movement and collision-based winner detection
- Working food collection and seven-segment scores
- Core game verified through testbenches and hardware tests

**Milestone:** Stable playable core game.

## Phase 3 — Advanced Gameplay Features

**Target: Dec 10 – Dec 12**

| Member | Responsibilities |
|---|---|
| Phrommin | Render special food, map boundaries, and visual effects |
| Phudit | Implement menu navigation, map selection, and updated game UI |
| Manatsanan | Implement shrinking-map timer and controller; verify time-based game behavior |
| Tanakorn | Implement multiple-map movement/collision behavior and bonus-food growth |
| Prapavarin | Implement speed-boost control, sound effects, and advanced-feature integration |

**Deliverables:**

- Multiple selectable maps
- Shrinking playable area after 120 seconds
- Bonus food: +3 score and +3 body segments
- Speed food: 3-second boost
- Sound controls and updated game interface

**Milestone:** Advanced gameplay integrated and tested.

## Phase 4 — Final Testing & Delivery

**Target: Dec 13 – Dec 15 (Tentative)**

| Member | Responsibilities |
|---|---|
| Phrommin | Verify VGA display, seven-segment output, and graphics |
| Phudit | Verify keyboard controls, menu navigation, UI, and screen layout |
| Manatsanan | Run final testbenches, debug FSM/timing, and finalize technical documentation |
| Tanakorn | Fix gameplay bugs, review code, and organize the GitHub repository |
| Prapavarin | Conduct final hardware integration, prepare demo/video, and verify system operation |

**Deliverables:**

- Working FPGA demonstration
- Final testbench results and waveform captures
- Completed README and technical report
- Presentation slides and demo video
- Final public GitHub repository

## Development Rules

1. Every member must contribute Verilog source code and verification evidence.
2. Each member works on a separate feature branch.
3. Each module must have documented inputs and outputs.
4. Run simulation before opening a Pull Request.
5. Review changes before merging into `main`.
6. Update the project plan whenever a task is completed or blocked.
