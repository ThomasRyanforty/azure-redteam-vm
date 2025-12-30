# =========================
# Azure / Entra Red Team VM Setup
# Windows 11 – Run as Administrator
# =========================

# -------------------------
# Ensure Winget Exists
# -------------------------
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    $wingetBundle = "$env:TEMP\AppInstaller.msixbundle"
    Invoke-WebRequest https://aka.ms/getwinget -OutFile $wingetBundle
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
try {
    Set-MpPreference -ExclusionPath "C:\Tools\*", "C:\Users\*\source\*"
} catch { }

# -------------------------
# .NET Framework 4.7.2+
# -------------------------
$netRelease = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" -ErrorAction SilentlyContinue).Release
if (-not $netRelease -or $netRelease -lt 461808) {
    winget install -e --id Microsoft.DotNet.Framework.DeveloperPack_4 --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Git (if missing)
# -------------------------
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Python (if missing)
# -------------------------
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    winget install -e --id Python.Python.3.13 --accept-package-agreements --accept-source-agreements
}

# -------------------------
# Azure CLI (if missing)
# -------------------------
if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    winget install -e --id Microsoft.AzureCLI --accept-package-agreements --accept-source-agreements
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" +
                [System.Environment]::GetEnvironmentVariable("Path","User")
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
    $name = [IO.Path]::GetFileNameWithoutExtension($repo)
    $path = Join-Path "C:\Tools\Azure" $name

    if (Test-Path "$path\.git") {
        Push-Location $path
        git pull --ff-only
        Pop-Location
    } else {
        git clone $repo
    }
}

# -------------------------
# TokenTactics EST Fork (idempotent)
# -------------------------
New-Item -ItemType Directory -Path "C:\Tools\Azure\TokenTacticsEST" -Force | Out-Null
if (-not (Test-Path "C:\Tools\Azure\TokenTacticsEST\TokenTactics\.git")) {
    Set-Location "C:\Tools\Azure\TokenTacticsEST"
    git clone https://github.com/rotarydrone/TokenTactics
}
Set-Location C:\Tools\Azure

# -------------------------
# GraphSpy (idempotent)
# -------------------------
if (-not (Test-Path "C:\Tools\Azure\GraphSpy\.git")) {
    git clone https://github.com/RedByte1337/GraphSpy
    Set-Location "C:\Tools\Azure\GraphSpy"
    python -m pip install -r requirements.txt
}
Set-Location C:\Tools\Azure

# -------------------------
# AzureHound v2.8.2 (renamed extraction)
# -------------------------
$azhndZip = "C:\Tools\Azure\azhnd-win-amd64.zip"
$azhndDir = "C:\Tools\Azure\azhnd"

if (-not (Test-Path $azhndDir)) {
    Invoke-WebRequest `
        "https://github.com/SpecterOps/AzureHound/releases/download/v2.8.2/AzureHound_v2.8.2_windows_amd64.zip" `
        -OutFile $azhndZip
    Expand-Archive $azhndZip -DestinationPath $azhndDir
    Remove-Item $azhndZip
}

# -------------------------
# GraphGather.py
# -------------------------
Invoke-WebRequest `
"https://raw.githubusercontent.com/S3cur3Th1sSh1t/AI-Coded-scripts/main/GraphGather.py" `
-OutFile "C:\Tools\Azure\GraphGather.py"

# -------------------------
# PowerShell Modules
# -------------------------
if (-not (Get-Module -ListAvailable PowerShellGet)) {
    Install-Module PowerShellGet -Force -Confirm:$false
}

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

# -------------------------
# PowerShell Profile
# -------------------------
$profileDir  = "$env:USERPROFILE\Documents\PowerShell"
$profileFile = "$profileDir\profile.ps1"
New-Item -ItemType Directory -Path $profileDir -Force | Out-Null

@'
Register-EngineEvent PowerShell.OnIdle -Action {
    Set-PSReadLineKeyHandler -Key Ctrl+u -Function BackwardDeleteLine
} | Out-Null

$TranscriptFile = "$env:USERPROFILE\Desktop\powershell-logs\powershell_log_$($env:USERNAME)_$(Get-Date -Format yyyy-MM-dd).txt"
Start-Transcript -Path $TranscriptFile -Append

Register-EngineEvent PowerShell.Exiting -Action {
    try { Stop-Transcript | Out-Null } catch { }
} | Out-Null

Set-Location -Path "C:\Tools\Azure"
'@ | Out-File -Encoding UTF8 -Force $profileFile

# -------------------------
# Restart PowerShell (Windows Terminal, PS7, Admin)
# -------------------------
Start-Process "wt.exe" -ArgumentList "pwsh" -Verb RunAs
exit
