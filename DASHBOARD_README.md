# Insulin model bench (validation dashboard)

A local web page for showing that the FPGA runs the frozen 320k model correctly,
and for experimenting with meals. It uses the bundled Python, so nothing needs
installing. Only this computer can open the page.

## Start it

1. Program the Nexys A7 and plug in the PROG/UART cable (same as before).
2. Double-click **DASHBOARD.cmd**. Your browser opens the dashboard.
   Keep the black window open; closing it stops the dashboard.
3. In the panel at the bottom left, choose **FPGA board**, pick the port marked
   "(board)", and press **Connect**. The board's model fingerprint and clock
   (12 MHz for the 64-lane build, 100 MHz for the original) appear when it answers.

No board with you? Choose **Simulated board**. It uses the same frames, CRC and
checks with a software stand-in, so you can rehearse the whole demo.

## Pages

**Validation, Live tests.** *Run full validation* does five steps in order and
stops at the first failure:

1. Model identity: the board reports which model and clock it holds.
2. 293 golden vectors: each square turns green when the board's answer is exact.
3. Short bring-up: the first simulated hour of patient 200000.
4. Ten patients, 48 hours each: the board doses every 5 minutes. Every answer is
   checked against the software model before the patient moves on.
5. Match the frozen software results: the ten-patient averages must equal the
   frozen integer results exactly.

Each step also has its own Run button. A full run takes about 2 minutes on the board.

**Validation, Compiled results.** Pick any saved ten-patient run. It shows the
verdict, then each patient's board result next to the frozen software results
(integer and float). Select a row to overlay the board trace on the software
trace. When they match, the dashed software line is hidden under the board's line.

**Meal lab.** Build a meal plan (presets, a validation scenario's meals, or your
own; click the strip above the chart to add a meal), then choose who doses
insulin:

- **Model**: on the FPGA when the board is connected, otherwise the software copy.
- **Simple controller**: a stand-in rule-based controller (see below).
- **No insulin**: shows what the patient does with no insulin at all. With large
  meals, glucose can pass 600 mg/dL. The simulator then stops, and the card says so.

*Run all three and compare* runs them back to back on the same plan and overlays
the traces. Changing the plan clears the comparison.

**Run history.** Every saved run, including runs from the old START_HERE menu.
Select a row to see its chart.

**Board link.** The board's identity and every UART frame (sync bytes highlighted),
with round-trip time and retry count.

## Where results go

Every run is saved under `results\` exactly like the command-line tools:
`validation_<time>_board\` holds identity.json, golden.json, bringup\, bank\
(ten seed folders, validation_summary.json, frozen_parity.json) and session.json.
Meal lab runs go in `meallab_<time>_<controller>\`.

## The simple controller and the training teacher

The model was first trained to imitate a "teacher" controller (`teacher.py` in the
training code), then improved with reinforcement learning. That file is not in
this package. Until it is added, **Simple controller** is a stand-in: basal
insulin plus gentle corrections toward 120 mg/dL based on the glucose predicted
30 minutes ahead, minus insulin already on board. It pauses insulin when glucose is
predicted below 90. Like the model, it is not told about meals.

To add the real teacher, save a file `tools\teacher_controller.py` that defines
`class TeacherController` with `reset(self, env)` and `decide(self, env, observations)`
(returns units for the next 5 minutes). It then appears in the Meal lab automatically.

## Troubleshooting

| What you see | What to do |
|---|---|
| "COMx is open in another program" | Close the serial monitor, PuTTY, or the old menu window, then connect. |
| "The board did not answer" | Reprogram the board (it forgets after power off), check LD0 blinks, check the port. |
| "The link stopped answering" mid-run | Press CPU RESET on the board, then Reconnect and run again. |
| Page says it can't reach the server | The black DASHBOARD window was closed. Double-click DASHBOARD.cmd again. |
| Another program uses port 8311 | The dashboard picks the next free port automatically; the window shows the address. |

Simulated patient only (UVA/Padova adult#001 via simglucose). Not for real insulin dosing.
