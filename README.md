# Snake Snake Fish Fish

**CPE222 Digital Electronics and Logic Design — Final Project**

**Group:** G13  
**Platform:** Nexys A7-100T FPGA  
**Language:** Verilog HDL

## Project Overview

Snake Snake Fish Fish is a two-player Snake Battle game developed using Verilog HDL on the Nexys A7-100T FPGA board. Two players compete using one keyboard, while the game is displayed on a VGA monitor.

The objective is to survive longer than the opponent by avoiding collisions, collecting food, and growing the snake.

## Main Features

- **Two-player controls:** Player 1 uses WASD, while Player 2 uses arrow keys.
- **Wrap-around movement:** Snakes reappear on the opposite side when crossing the outer boundary.
- **Random food:** Normal food increases both score and snake length by 1.
- **Bonus food:** Increases both score and snake length by 3.
- **Speed food:** Temporarily increases movement speed for 3 seconds.
- **Collision detection:** Detects head-to-head, head-to-body, and self-collisions.
- **Winner determination:** The surviving player wins. Scores determine the winner if both players die simultaneously.
- **Multiple maps:** Players can select different map layouts.
- **Shrinking play area:** The playable area gradually decreases after 2 minutes.
- **Seven-segment display:** Shows Player 1's score on the left three digits and Player 2's score on the right three digits.
- **Game menu and sound:** Supports menu selection and sound controls through the keyboard.

## Project Structure

| Folder | Description |
|---|---|
| `rtl/` | Contains synthesizable Verilog HDL modules implementing the game logic and hardware controllers. |
| `tb/` | Contains Verilog testbenches for simulation and verification of individual modules. |
| `constraints/` | Contains FPGA pin assignments and timing constraints for the Nexys A7-100T board. |
| `docs/` | Contains project planning, module documentation, block diagrams, and reports. |

## Development Plan

See [PROJECT_PLAN.md](docs/PROJECT_PLAN.md) for development phases, task assignments, and project milestones.

## Development Status

**In Progress — Initial Development**

## Team Members

1. Phrommin Gatwatananitiporn — VGA & Display
2. Phudit Wongviriyasit — Game UI & Keyboard
3. Manatsanan Jongjeerangsub — Game FSM, Timer & Verification
4. Tanakorn Nuchjareeporn — Snake Logic & GitHub Management
5. Prapavarin Prasittiarpa — System Integration & Hardware Testing

## References

- [VHDL Snake](https://github.com/dmitry-kandiner/VHDL-Snake)
- [Snake Game — Devpost](https://devpost.com/software/snake-game-u3v1aq)
- [Digilent Nexys A7 Keyboard Demo](https://github.com/Digilent/Nexys-A7-100T-Keyboard)

## Build Instructions

Vivado setup, simulation instructions, and FPGA programming steps will be added during development.
