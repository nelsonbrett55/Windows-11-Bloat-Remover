# Remove-Bloat.ps1
**Automated removal of OEM bloatware and unwanted applications from Windows PCs.**
*This PowerShell script provides a comprehensive solution to remove pre-installed bloatware, trialware, and unwanted applications from Windows systems.*

# ⚙️ Prerequisites
Before running the script, ensure the following:

**Run As Administrator**
```
This script requires Administrator privileges to remove bloatware, services, and system packages.
```

**PowerShell Version**
```
PowerShell 5.1 or higher
```

# 🔧 Required Configuration
The following variables can be adjusted to match your environment:
```
$logFile = "C:\log\remove-bloat_$(Get-Date -Format yyyyMMdd_HHmmss).log"
$quarantine = "C:\Temp\BloatwareBackup"
```
- `logFile` - Location where execution logs are saved.
- `quarantine` - Directory where removed bloatware folders are moved for backup.

# 🧩 Function Overview
| **Function**                   | **Description**                                                                 |
|--------------------------------|-------------------------------------------------------------------------------|
| `IsExcluded`                   | Checks if an app matches the exclusion list (e.g., Dell Command, NVIDIA).    |
| `Log`                          | Writes messages to console and log file with timestamps and colors.           |

# 🖥 Workflow
1. **Check Admin Privileges** – Verifies script runs as Administrator; restarts if not.
2. **Initialize** – Creates log file and quarantine directory.
3. **Remove Bloatware Apps** – Scans and removes:
   - AppX packages (Modern/Store apps)
   - Provisioned packages (Pre-installed Windows apps)
   - Registry uninstallers (Traditional Win32 programs)
4. **Quarantine Folders** – Moves residual bloatware folders to backup location.
5. **Remove Bloat Services** – Stops and deletes unwanted Windows services.
6. **Complete** – Displays elapsed time and prompts for restart.

# 💡 Notes
- **Exclusion List** – Critical OEM utilities (Dell SupportAssist, Lenovo Vantage, NVIDIA Control Panel) are automatically excluded to preserve system functionality.
- **Bloatware Targets** – Removes OEM branding (Acer, HP, Dell, Lenovo, ASUS, MSI), antivirus trials (McAfee, Norton), gaming/media junk (WildTangent, CyberLink), and consumer apps (Dropbox, Spotify, Facebook).
- **Logging** – All actions are logged to `C:\log\` with timestamps for auditing.
- **Quarantine** – Removed folders are moved to `C:\Temp\BloatwareBackup` rather than deleted, allowing recovery if needed.
- **Silent Uninstall** – Uses msiexec and EXE uninstallers with quiet flags for unattended removal.
- **Service Cleanup** – Stops and removes bloatware-related Windows services.

# 🛡 Disclaimer
Use at your own risk. Always test in a **development environment** before running in production. Make sure all scripts are approved by your IT security policies. Some removals may affect OEM warranty or support functionality.
