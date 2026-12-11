# FPGA Neural-Network Insulin Controller

An AI insulin-dosing controller running in Verilog on a Nexys A7, closing the loop with a simulated diabetes patient.

**Team members:** Mykhaylo Hychka, Camden Lussier, Joseph Arens

We trained a small neural network with reinforcement learning to choose insulin doses for a virtual Type 1 diabetes patient, then implemented it in fixed-point Verilog on a Nexys A7-100T FPGA. A laptop runs the open-source simglucose patient simulator and streams 14 glucose and insulin features to the board over a CRC-checked UART link; the FPGA computes the next dose and sends it back, with no soft-core processor involved. Our second-generation core uses 64 parallel DSP48E1 lanes, each with its own local weight ROM (a weight-stationary design like Google's TPU), cutting a decision from 5,831 clock cycles to 161 in simulation. Code and documentation: https://github.com/MykhayloHychka/EC-311-Final-Project

**Slides:** [EC 311 — FPGA Insulin Controller.pptx](<EC 311 — FPGA Insulin Controller.pptx>)

## Demo Video

**Video:** [EC311 Final Project Demo Video](https://drive.google.com/file/d/1zGYTxyjc_vmYC_fsRfYi1pkdA1c8EEG-/view?usp=sharing)

## Project Overview

A continuous glucose monitor and an insulin pump together act like an artificial pancreas. Our system splits that loop between a laptop and the FPGA:

1. The laptop runs a virtual patient in **simglucose** and, every simulated 5 minutes, packs 14 input features into a request frame.
2. The FPGA receives the frame over UART, checks it, and runs a 14 → 64 → 64 → 1 neural network (5,185 parameters) in fixed-point hardware.
3. The FPGA replies with the insulin amount for the next 5 simulated minutes, capped at 0.634 units.
4. The laptop gives that dose to the virtual patient and the loop repeats.

The model was trained on the laptop with reinforcement learning, using a Gaussian-shaped reward centered on healthy glucose plus an extra penalty for lows. At 320,000 training steps it kept the simulated patient in range 88.3% of the time. The trained weights were then frozen (release `FPGA_FROZEN_320K_V1`) and exported as memory files for the FPGA.

This is a simulated-patient school project. It does not control a real insulin pump.

## Repository Layout

| Branch | Contents |
|---|---|
| `main` | This README and the presentation |
| [`verilog`](https://github.com/MykhayloHychka/EC-311-Final-Project/tree/verilog) | `FPGA_64Lane_DistributedROM_v1 (1).zip`: the full FPGA design (RTL, testbenches, constraints, weight memories, scripts, reports) |
| [`python-environment`](https://github.com/MykhayloHychka/EC-311-Final-Project/tree/python-environment) | The Windows Python host: patient simulation, UART link, launchers and verification docs |

## How to Run

You need a Nexys A7-100T, Vivado, Python 3, and (for the quick checks) Icarus Verilog. Download and extract the zip from the `verilog` branch.

1. **Run the simulation checks** from the extracted folder:
   ```
   python scripts/generate_lanes.py
   python model/gen_uart_vectors.py
   python scripts/verify.py --iverilog-dir C:/iverilog/bin
   ```
   Add `--nominal-uart` to run the UART tests at the real 115,200 baud. Inside a Vivado command shell, `scripts\run_xsim.bat` runs the same checks with Vivado's simulator.
2. **Build the bitstream** on a computer with Vivado:
   ```
   vivado -mode batch -source scripts/build_vivado.tcl -tclargs bitstream
   ```
   The script synthesizes, places and routes, checks timing, and only then writes the bitstream. Program the board with Vivado's Hardware Manager.
3. **Talk to the board** over USB (replace `COM5` with your board's port):
   ```
   python -m pip install -r requirements_host.txt
   python reference/host_bridge.py info --port COM5
   python reference/host_bridge.py golden --port COM5
   ```
   `info` should report the frozen model and a 12,000,000 Hz processing clock.
4. **Run the closed loop.** Download the `python-environment` branch, double-click `START_HERE.cmd`, and choose 1 (check environment), then 2 (short software demo). With the board programmed, run `.\run.ps1 simulate --port COM5`.

To make the Vivado project by hand: part `xc7a100tcsg324-1`, add every file in `rtl/` as design sources and `constraints/nexys_a7_100t.xdc` as the constraint. The top module is `glucose_fpga_top`.

## Code Structure

```
FPGA_64Lane_DistributedROM_v1/
├── rtl/            Verilog design
├── tb/             Verilog testbenches
├── constraints/    nexys_a7_100t.xdc
├── mem/            frozen weights, biases, golden vectors, per-lane ROM files
├── model/          UART test-vector generator
├── scripts/        lane packing, verification runner, Vivado build and power scripts
├── reference/      Python reference model, link protocol, original single-lane core
└── reports/        simulation logs and resource mapping
```

| Module | What it does |
|---|---|
| `glucose_fpga_top` | Connects everything to the board pins; reset and optional diagnostics |
| `glucose_clock12` | MMCM that turns the 100 MHz board clock into the shared 12 MHz clock |
| `uart_rx` / `uart_tx` | Receive and send serial bytes at 115,200 baud, 8N1 |
| `glucose_uart_link` | Frame parser: sync bytes `A5 5A`, version, type, length, CRC-16, replies and error codes |
| `glucose_mlp_core` | Scheduler for the three layers, activation buffers, fixed-point rounding/clamping and the final output reduction |
| `glucose_lane` | One of 64 compute lanes: a 79-weight local ROM plus one DSP48E1 multiply-accumulate |
| `frozen_lanes.vh` | Generated weight contents for all 64 lanes |
| `model_constants.vh` | Fixed-point formats, dose cap and model identity constants |

| Testbench | What it checks |
|---|---|
| `tb_mlp_core` | 293 golden vectors through the core, including hidden-layer values |
| `tb_uart_link` + `tb_uart_cases.vh` | 28 protocol cases: good frames, bad CRCs, wrong lengths, timeouts |
| `tb_board` | Full board wrapper with an independent 115,200-baud host |
| `tb_idle_reset` | Reset recovery in all 15 core states and idle behavior |
| `tb_power` | Activity capture for Vivado power analysis |

## How It Works

- **Fixed point:** inputs, activations and weights are signed 16-bit with 10 fraction bits; products and sums keep 20 fraction bits in 48-bit DSP accumulators. Values are saturated instead of wrapping.
- **64 lanes, weights stay put:** the widest layer has 64 neurons, so there is one lane per neuron. Each lane stores its own 79 weights (14 + 64 + 1) in a small local ROM, and only the current input is broadcast to all lanes each clock. Moving weights out of one shared memory would have been the bottleneck.
- **Same hardware for every layer:** the 64 lanes compute hidden layer 1, then hidden layer 2, then their 64 output products are added one by one in lane 0. No adder tree is needed.
- **One clock:** an MMCM makes a single 12 MHz clock for UART, parsing and compute, so there is no clock-domain crossing.
- **Safety:** the dose is capped, arithmetic overflow raises a fault instead of a wrong answer, and bad frames are rejected by the CRC check.

## Results and Verification

| Check | Result |
|---|---|
| 293 golden vectors (sums, hidden activations, outputs) | Bit-exact match with the Python model, using the official Xilinx DSP48E1 simulation model |
| 35 extra full-range test vectors | Pass |
| 28 UART protocol cases at 115,200 baud | Pass |
| Board wrapper: INFO request and all-zero INFER | Pass, exact |
| Reset in each of 15 core states | Pass, exact recovery |
| Original single-lane core, same 293 vectors | Pass |
| Software model: 22 acceptance tests, ten 48-hour simulated patients | Pass |

| Metric | Original single-lane core | 64-lane core |
|---|---:|---:|
| Clock cycles per decision (simulation) | 5,831 | 161 |
| Time per decision at its clock | 58.3 µs at 100 MHz | 13.4 µs at 12 MHz |
| DSP48E1 slices | — | 65 (64 lanes + output scaling) |
| LUTs (core only, unplaced Yosys mapping) | — | 10,374 |

The timing numbers are simulated cycle counts converted to time, not board measurements. UART transfer (about 5 ms round trip) dominates each decision either way. The resource numbers come from an open-source mapping of the core, not a full Vivado place-and-route.

> **Team:** add your Vivado build and on-board test results here if you ran them.

## What We Created vs. What We Used

**Created by our team:** the dosing model and its reward design, the fixed-point quantization, the 64-lane weight-stationary inference core, the UART frame protocol, and the Python host that connects simglucose to the board.

**Existing pieces we used:** Xilinx DSP48E1 and MMCM primitives, the UART serial standard, the simglucose patient simulator, Python libraries (NumPy, SciPy, pandas, matplotlib, pyserial), Icarus Verilog, Yosys and Vivado.

## AI Use

- We used AI for much of our background research and to understand how we could train a personalized insulin controller in simulation and run the trained model on an FPGA.

- AI wrote all the Python and Verilog we developed for this project, including the Python code used to train our model. Our team set the specifications and chose the model inputs, network size, reward function, and hardware architecture.

- On the software side, we used AI to revise the training code quickly as we tried different inputs, network sizes, and reward functions. On the hardware side, we tested a design with one multiplication unit, then moved to 64 parallel multiply-accumulate lanes.

- This approach let us spend most of our time running tests, comparing results, and deciding what to change. We repeated that process across many versions of the model and hardware.

## Development Challenges and Lessons Learned

- **The single multiplier was too slow.** The first core did all 5,056 multiplies one at a time (5,831 cycles). Adding 64 multipliers only helps if they all get a new weight every clock, which one shared memory can't supply, so we gave each lane its own local ROM.
- **Corrupted serial data.** Bytes can be lost or garbled on the USB-UART link, so every frame carries sync bytes, a length and a CRC-16, and bad frames are rejected with an error code.
- **Overflow can't be silent.** In a dosing system, a wrapped number could look like a valid dose. We saturate values and raise a fault flag on overflow instead.
- **One clock is simpler.** Running UART, parsing and compute on one 12 MHz clock removed the need for clock-domain-crossing logic, and the 64-lane core is still about 4.35× faster than the original at 100 MHz.
- **Simulation is not hardware.** Our cycle counts and resource numbers come from simulation and an open-source mapping; real timing, power and on-board latency still need Vivado and board measurements.
