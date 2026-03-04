# ChickJangRunRun

Here's an explaination
https://www.canva.com/design/DAHC8z3ULhE/BTdu2VxRZw5Cx1W2Niitww/view

## 1. Game Concept and Gameplay

**Overview:** "Chicken Crossing Road" is an endless simulation game where the player controls a chicken to cross roads and rivers filled with obstacles. The goal is to travel as far as possible to achieve the highest score without getting hit by cars or falling into the water.

**Controls:** The game utilizes the push buttons on the board for directional movement:

| Button | Action   |
|--------|----------|
| BTNU   | Forward  |
| BTNL   | Left     |
| BTND   | Backward |
| BTNR   | Right    |

**Game Over Conditions:** The game ends if the player is hit by a car on the road or steps into the river without standing on a log. A video/GIF plays when the player loses.

**Scoring System:** Points are awarded as the player moves forward (Y-axis) past their previous maximum distance; moving backward does not decrease the score. The score is displayed on a 4-digit 7-segment display, supporting up to 9999 points before resetting to 0 and continuing.

---

## 2. Hardware and Software

**Hardware:** The main controller running the game logic is a Digilent Basys 3™ Artix-7 FPGA Trainer Board, which outputs video through a VGA cable to a monitor with a resolution of 1366x768 at a 60Hz refresh rate.

**Software:**
- **Vivado Design Suite 2015.4** was used for circuit design, writing Verilog code, synthesis, and generating the bitstream to program the FPGA.
- **Python 3.12.10** was used to write scripts for the asset pipeline, converting image files (GIF/PNG) into binary/hex formats to be stored in the FPGA's ROM.

---

## 3. System Architecture

**Finite State Machine (FSM):** The core game loop operates on an FSM with three main states: `IDLE` (standby mode waiting for the player to start), `PLAY` (active gameplay), and `DEAD` (game over, waiting to reset).

**Components:** The system consists of 7 Verilog HDL modules and 1 constraint file (`constraints.xdc`):

| Module           | Description                                                         |
|------------------|---------------------------------------------------------------------|
| `game_logic`     | Manages physics, procedural map generation, and collision detection |
| `vga_ctrl`       | Generates timing signals and display coordinates                    |
| `pixel_renderer` | Draws pixels to the screen                                          |
| `sprite_roms`    | Stores image/sprite data in ROM                                     |
| `button_sync`    | Handles input debouncing                                            |

---

## 4. Graphics and Rendering

**Rendering Logic:** The system calculates pixel colors in real-time and uses Layering Priority to manage visuals:

| Layer  | Contents                                  |
|--------|-------------------------------------------|
| Top    | UI elements and Game Over visuals         |
| Middle | Game objects — player, cars, logs         |
| Bottom | Background environment                    |

**Memory Management:** Asset storage is optimized in the `sprite_roms` memory. The main player sprite uses detailed 12-bit RGB colors, while the game-over animation was compressed into a 1-bit monochrome format to save limited ROM space.

---

## 5. Development Challenges and Solutions

| Challenge | Solution |
|-----------|----------|
| **Unstable Button Inputs (Bouncing)** | Implemented a debouncing circuit to filter inputs and ensure accuracy |
| **Clock Frequency Mismatches** | Applied a Clock Divider to generate accurate pixel frequencies matching the monitor standard |
| **Limited ROM Size** | Converted the game-over GIF from 12-bit color to 1-bit black-and-white to fit within FPGA memory |
| **Vivado Software Bugs** | Mitigated freezing and errors by monitoring processes, restarting when stuck, and simplifying folder paths to avoid special characters |
| **Input Delay** | Switched from USB keyboard (which caused delay due to USB-to-PS/2 conversion bottlenecks) to the physical push buttons on the Basys 3 board |
