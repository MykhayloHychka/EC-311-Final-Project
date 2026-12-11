param(
    [string]$SourcePython = 'C:\Users\joey4334\Documents\Codex\2026-12-01\new-chat-6\glucose-fpga-gaussian\.runtime\python.exe',
    [switch]$Fresh
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    if ((Test-Path -LiteralPath '.runtime\python.exe') -or (Test-Path -LiteralPath '.venv\Scripts\python.exe')) {
        & (Join-Path $PSScriptRoot 'run.ps1') doctor
        exit $LASTEXITCODE
    }
    if ($Fresh) {
        # Requires the official standard Python 3.12 installation and Internet access.
        & py -3.12 -m venv .venv
        if ($LASTEXITCODE -ne 0) { throw 'Install standard Python 3.12 (64 bit), or pass -SourcePython with the working embedded interpreter.' }
        $runtime = Join-Path $PSScriptRoot '.venv\Scripts\python.exe'
        & $runtime -m pip install 'setuptools==80.9.0' 'wheel==0.45.1'
        if ($LASTEXITCODE -ne 0) { throw 'Build dependency installation failed.' }
        & $runtime -m pip install --no-build-isolation -r requirements_host.txt
        if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    } else {
        if (-not (Test-Path -LiteralPath $SourcePython)) { throw 'Working source runtime not found. Pass -SourcePython <python.exe>, or use -Fresh with standard Python 3.12.' }
        & $SourcePython -X utf8 scripts/bootstrap_runtime.py
        if ($LASTEXITCODE -ne 0) { throw 'Local runtime copy failed.' }
        $runtime = Join-Path $PSScriptRoot '.runtime\python.exe'
        $wheel = Join-Path $PSScriptRoot 'vendor\pyserial-3.5-py2.py3-none-any.whl'
        if ((Get-FileHash -LiteralPath $wheel -Algorithm SHA256).Hash.ToLowerInvariant() -ne 'c4451db6ba391ca6ca299fb3ec7bae67a5c55dde170964c7a14ceefec02f2cf0') { throw 'pyserial wheel checksum mismatch' }
        & $runtime -m pip install --no-index $wheel
        if ($LASTEXITCODE -ne 0) { throw 'Local pyserial installation failed.' }
    }
    & $runtime -X utf8 tools/doctor.py
    if ($LASTEXITCODE -ne 0) { throw 'Environment check failed.' }
} finally { Pop-Location }
