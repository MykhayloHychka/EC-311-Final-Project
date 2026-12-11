# Verification performed December 4, 2026

All results in this report are software-only. No physical FPGA/USB-UART test, HDL simulation, synthesis or timing result is claimed.

| Check | Observed result |
| --- | --- |
| Local Windows Python 3.12.10 and dependencies | PASS; packages resolve inside this project |
| Frozen release provenance | 101 SHA256 file checks pass |
| Partner ROMs, fixtures and constants | Six model memories and nine fixture memories match exactly; constants match |
| Frozen/bridge acceptance suite | 22 tests pass |
| Golden reference model and mock UART | All 293 inputs match z and amount codes exactly |
| Intermediate reference activations and accumulators | All 293 fixtures match |
| Partner core Python mirror | 293 vectors, zero failures; reset/fault checks pass |
| Partner UART Python mirrors | 24 byte-exact replies; 28 parser/controller cases pass |
| pyserial software loopback | Binary frame preserved; software loopback only |
| Short mock bring-up | 12 decisions, 60 simulated minutes; partial, no failure |
| Full frozen mock scenario bank | 10 complete 48-hour scenarios, 5,760 accepted decisions, no failures |
| Frozen bank aggregate parity | All five compared metrics match within 1e-10 |
| Serial discovery | No serial ports returned by Windows |
| Physical INFO, golden vectors, bring-up and closed loop | NOT RUN |
| Verilog simulation, synthesis and timing | NOT RUN |

## Reproduced ten-scenario metrics

Metrics are equal scenario means on five-minute CGM samples. These are the original selection scenarios for one virtual patient; this is not an untouched test set or a clinical result.

| Metric | Frozen integer release | This environment |
| --- | ---: | ---: |
| Time 70–180 (%) | 88.4895833333 | 88.4895833333 |
| Below 70 (%) | 0.0347222222222 | 0.0347222222222 |
| Below 54 (%) | 0 | 0 |
| Above 180 (%) | 11.4756944444 | 11.4756944444 |
| Mean applied insulin per 48 h (U) | 94.0470666667 | 94.0470666667 |

The ten simulation timers totaled **68.18 seconds**, with each 48-hour simulation taking **6.46–7.54 seconds**. These timers include warm-up and inference/transport/patient work, excluding imports and final plot rendering. They measure the software mock on this computer, not FPGA throughput.

Seed 200000's integer mock trace has 90.1041667% time in range, 92.348125 U applied and 366.1 g hidden diagnostic carbohydrate. The older displayed floating-model trace had 92.15525 U; that is a different arithmetic evaluation. The aggregate comparison above uses the matching frozen integer baseline.

## Failure and timing behavior

Acceptance tests inject a lost reply, invalid tag, inconsistent amount, plausible but incorrect inference, short write, bad CRC, stale sequence, idle timeout and disconnect. A retry repeats identical bytes and executes exactly one patient interval. Failed/unvalidated inference does not advance the patient. Failure summaries and error logs remain available, and existing output folders are protected.

The partner README reports 5,832 inference cycles; its executed Python mirror reports 5,831. This bookkeeping discrepancy is documented in PROTOCOL_AUDIT.md and awaits an HDL waveform. No numerical model mismatch was found.

## Reproduce

```powershell
.\run.ps1 doctor
.\run.ps1 checks
.\run.ps1 bringup --mock
.\run.ps1 validate --mock --output results\validation_repeat
.\run.ps1 compare results\validation_repeat
```

Evidence: `results/software_acceptance_final/`, `results/validation_bank_mock/`, and `results/bringup_final/`. Read README.md for physical-board commands. Clean online installation via `setup.ps1 -Fresh` remains untested; the embedded-runtime copy and offline pyserial installation were exercised successfully.
