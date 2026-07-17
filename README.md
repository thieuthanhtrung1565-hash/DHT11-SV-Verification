# DHT11 Controller - SystemVerilog Verification Environment

This repository contains a complete, robust SystemVerilog Verification Environment for a DHT11 Temperature and Humidity Sensor Controller. The testbench is built from scratch using Object-Oriented Programming (OOP) principles and advanced verification techniques to ensure the RTL design strictly adheres to the 1-wire protocol timing constraints.

## 🌟 Key Features & Verification Highlights

* **Advanced SystemVerilog Assertions (SVA):** Implemented strict timing and protocol checks using temporal operators (`|=>`, `s_until`) and system functions (`$past`, `$stable`). Ensures data latching stability and catches any glitching during MCU bus-takeover phases.
* **Robust Reset Handling (Watchdog Pattern):** Developed a concurrent monitoring mechanism utilizing `fork ... join_any` and `disable fork`. This ensures the testbench dynamically flushes mailboxes, kills pending threads, and recovers gracefully during unexpected, on-the-fly reset assertions without deadlocking.
* **Inter-Process Communication (IPC):** Structured communication between Testbench components (Generator, Driver, Monitor, Scoreboard) using SystemVerilog `mailboxes`.
* **Centralized Environment Control:** Encapsulated test scenarios within a centralized Environment (ENV) class to manage component synchronization and dynamic garbage collection across multiple transaction loops.

## 🏗️ Testbench Architecture

The verification environment follows a standard layered architecture:

* **Generator:** Creates randomized transaction objects (stimulus).
* **Driver:** Translates transaction objects into pin-level 1-wire protocol toggles to drive the DUT.
* **Monitor:** Passively samples the bus through a `clocking block` (to avoid race conditions/input skew) and reconstructs the data packets.
* **Scoreboard:** Compares the expected transactions from the Generator with the actual transactions captured by the Monitor to evaluate the DUT's correctness.



## 📂 Directory Structure

```text
├── assertion/    # SVA properties and binding modules
├── pkg/          # SystemVerilog packages (typedefs, parameters)
├── rtl/          # DUT source code (dht11_interface.sv, etc.)
├── tb/           # Verification IP (Top, ENV, Driver, Monitor, Scoreboard, Tests)
└── .gitignore    # Excludes EDA tool generated files
```

## 🚀 How to Run (QuestaSim)

To run the simulation in QuestaSim, execute the following commands in the Transcript window:

```bash
# 1. Navigate to the project directory (Change path if necessary)
cd D:/Questa/Project/PROJECT_1_DHT11 

# 2. Compile the design and testbench with include directories
vlog +incdir+pkg +incdir+assertion +incdir+tb rtl/module_dht11.sv tb/tb_top.sv

# 3. Run the simulation with full visibility for debugging and waveform
vsim -voptargs=+acc work.tb_top
```
📊 Simulation Results

The environment successfully verifies the DUT against standard data transmission and extreme reset-recovery edge cases.

<img width="627" height="806" alt="image" src="https://github.com/user-attachments/assets/52b6c77c-89b3-4297-8eb7-b712bc162a20" />


Author: Thieu Trung

Focus: RTL Design & Hardware Verification
