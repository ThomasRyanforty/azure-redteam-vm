# =========================
# Azure / Entra Red Team VM Setup
# Windows 11 – Run as Administrator
# =========================

# -------------------------
# Ensure Winget Exists
# -------------------------
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "[*] winget not found – installing App Installer"

    $wingetBundle = "$env:TEMP\AppInstaller.msixbundle"
    Invoke-WebRequest `
        https://aka.ms/getwinget `
        -OutFile $wingetBundle

    Add-AppxPackage -Path $wingetBundle
    Start-Sleep -Seconds 10
}

# -------------------------
# Directories
# -------------------------
New-Item -ItemType Directory -Path "C:\Tools\Azure" -Force | Out-Null
New-Item -ItemType Directory -Path "$env:USERPROFILE\Desktop\powershell-logs" -Force | Out-Null

# -------------------------
# Defender Exclusions
# -------------------------
Set-MpPreference -ExclusionPath `
"C:\Tools\*", `
"C:\Users\*\source\*"

# -------------------------
# .NET Framework 4.7.2+
# -------------------------
$netRelease = (Get-ItemProperty `
"HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" `
-ErrorAction SilentlyContinue).Release

if (-not $netRelease -or $netRelease -lt 461808) {
    winget install -e --id Microsoft.DotNet.Framework.DeveloperPack_4 `
    --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Git (if missing)
# -------------------------
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    winget install -e --id Git.Git `
    --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Python (if missing)
# -------------------------
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    winget install -e --id Python.Python.3.13 `
    --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Pip / Pipx
# -------------------------
python -m pip install --upgrade pip pipx
python -m pipx ensurepath

# -------------------------
# Git Repositories (clone or update)
# -------------------------
Set-Location C:\Tools\Azure

$repos = @(
"https://github.com/NetSPI/MicroBurst",
"https://github.com/Gerenios/AADInternals",
"https://github.com/dafthack/MSOLSpray",
"https://github.com/dafthack/MFASweep",
"https://github.com/Azure/Stormspotter",
"https://github.com/dirkjanm/ROADtools",
"https://github.com/dafthack/MailSniper",
"https://github.com/0xJs/AzurePowerCommands",
"https://github.com/rvrsh3ll/TokenTactics",
"https://github.com/f-bader/TokenTacticsV2",
"https://github.com/dafthack/GraphRunner",
"https://github.com/zh54321/GraphPreConsentExplorer",
"https://github.com/zh54321/EntraTokenAid",
"https://github.com/mlcsec/Graphpython",
"https://github.com/hausec/PowerZure",
"https://github.com/vectra-ai-research/MAAD-AF",
"https://github.com/LuemmelSec/APEX",
"https://github.com/HarriJaakkonen/OsintTool",
"https://github.com/mbrg/power-pwn"
)

foreach ($repo in $repos) {
    $repoName = [IO.Path]::GetFileNameWithoutExtension($repo)
    $destPath = Join-Path "C:\Tools\Azure" $repoName

    if (Test-Path "$destPath\.git") {
        Push-Location $destPath
        git pull --ff-only
        Pop-Location
    }
    else {
        git clone $repo
    }
}

# -------------------------
# TokenTactics EST Fork
# -------------------------
New-Item -ItemType Directory -Path "C:\Tools\Azure\TokenTacticsEST" -Force | Out-Null
Set-Location "C:\Tools\Azure\TokenTacticsEST"
git clone https://github.com/rotarydrone/TokenTactics
Set-Location C:\Tools\Azure

# -------------------------
# GraphSpy
# -------------------------
git clone https://github.com/RedByte1337/GraphSpy
Set-Location "C:\Tools\Azure\GraphSpy"
python -m pip install -r requirements.txt
Set-Location C:\Tools\Azure

# -------------------------
# GraphGather.py
# -------------------------
Invoke-WebRequest `
"https://raw.githubusercontent.com/S3cur3Th1sSh1t/AI-Coded-scripts/main/GraphGather.py" `
-OutFile "C:\Tools\Azure\GraphGather.py"

# -------------------------
# PowerShell Modules
# -------------------------
Install-Module PowerShellGet -Force -Confirm:$false
Install-Module AADInternals -Force -Confirm:$false
Import-Module AADInternals

$modules = @(
"Az",
"Microsoft.Graph",
"Microsoft.Graph.Beta",
"Microsoft.Graph.Intune",
"Microsoft.Entra",
"Microsoft.Entra.Applications",
"ExchangePowerShell",
"ExchangeOnlineManagement"
)

foreach ($mod in $modules) {
    Install-Module $mod -Repository PSGallery -Force -Confirm:$false
}

# --- Ensure PowerShell profile exists and write content (UTF8) ---
$profileDir  = "$env:USERPROFILE\Documents\PowerShell"
$profileFile = "$profileDir\profile.ps1"

New-Item -ItemType Directory -Path $profileDir -Force | Out-Null

@'
# --- Delay to allow CTT profile + PSReadLine to finish loading ---
Register-EngineEvent PowerShell.OnIdle -Action {
    Set-PSReadLineKeyHandler -Key Ctrl+u -Function BackwardDeleteLine
} | Out-Null

# --- Auto start transcript on session start ---
$TranscriptFile = "$env:USERPROFILE\Desktop\powershell-logs\powershell_log_$($env:USERNAME)_$(Get-Date -Format yyyy-MM-dd).txt"
Start-Transcript -Path $TranscriptFile -Append

# --- Auto stop transcript on session exit ---
Register-EngineEvent PowerShell.Exiting -Action {
    try { Stop-Transcript | Out-Null } catch { }
} | Out-Null

# --- Change Startup Path ---
Set-Location -Path "C:\Tools\Azure"
'@ | Out-File -Encoding UTF8 -Force $profileFile

# -------------------------
# Restart PowerShell (Windows Terminal, PowerShell 7, Admin)
# -------------------------
Start-Process "wt.exe" -ArgumentList "pwsh" -Verb RunAs
exit

