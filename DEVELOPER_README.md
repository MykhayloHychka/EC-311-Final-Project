# FPGA Python Communication Environment

The Windows environment is ready in this folder. It runs **simglucose adult#001**,
computes the frozen actor's 14 causal inputs, sends UART v1 requests, and applies
each accepted response over the next five simulated minutes. `--mock` uses the
same packets and integer model without a board. The default episode is 48 hours.
There are no real-time sleeps.

The actor remains **FPGA_FROZEN_320K_V1**, 14 → 64 → 64 → 1. Its six ROMs,
checkpoint and reference inputs were copied unchanged. No training is performed.
This project controls a simulated patient only.

## Start on this computer

Open PowerShell in this folder:

```powershell
cd 'C:\Users\joey4334\Documents\Codex\2026-12-04\new-chat\fpga_python'
.\run.ps1 doctor
.\run.ps1 bringup --mock
.\run.ps1 simulate --mock --scenario-seed 200000
```

The short command runs **12 decisions = one simulated hour**. The full command
runs **576 decisions = 48 simulated hours**, plus the original six-hour basal
warm-up. Output folders receive unique timestamped names by default. An explicit
`--output` must name a new folder; previous results are never overwritten.

The local `.runtime\python.exe` is Python 3.12.10 with its own dependency copies,
including pyserial 3.5. It does not depend on the old project's package paths,
broken venv launcher, PyTorch, stable-baselines3, or a system PATH change.
`requirements_runtime_lock.txt` records the exact installed distributions.

