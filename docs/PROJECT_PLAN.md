# Team Implementation Plan

## Phase 0 — Project Planning & Repository Setup
**Target: Nov 13 – Dec 3**

| Member | Responsibilities |
|---|---|
| Phrommin | Plan VGA timing, rendering, and display interfaces |
| Phudit | Design game UI, map layouts, and keyboard controls |
| Manatsanan | Design Game FSM, module interfaces, and initial testbench |
| Tanakorn | Plan snake movement, food generation, and collision logic |
| Prapavarin | Plan system integration, clock signals, and hardware constraints |

**Deliverables:** Project proposal, GitHub repository (created Nov 30), README, block diagram, and module interfaces.

**Milestone:** System design completed and ready for coding.

## Phase 1 — Core Game Implementation
**Target: Dec 4 – Dec 6**

| Member | Responsibilities |
|---|---|
| Phrommin | Implement VGA timing, renderer, and seven-segment display |
| Phudit | Implement keyboard controller and basic game UI |
| Manatsanan | Complete Game FSM, game timer, and testbenches |
| Tanakorn | Implement snake movement, wrap-around, food, growth, and collision |
| Prapavarin | Implement game tick, top-level module, and basic integration |

**Deliverables:** Core Verilog modules and simulation results.

**Milestone:** Core game logic works in simulation.

## Phase 2 — Integration & Hardware Testing
**Target: Dec 7 – Dec 8**

| Member | Responsibilities |
|---|---|
| Phrommin | Integrate VGA renderer and seven-segment display |
| Phudit | Integrate keyboard controls and game UI |
| Manatsanan | Test FSM, collision logic, and debug integration |
| Tanakorn | Fix movement, food, and collision issues |
| Prapavarin | Integrate modules and test on Nexys A7 hardware |

**Deliverables:** Playable two-player Snake game on VGA.

**Milestone:** Core gameplay works on FPGA hardware.

## Phase 3 — Advanced Features
**Target: Dec 9**

| Member | Responsibilities |
|---|---|
| Phrommin | Render special food, maps, and visual effects |
| Phudit | Implement map selection and menu navigation |
| Manatsanan | Implement shrinking-map controller and timing verification |
| Tanakorn | Implement bonus-food growth and map collision |
| Prapavarin | Implement speed boost, sound, and feature integration |

**Deliverables:** Multiple maps, shrinking area, bonus food, speed boost, and sound (as feasible).

**Milestone:** Advanced features integrated and tested.

## Phase 4 — Final Testing & Presentation
**Target: Dec 10 – Dec 11**

| Member | Responsibilities |
|---|---|
| Phrommin | Verify VGA graphics and seven-segment display |
| Phudit | Verify keyboard controls, menus, and UI |
| Manatsanan | Run final testbenches and complete technical documentation |
| Tanakorn | Fix gameplay bugs and organize GitHub source code |
| Prapavarin | Complete hardware testing, demo video, and integration |

**Deliverables:** Final source code, README, report, slides, demo video, and working FPGA demonstration.

**Milestone: Final Presentation — December 11, 2026.**

## Development Rules

1. Each member contributes Verilog code and testbenches.
2. Work on separate Git branches and submit Pull Requests.
3. Agree on module interfaces before integration.
4. Test modules before merging into `main`.
5. Prioritize core gameplay before advanced features.
