# azure-redteam-vm
Installation script for installing tooling used during Entra Cloud Identity penetration test engagements on a Windows virtual machine.

## Windows Azure / Entra Red Team Virtual Machine Script

This PowerShell script provisions a **Windows 11 offensive security workstation** for **Azure, Entra ID, and Microsoft 365 identity security testing**. It is intended for **authorized red team, penetration testing, and security assessment engagements** and installs all required prerequisites, tooling, and PowerShell modules in a controlled, repeatable manner.

### What This Script Does
- Bootstraps **winget** if it is not already installed
- Ensures required runtimes (**.NET Framework 4.7.2+**, Git, Python)
- Configures **Microsoft Defender exclusions** for tooling directories
- Deploys a curated set of **Azure / Entra attack frameworks and enumeration tools**
- Installs required **PowerShell modules** (Az, Microsoft Graph, Entra, Exchange)
- Configures a **persistent PowerShell profile** with automatic transcript logging
- Safe to re-run and designed to minimize host assumptions

### Usage
- Run on **Windows 11**
- Execute **as Administrator**

### Disclaimer
This script is provided for **educational and authorized security testing purposes only**. 
