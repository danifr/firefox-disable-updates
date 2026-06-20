#
# disable-updates.ps1
# Disables Firefox automatic updates on Windows
# by installing the enterprise policies.json file.
#
# Usage (run as Administrator):
#   .\disable-updates.ps1          # Install policy (disable updates)
#   .\disable-updates.ps1 -Revert  # Remove policy (re-enable updates)
#

param(
    [switch]$Revert,
    [switch]$Help
)

$PolicyContent = @'
{
  "policies": {
    "ManualAppUpdateOnly": true,
    "AppAutoUpdate": false
  }
}
'@

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-FirefoxPaths {
    $candidates = @()

    # Standard 64-bit install
    $path64 = "C:\Program Files\Mozilla Firefox"
    if (Test-Path $path64) {
        $candidates += "$path64\distribution"
    }

    # 32-bit install on 64-bit Windows
    $path32 = "C:\Program Files (x86)\Mozilla Firefox"
    if (Test-Path $path32) {
        $candidates += "$path32\distribution"
    }

    # Check registry for custom install path
    $regPaths = @(
        "HKLM:\SOFTWARE\Mozilla\Mozilla Firefox",
        "HKLM:\SOFTWARE\WOW6432Node\Mozilla\Mozilla Firefox"
    )
    foreach ($regPath in $regPaths) {
        if (Test-Path $regPath) {
            $version = (Get-Item $regPath).GetValue("CurrentVersion")
            if ($version) {
                $installPath = (Get-ItemProperty "$regPath\$version\Main").PathToExe
                if ($installPath) {
                    $dir = Split-Path (Split-Path $installPath)
                    $candidate = "$dir\distribution"
                    if ($candidate -notin $candidates) {
                        $candidates += $candidate
                    }
                }
            }
        }
    }

    # Fallback
    if ($candidates.Count -eq 0) {
        $candidates += "C:\Program Files\Mozilla Firefox\distribution"
    }

    return $candidates
}

function Install-Policy {
    if (-not (Test-Admin)) {
        Write-Host "Error: This script must be run as Administrator." -ForegroundColor Red
        Write-Host "Right-click PowerShell and select 'Run as Administrator'."
        exit 1
    }

    $paths = Get-FirefoxPaths
    $installed = $false

    foreach ($dir in $paths) {
        $target = Join-Path $dir "policies.json"
        Write-Host "Target: $target"

        if (Test-Path $target) {
            $content = Get-Content $target -Raw
            if ($content -match "ManualAppUpdateOnly") {
                Write-Host "  Background updates already disabled at this location." -ForegroundColor Green
                $installed = $true
                continue
            } else {
                Write-Host "  Existing policy found. Backing up..." -ForegroundColor Yellow
                Copy-Item $target "$target.bak" -Force
            }
        }

        # Create directory if needed
        if (-not (Test-Path $dir)) {
            Write-Host "  Creating directory..."
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }

        # Write policy file
        Write-Host "  Writing policies.json..."
        $PolicyContent | Out-File -FilePath $target -Encoding UTF8 -Force
        $installed = $true
        Write-Host "  Done." -ForegroundColor Green
        break
    }

    if ($installed) {
        Write-Host ""
        Write-Host "---"
        Write-Host "Firefox background updates and notifications are now disabled." -ForegroundColor Green
        Write-Host "You can still update manually via Help > About Firefox."
        Write-Host "Restart Firefox for the change to take effect."
        Write-Host "Verify at: about:policies"
    } else {
        Write-Host "Error: Could not find Firefox installation." -ForegroundColor Red
        exit 1
    }
}

function Remove-Policy {
    if (-not (Test-Admin)) {
        Write-Host "Error: This script must be run as Administrator." -ForegroundColor Red
        exit 1
    }

    $paths = Get-FirefoxPaths
    $found = $false

    foreach ($dir in $paths) {
        $target = Join-Path $dir "policies.json"

        if ((Test-Path $target) -and ((Get-Content $target -Raw) -match "ManualAppUpdateOnly")) {
            Write-Host "Removing: $target"
            Remove-Item $target -Force
            $found = $true

            # Restore backup if exists
            if (Test-Path "$target.bak") {
                Write-Host "Restoring backup..."
                Move-Item "$target.bak" $target -Force
            }
        }
    }

    if ($found) {
        Write-Host ""
        Write-Host "Done. Firefox updates are re-enabled." -ForegroundColor Green
        Write-Host "Restart Firefox for the change to take effect."
    } else {
        Write-Host "No update-disabling policy found. Updates are already enabled."
    }
}

# --- Main ---

if ($Help) {
    Write-Host "Usage: .\disable-updates.ps1 [-Revert] [-Help]"
    Write-Host ""
    Write-Host "  (no args)   Disable Firefox automatic updates"
    Write-Host "  -Revert     Re-enable Firefox automatic updates"
    exit 0
}

if ($Revert) {
    Remove-Policy
} else {
    Install-Policy
}
