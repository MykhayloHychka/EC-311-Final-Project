# FPGA Python Environment - Portable Windows Edition

Everything needed for the Python simulation is included: Python 3.12.10,
simglucose, NumPy/SciPy/pandas/matplotlib, pyserial, all project code, the frozen
320k model, golden vectors, partner RTL, and completed software validation logs.
No separate Python installation or package download is needed.

## First run

1. Copy this ZIP to the other **64-bit Windows computer**.
2. Right-click the ZIP and choose **Extract All**. Extract to a writable local
   folder, such as Documents. Keep the whole folder together, including `.runtime`.
3. Open the extracted folder and double-click **START_HERE.cmd**.
4. Choose **1** to check the environment, then **2** for the short software demo.
   Choose **3** for a complete 48-hour simulated-patient run.

Run from the extracted folder, not from inside the ZIP. You can rename or move
the extracted folder. Python and all dependencies use paths relative to it.
There is no dependency on Joey's old computer paths. Existing absolute paths in
historical provenance files and result logs describe where those files originated.

The numbered launcher leaves output visible and returns to the menu. Results go
into new timestamped folders under `results`: `glucose_insulin.png`, `trace.csv`,
`transactions.csv`, `summary.json`, and raw protocol logs. The completed example
results supplied with the package remain intact.

## Commands from PowerShell

Open PowerShell in the extracted folder:

```powershell
.\run.ps1 doctor
.\run.ps1 checks
.\run.ps1 bringup --mock
.\run.ps1 simulate --mock --scenario-seed 200000
.\run.ps1 validate --mock --output results\new_software_validation
.\run.ps1 compare results\new_software_validation
```

If a local PowerShell policy blocks scripts, the double-click launcher already
uses a process-scoped execution policy. You can also invoke Python directly:

```powershell
.\.runtime\python.exe -X utf8 tools\simulate_fpga.py --mock --max-decisions 12
```

## Using the physical FPGA

For the Nexys A7-100T, connect a Micro-USB **data cable** to its PROG/UART
connector and power it on. The board must be programmed with the matching
controller bitstream before the Python INFO/golden tests can work.

```powershell
.\run.ps1 ports
.\run.ps1 info --port COM5
.\run.ps1 golden --port COM5
.\run.ps1 bringup --port COM5
.\run.ps1 simulate --port COM5 --scenario-seed 200000
```

Replace COM5 with the board's actual Windows port. The menu provides these same
commands. The link is 115200 8N1 with no flow control; the host configures it.

**External board prerequisites:** a programmed FPGA, USB cable, and Windows
USB-UART drivers. If Windows does not expose a COM port, install the vendor's
driver as needed. Vivado is needed on a computer that builds/programs the FPGA;
it is not needed merely to run Python against an already-programmed board.

**No compiled `.bit` file or Vivado installation is included.** The partner RTL,
constraints, ROMs, testbenches and Vivado project-creation script are included in
`reference/partner/glucose_fpga_rtl_320k`. Copy that folder to a separate build
location before using its project script, preserving the original reference copy.
The package has no physical-board verification claim.

## Frozen identity and software evidence

- Release: FPGA_FROZEN_320K_V1, 14-64-64-1 actor.
- Model SHA256: `f7b09961e1f76b8ccbd95e371cd5428f8260bbb541935a328562d686fb62ec03`.
- All frozen model weights and checkpoint bytes are preserved.
- Previous software evidence: 22 acceptance tests, 293 exact golden vectors,
  partner Python mirrors, and ten complete 48-hour simulated scenarios.
- The portable archive is additionally tested after extraction into a new path.
  `PORTABLE_VERIFICATION.json` records the observed relocation checks.

Double-click `VERIFY_PACKAGE.cmd` to check every delivered file against
`portable_manifest_sha256.json`. New simulation results do not invalidate that
check. File integrity checks establish consistent bytes, not hardware behavior.

See `DEVELOPER_README.md` for detailed commands and feature definitions,
`PROTOCOL_AUDIT.md` for the RTL comparison, and `VERIFICATION.md` for original
software validation. Their source-only ZIP/setup instructions are historical;
this portable edition already includes the complete runtime. `setup.ps1` simply
checks it when the runtime is present; do not run `-Fresh` for normal use.

This is a simulated-patient school project. It does not control a physical pump.
