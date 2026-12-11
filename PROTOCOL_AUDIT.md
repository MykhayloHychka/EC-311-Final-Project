# Partner RTL versus frozen release

Inspected archive: `forjoseph.zip`, 358,399 bytes.
SHA256 is recorded in `SOURCE_INPUTS.json`. All member paths were checked for
absolute paths, traversal, Windows drive/ADS syntax and symlinks before extraction.
Source files were read directly; README claims were not used as test evidence.

## Identity and memory

All **six model ROM files match byte for byte**, all **nine fixture memory files
match byte for byte**, and `rtl/model_constants.vh` matches the frozen release.
The frozen release's **101 file hashes** pass, including the original checkpoint.
`reference/partner_manifest_sha256.json` locks all 46 extracted partner files.
No model data or partner RTL was changed.

## UART contract comparison

| Contract | Frozen codec | Partner implementation / result |
| --- | --- | --- |
| Board defaults | Explicit host serial settings | Top: 100 MHz, baud 115200, active-low reset synchronization |
| Format | 8N1, no flow control | RX/TX: LSB-first 8 data bits, one stop bit; RX synchronizer and invalid stop-bit rejection |
| Frame | `A5 5A ver type seq_lo seq_hi len payload crc_lo crc_hi` | Same parser and reply-framer layout |
| Version / types | 1; INFO 01/81, INFER 10/90, ERROR FF | Same constants and branches |
| Payload bound | 64 bytes maximum | Above 64 silently dropped |
| CRC | CCITT-FALSE, poly 1021, init FFFF, no reflection/xor | Same byte update; excludes sync/CRC; `123456789` → 29B1 |
| Inputs | 14 signed16, little endian, 28 bytes | Payload bit slices feed features in index order 0–13 |
| INFER reply | 15 bytes: status, signed16 z, unsigned32 amount, 8 digest bytes | Same fields; digest bytes in displayed hash order |
| INFO reply | 46 bytes: status/rev/dimensions, cap, full digest, clock | Same fields; physical clock 100 MHz versus mock 0 |
| Output encoding | amount = `(664535 * (z + 1024)) >> 11`; F20 U | 44-bit product, matching right shift; z clamped ±1024 |
| Validation boundary | Validate full CRC/length before inference | `frame_commit` after CRC; controller validates request type/length |
| Errors | Length/version/type/busy/conflict/fault = 1/2/3/4/5/6 | Same error mapping |
| Retry | Repeat exact request, same sequence | Completed INFER cache replays same result; conflicting payload gives error 5 |
| INFO cache behavior | Does not replace INFER cache | Preserved |
| Sequence wrap | Unsigned16 | Same 16-bit storage |
| Partial frames | 100 ms interbyte timeout | `CLK_HZ / 10`; host parser now also clears stale partial replies |
| Reset | Discard parser/work/cache | Synchronous controller reset and core reset; ROM contents retained |

The inference core source uses signed16 operands, signed32 biases, a signed48
working sum with checks that each add fits signed40, whole-dot-product arithmetic
shift by ten, signed16 saturation and hidden ReLU. The frozen model reference and
all intermediate fixtures agree with the partner Python core mirror.

The host deliberately uses stop-and-wait. The RTL has a one-entry pending request
slot and can drop traffic arriving while that slot is occupied. The Python link
mirror does not establish simultaneous request, UART electrical or cycle-level
controller correctness. Do not use pipelined/multithreaded requests.

## Checks actually executed

- Partner core **Python mirror**: all 293 vectors, every intermediate activation
  and signed40 sum, reset-mid-inference and incorrect feature-index fault pass.
- Partner reply-builder **Python mirror**: 24 expected responses byte-exact to
  frozen codec/packet examples.
- Partner parser/controller **Python mirror**: 28 provided cases pass, including
  errors, corruption, cache, resynchronization, payload sync and reset scenarios.
- Host: all 293 golden request/response transactions match exactly using mock.
- Host acceptance: fragmented replies, idle timeout, bad CRC, stale sequence,
  duplicate cache, sequence wrap, wrong identity/output, disconnect and short
  writes; retry delivers only one simulated interval; failures deliver none.

The executed partner mirror prints **5,831 cycles** from its start bookkeeping to
result, while its README says **5,832**. This is a documentation/counting
discrepancy, not a measured hardware latency. Resolve against an HDL waveform.

## Still unverified

**No Verilog simulation, synthesis, placement/routing, timing closure, board
programming or physical UART tests were executed.** Icarus/Vivado were not
available on the accessible command PATH; WSL access was denied. Serial-port
enumeration returned an empty list. No board inference is claimed.

The board constraints were inspected as partner-supplied inputs, not independently
certified against a physical board/revision. In Vivado, run both supplied HDL
testbenches, verify all ROM initializations, check timing at 100 MHz, and program
the board. Then execute INFO → 293 golden vectors → 12-decision bring-up → full
scenario → full bank using the commands in README.md. An INFO digest is a compiled
identity claim; the physical golden checks are required to establish inference.
