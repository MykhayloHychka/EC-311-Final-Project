param(
    [Parameter(Position=0)][string]$Command = 'help',
    [Parameter(ValueFromRemainingArguments=$true)][string[]]$CommandArgs
)
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$runtime = Join-Path $project '.runtime\python.exe'
if (-not (Test-Path -LiteralPath $runtime)) { $runtime = Join-Path $project '.venv\Scripts\python.exe' }
if (-not (Test-Path -LiteralPath $runtime)) { throw 'Run .\setup.ps1 first.' }
$scripts = @{
    doctor = 'doctor.py'; checks = 'check_software.py'; ports = 'host_bridge.py';
    info = 'host_bridge.py'; golden = 'host_bridge.py'; bringup = 'simulate_fpga.py';
    simulate = 'simulate_fpga.py'; validate = 'validate_bank.py'; partner = 'verify_partner.py'; compare = 'compare_validation.py'
}
if ($Command -eq 'help') {
    Write-Output 'Commands: doctor, checks, ports, info, golden, bringup, simulate, validate, partner, compare'
    Write-Output '.\run.ps1 bringup --mock'
    Write-Output '.\run.ps1 golden --port COM5'
    Write-Output '.\run.ps1 simulate --port COM5 --scenario-seed 200000'
    exit 0
}
if (-not $scripts.ContainsKey($Command)) { throw "Unknown command: $Command" }
$scriptArgs = @('-X','utf8', (Join-Path $project ('tools\' + $scripts[$Command])))
if ($Command -in @('ports','info','golden')) { $scriptArgs += $Command }
if ($Command -eq 'bringup') { $scriptArgs += @('--max-decisions','12') }
$scriptArgs += $CommandArgs
Push-Location -LiteralPath $project
try { & $runtime @scriptArgs; $result = $LASTEXITCODE }
finally { Pop-Location }
exit $result