If PowerShell's script policy prevents a command, use this per-process command:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run.ps1 bringup --mock
```

The direct Python equivalents also work:

```powershell
.\.runtime\python.exe -X utf8 tools\host_bridge.py golden --reference
.\.runtime\python.exe -X utf8 tools\simulate_fpga.py --reference --max-decisions 12
```

## Set up another Windows computer

The source ZIP excludes the large runtime. On this computer, or another computer
with a working embedded Python 3.12 simulator environment, run:

```powershell
.\setup.ps1 -SourcePython 'C:\path\to\working\.runtime\python.exe'
```

This copies only the dependency closure into a new local runtime. It installs
pyserial from the bundled official PyPI wheel after checking its SHA256. It never
changes the source runtime. The default source path is Joey's December 1 runtime.
This copy method was executed and verified for this project.

For a clean computer, install official **64-bit Python 3.12**, enable its `py`
launcher, and use:

```powershell
.\setup.ps1 -Fresh
```

The fresh path creates `.venv`, installs `requirements_host.txt`, and needs
Internet access. That online clean-install path was not executed in this task;
package downloads from the restricted shell were unavailable. The already-built
local runtime and offline pyserial install were verified. Do not use Python 3.14
for these pinned NumPy/SciPy versions. `run.ps1` selects `.runtime`, then `.venv`.

## Software verification

```powershell
.\run.ps1 checks
.\run.ps1 golden --mock --report results\golden_mock_new.json
.\run.ps1 validate --mock --output results\validation_mock_new
.\run.ps1 compare results\validation_mock_new
```

`checks` verifies frozen asset hashes, runs all 22 acceptance tests, checks all
293 mock golden transactions with zero code tolerance, and executes both partner
Python mirrors in temporary copies. It writes logs and a JSON receipt.

`validate` runs the ten frozen 48-hour scenarios (seeds 200000–200009), writes one
plot and full logs per scenario, and reports equal-episode means. A failed or
incomplete scenario cannot count as a successful validation. `--episodes 1` is
available for a single complete episode.

Actual results are recorded in [VERIFICATION.md](VERIFICATION.md). Software
success does not establish Verilog simulation, bitstream initialization, timing
closure or physical UART operation.

## Connect the Nexys A7

Use the Nexys A7-100T's **PROG/UART USB connector**, power on, and program the
partner bitstream with Vivado. Python does not program the FPGA. Confirm the
board revision and build against the partner's board constraints before use.

```powershell
.\run.ps1 ports
.\run.ps1 info --port COM5 --report results\board_info.json
.\run.ps1 golden --port COM5 --report results\board_golden.json
.\run.ps1 bringup --port COM5 --output results\bringup_fpga_01
.\run.ps1 simulate --port COM5 --scenario-seed 200000 --output results\full_fpga_200000
.\run.ps1 validate --port COM5 --output results\validation_fpga_01
```

Replace `COM5` with the explicit device shown by `ports`/Device Manager. Port
discovery reports device, USB VID/PID, serial number, location and interface; it
does not send commands to arbitrary devices. USB labels identify a candidate
port; the **INFO response identifies the loaded model**. Close serial monitors
and terminals that might hold that port open.

INFO must match all of these before the patient warm-up starts:

| Item | Required value |
| --- | --- |
| Protocol / arithmetic revision | 1 / 1 |
| Actor dimensions | 14, 64, 64, 1 |
| Cap unsigned32 F20 | 664535 (`0x000A23D7`) |
| Full model SHA256 | `f7b09961e1f76b8ccbd95e371cd5428f8260bbb541935a328562d686fb62ec03` |
| Processing clock reported by physical board | 100,000,000 Hz |
| Mock clock | 0 Hz, deliberately accepted only in mock mode |

Each inference checks status, sequence, CRC, model tag, z range, and the exact
amount decoding. By default it also computes the frozen integer model locally
and requires the **same z and amount codes before applying a dose**. Use
`--no-reference-check` only to measure host performance after validation.

The link uses **115200 baud, 8N1, no flow control**, one outstanding request,
two retries after the first attempt and a two-second response timeout per
attempt. `--baud`, `--timeout` and `--retries` are available for explicit matching
builds. Retries reuse the same bytes and sequence. A response is applied once.
Timeouts, malformed replies, board errors and shadow mismatches stop the run,
preserve failure logs and return a nonzero exit status. There is no fallback dose
or automatic continuation of a failed simulation.

The board retains its last inference cache across host exits. A randomized
starting sequence reduces accidental reuse; it is not a cache-reset handshake.
If error 5 reports a cached sequence conflict, reset the board and start a new
run. Never resume a partial failed simulation as if its state were preserved.

## Features and timing

Python reuses the frozen `host_source` without changing feature generation,
sensor initialization, hidden meal schedule, warm-up or simulated pump behavior.

| Index | Causal feature | Normalization |
| --- | --- | --- |
| 0–7 | CGM at ages 0, 5, 10, 15, 30, 45, 60, 120 minutes | `(CGM - 140) / 100` |
| 8 | Least-squares 15-minute slope, 4 samples | slope / 2 |
| 9 | Least-squares 30-minute slope, 7 samples | slope / 2 |
| 10 | Current 15-minute slope minus 15-minute-old slope | difference / 2 |
| 11 | Mean over 0–60 minutes, 13 samples | `(mean - 140) / 100` |
| 12 | Estimated IOB from 72 actual completed doses | IOB / 2.4199027607470334 |
| 13 | Previous actual five-minute dose | dose / 0.63375 |

There are 25 CGM samples and 72 dose-history entries, newest first. At reset all
25 CGM entries are primed with final warm-up CGM. Insulin history uses actual
six-hour warm-up delivery. The exact 72-coefficient remaining-action kernel is
checked against the model manifest. Future meals, meal sizes, future CGM and
scenario IDs are excluded from the actor. Meals appear only in diagnostic logs.

Normalized float32 features are clipped, multiplied by 1024, rounded to nearest
with ties to even, and saturated to signed16. Signed fixed-point inference is
bit-exact to the release's independent memory reference.

At time t: prepare inputs → request inference → validate reply → convert the
**entire next-five-minute amount** to U/min by dividing by five → execute five
one-minute patient steps → update actual-dose/CGM history → request again.
The returned amount is neither U/hour nor an extra bolus; no basal amount is
added during model-controlled intervals. The original float32 action conversion
and pump quantization are preserved. Returned, requested and actually applied
amounts can differ slightly and are logged separately.

The host advances as soon as a request completes. Neither Python nor RTL waits
five wall-clock minutes. Hardware performance depends on USB, UART, driver and
core latency and has not been measured here.

## Outputs

| File | Contents |
| --- | --- |
| `run.json` | Runtime, frozen digest, transport settings and scenario seed |
| `feature_contract.json` | Feature order, normalizers and exact IOB kernel |
| `initial_state.json` | Warm-up endpoint, histories, normalized inputs and codes |
| `transactions.csv` | All 14 input codes, sequence, attempts, packet hex, latency, z and returned/applied amount |
| `trace.csv` | Five-minute CGM, latent interstitial glucose, requested/applied insulin, features, reward and diagnostic meals |
| `link_events.jsonl` | Raw TX/RX chunks, response metadata, ignored stale sequences and retries |
| `summary.json` | Complete/partial/failed status, coverage, metrics, elapsed simulated time and speedup |
| `glucose_insulin.png` | Glucose and interval-aligned insulin plot; partial runs are labeled |
| `error.txt` | Exception details when a run fails |

Logs flush after each transaction/interval. A failed link may leave empty CSVs
when no inference was accepted. Short bring-up traces report partial coverage
and never count as complete 48-hour validation. The reported simulation wall time
includes warm-up and loop work, excluding imports and final plot rendering.

## Project layout

- `tools/`: adapted bridge/codec, simulator, reports and verification commands.
- `tests/`: frozen checks plus simulator/transport boundary acceptance tests.
- `reference/frozen/`: untouched handoff, checkpoint, ROMs, fixtures, host source.
- `reference/partner/`: safely extracted original partner archive.
- `results/`: completed software evidence and future board runs.
- `vendor/`: official pyserial wheel for offline setup.
- `scripts/bootstrap_runtime.py`: copies a working embedded runtime locally.

The original December 1 handoff and Downloads archive remain reference inputs.
See [PROTOCOL_AUDIT.md](PROTOCOL_AUDIT.md) for the RTL comparison and remaining
hardware verification. Keep new models under separate versioned release names.
