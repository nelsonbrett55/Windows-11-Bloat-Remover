<#
+------------------------------------------------------------------------------------+
| Script Name : Remove-Bloat.ps1                                                     |
| Description : All-in-one remove bloat from a PC                                    |
| Author      : Brett Nelson                                                         |
| Version     : 1.0                                                                  |
| Run As      : Administrator                                                        |
+------------------------------------------------------------------------------------+
#>

# ================================
# 0. REQUIRE ADMIN PRIVILEGES
# ================================
If (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "⚠️  Restarting PowerShell as Administrator..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Exit
}

# ================================
# 1. INITIALIZATION
# ================================
$startTime = Get-Date
$ErrorActionPreference = "SilentlyContinue"
$logFile = "C:\log\remove-bloat_$(Get-Date -Format yyyyMMdd_HHmmss).log"
$quarantine = "C:\Temp\BloatwareBackup"

function Log {
    param([string]$Message, [string]$Color = "Gray")
    Write-Host $Message -ForegroundColor $Color
    Add-Content -Path $logFile -Value ("[$(Get-Date -Format HH:mm:ss)] $Message")
}

Clear-Host
Log "💻 Starting DKB System Setup..." Cyan
Log "Log File: $logFile" DarkGray

# ================================
# 2. REMOVE OEM / BLOATWARE
# ================================
Log "`n🚮 Removing OEM and bloatware apps..." Cyan

$bloatStrings = @(
    "Acer",
    "HP",
    "Dell",
    "Lenovo",
    "ASUS",
    "MSI",

    # Antivirus trials
    "McAfee",
    "Norton",

    # OEM game / media junk
    "WildTangent",
    "CyberLink",
    "Planet9",

    # Preinstalled consumer apps
    "Dropbox",
    "ExpressVPN",

    # Windows junk
    "Xbox",
    "Bing",

    # OEM extras
    "Predator",
    "Killer",
    "Nahimic",
    "SmartByte",
    "Dolby",
    "AppExplorer",
    "Booking",
    "Amazon",
    "Disney",
    "Spotify",
    "TikTok",
    "Facebook",
    "Instagram"
)

# OEM driver / update utilities we KEEP
$excludeList = @(
    "Dell Command",
    "Dell SupportAssist",
    "Dell Update",
    "HP Support Assistant",
    "HP Support Solutions",
    "Lenovo Vantage",
    "Lenovo Utility",
    "Lenovo System Update",
    "Acer Care Center",
    "MyASUS",
    "ASUS System Control",
    "MSI Center",
    "Intel Driver & Support Assistant",
    "Intel Graphics Command Center",
    "AMD Software",
    "NVIDIA Control Panel"
)

function IsExcluded($name) {
    foreach ($ex in $excludeList) {
        if ($name -like "*$ex*") { return $true }
    }
    return $false
}

foreach ($str in $bloatStrings) {
    Log "🔍 Searching for packages containing '$str'..." Yellow

    # AppX Packages
    Get-AppxPackage -AllUsers | Where-Object {
        $_.Name -like "*$str*" -and !(IsExcluded($_.Name))
    } | ForEach-Object {
        Log " -> Removing AppX: $($_.Name)" Gray
		try {
			Remove-AppxPackage -Package $_.PackageFullName -AllUsers
		} catch {
			Log "❌ Failed to remove AppX package $($_.Name): $_" Red
		}
    }

    # Provisioned Packages
    Get-AppxProvisionedPackage -Online | Where-Object {
        $_.DisplayName -like "*$str*" -and !(IsExcluded($_.DisplayName))
    } | ForEach-Object {
        Log " -> Removing Provisioned: $($_.DisplayName)" Gray

		try {
			Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName
		} catch {
			Log "❌ Failed to remove AppX package $($_.Name): $_" Red
		}
    }

    # Registry uninstallers
    $regPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )

    foreach ($path in $regPaths) {

        $apps = Get-ItemProperty -Path $path -ErrorAction SilentlyContinue |
					Where-Object {
						$_.DisplayName -and
						$_.DisplayName -like "*$str*" -and
						!(IsExcluded($_.DisplayName))
					}

		foreach ($app in $apps) {
			Log " -> Uninstalling $($app.DisplayName)" Gray

			$uninstall = $app.UninstallString

			if ($uninstall) {
				try {

					# Check if the app is registered as a package PowerShell can uninstall
					$pkg = Get-Package -Name $app.DisplayName -ErrorAction SilentlyContinue

					if ($pkg) {
						# Use Uninstall-Package for MSI / registered packages
						Uninstall-Package -InputObject $pkg -Force -Confirm:$false
						Log " ✅ Successfully uninstalled $($app.DisplayName) via Uninstall-Package" Green

					} elseif ($uninstall -match "msiexec") {
						# fallback if not detected by Get-Package
						Start-Process "msiexec.exe" `
							-ArgumentList "/x $($app.PSChildName) /qn /norestart" `
							-Wait
						Log " ✅ Successfully uninstalled $($app.DisplayName) via msiexec" Green

					} else {
						# fallback for EXE uninstallers
						Start-Process "cmd.exe" `
							-ArgumentList "/c `"$uninstall`" /quiet /norestart" `
							-Wait
						Log " ✅ Successfully uninstalled $($app.DisplayName) via EXE uninstall" Green
					}

				} catch {
					Log "❌ Failed to uninstall $($app.DisplayName): $_" Red
				}
			}
		}
    }
}

# ================================
# CLEANUP LEFTOVER DIRECTORIES
# ================================
$programDirs = @(
    "C:\Program Files",
    "C:\Program Files (x86)",
    "C:\ProgramData"
)

if (-not (Test-Path $quarantine)) {
    New-Item -ItemType Directory -Path $quarantine -Force | Out-Null
}
foreach ($dir in $programDirs) {

    foreach ($str in $bloatStrings) {

        Get-ChildItem $dir -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -like "*$str*" -and
            !(IsExcluded($_.Name))
        } | ForEach-Object {

            Log " -> Quarantining folder: $($_.FullName)" Gray
			try {
				Move-Item $_.FullName -Destination $quarantine -Force
			} catch {
				Log "❌ Failed to quarantine $($_.FullName): $_" Red
			}
        }
    }
}

# ================================
# REMOVE BLOAT SERVICES
# ================================
$servicePatterns = @(
    "McAfee",
    "WildTangent",
    "CyberLink",
    "SmartByte",
    "Killer",
    "Nahimic",
    "ExpressVPN"
)

foreach ($svc in Get-Service) {

    foreach ($pattern in $servicePatterns) {

        if ($svc.Name -like "*$pattern*" -or $svc.DisplayName -like "*$pattern*") {

            Log " -> Removing service: $($svc.DisplayName)" Gray

            Stop-Service $svc.Name -Force -ErrorAction SilentlyContinue
            sc.exe delete $svc.Name | Out-Null
        }
    }
}

Log "✅ Bloatware removal complete." Green

$endTime = Get-Date
$elapsed = ($endTime - $startTime).ToString("hh\:mm\:ss")

Log "`n✨ Setup completed in $elapsed." Cyan
Log "Log saved to: $logFile" DarkGray
Log "🔁 Please restart your computer to finalize installations." Yellow
