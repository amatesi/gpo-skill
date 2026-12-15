#Requires -RunAsAdministrator

param(
    [switch]$IncludeVirtualMachines,
    [switch]$AuditOnly
)

<#
WARNING

This script disables IPv6 Router Discovery (Router Advertisement processing).

By default only physical adapters are processed.

Virtual machine adapters are excluded unless
-IncludeVirtualMachines is specified.

A timestamped log file is created for every run.

AUDIT MODE

Use -AuditOnly to perform all checks and logging
without making any changes.

EXIT CODES

0 = Success
1 = Fatal startup failure
2 = Completed with adapter errors
#>

# ==========================================================
# Configuration
# ==========================================================
$LogRoot = "C:\ProgramData\IPv6Hardening"
$LogRetentionDays = 180

# ==========================================================
# Ensure Log Folder
# ==========================================================
if (-not (Test-Path $LogRoot)) {
    New-Item -Path $LogRoot -ItemType Directory -Force | Out-Null
}

# ==========================================================
# Log Retention
# ==========================================================
try {

    Get-ChildItem `
        -Path $LogRoot `
        -Filter "*.log" `
        -ErrorAction SilentlyContinue |

    Where-Object {
        $_.LastWriteTime -lt (Get-Date).AddDays(-$LogRetentionDays)
    } |

    Remove-Item -Force -ErrorAction SilentlyContinue

}
catch {
}

# ==========================================================
# Log File
# ==========================================================
$LogTimestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"

$LogFile = Join-Path `
    $LogRoot `
    "IPv6-RouterDiscovery-Hardening-$LogTimestamp.log"

# ==========================================================
# Logging
# ==========================================================
function Write-Log {

    param(
        [string]$Message
    )

    try {

        $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

        Add-Content `
            -Path $LogFile `
            -Value "$Timestamp | $Message"

    }
    catch {

        Write-Warning $Message

    }
}

# ==========================================================
# IPv6 Backup
# ==========================================================
function Backup-IPv6State {

    Write-Log "===== IPV6 CONFIGURATION BACKUP START ====="

    try {

        Write-Log "--- IPv6 Interfaces ---"

        (
            Get-NetIPInterface -AddressFamily IPv6 |
            Format-List *
        ) | Out-String | ForEach-Object {
            Write-Log $_
        }

        Write-Log "--- IPv6 Addresses ---"

        (
            Get-NetIPAddress -AddressFamily IPv6 |
            Format-List *
        ) | Out-String | ForEach-Object {
            Write-Log $_
        }

        Write-Log "--- IPv6 Routes ---"

        Get-NetRoute -AddressFamily IPv6 |
            Sort-Object DestinationPrefix |
            Format-Table -AutoSize |
            Out-String |
            ForEach-Object {
                Write-Log $_
            }

    }
    catch {

        Write-Log "WARNING: Failed to capture complete IPv6 backup. $_"

    }

    Write-Log "===== IPV6 CONFIGURATION BACKUP END ====="
}

# ==========================================================
# Counters
# ==========================================================
[int]$WarningCount = 0
[int]$AdaptersReviewed = 0
[int]$AdaptersSkipped = 0
[int]$AdaptersAlreadyDisabled = 0
[int]$AdaptersChanged = 0
[int]$AdaptersWouldChange = 0
[int]$AdaptersFailed = 0

# ==========================================================
# Script Start
# ==========================================================
Write-Log "============================================================"
Write-Log "IPv6 Router Discovery Hardening Script START"
Write-Log "IncludeVirtualMachines = $IncludeVirtualMachines"
Write-Log "AuditOnly              = $AuditOnly"
Write-Log "Log File               = $LogFile"
Write-Log "============================================================"

if ($AuditOnly) {
    Write-Log "AUDIT MODE ENABLED - NO CONFIGURATION CHANGES WILL BE MADE"
}
# ==========================================================
# Pre-Flight Checks
# ==========================================================
Write-Log "===== PRE-FLIGHT CHECKS START ====="

# ----------------------------------------------------------
# IPv6 Default Routes
# ----------------------------------------------------------
try {

    $IPv6DefaultRoutes = Get-NetRoute `
        -AddressFamily IPv6 `
        -DestinationPrefix "::/0" `
        -ErrorAction SilentlyContinue

    if ($IPv6DefaultRoutes) {

        $WarningCount++

        Write-Log "WARNING: IPv6 default route(s) detected."

        (
            $IPv6DefaultRoutes |
            Format-List *
        ) | Out-String | ForEach-Object {
            Write-Log $_
        }
    }

}
catch {

    Write-Log "ERROR: Failed checking IPv6 default routes. $_"

}

# ----------------------------------------------------------
# Non-Link-Local IPv6 Addresses
# ----------------------------------------------------------
try {

    $IPv6Addresses = Get-NetIPAddress `
        -AddressFamily IPv6 `
        -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IPAddress -notlike "fe80:*" -and
            $_.IPAddress -ne "::1"
        }

    if ($IPv6Addresses) {

        $WarningCount++

        Write-Log "WARNING: Non-link-local IPv6 address(es) detected."

        (
            $IPv6Addresses |
            Format-List *
        ) | Out-String | ForEach-Object {
            Write-Log $_
        }
    }

}
catch {

    Write-Log "ERROR: Failed checking IPv6 addresses. $_"

}

# ----------------------------------------------------------
# DHCPv6
# ----------------------------------------------------------
try {

    $DhcpV6Interfaces = Get-NetIPInterface `
        -AddressFamily IPv6 `
        -ErrorAction SilentlyContinue |
        Where-Object {

            $_.Dhcp -eq "Enabled" -and
            $_.ConnectionState -eq "Connected" -and
            $_.InterfaceAlias -notmatch "isatap|teredo|6to4"

        }

    if ($DhcpV6Interfaces) {

        #$WarningCount++

        Write-Log "INFO: DHCPv6-capable connected interfaces detected."

        foreach ($Interface in $DhcpV6Interfaces) {

            Write-Log (
                "DHCPV6: " +
                "Interface=$($Interface.InterfaceAlias); " +
                "IfIndex=$($Interface.InterfaceIndex); " +
                "DhcpState=$($Interface.Dhcp)"
            )
        }
    }

}
catch {

    Write-Log "ERROR: Failed checking DHCPv6 interfaces. $_"

}

Write-Log "PRE-FLIGHT WARNING COUNT = $WarningCount"
Write-Log "===== PRE-FLIGHT CHECKS END ====="

# ==========================================================
# Backup Current IPv6 State
# ==========================================================
Backup-IPv6State
# ==========================================================
# Discover Adapters
# ==========================================================
try {

    $Adapters = Get-NetAdapter -ErrorAction Stop

}
catch {

    Write-Log "FATAL: Unable to enumerate adapters. $_"
    exit 1

}

# ==========================================================
# Process Adapters
# ==========================================================
foreach ($Adapter in $Adapters) {

    $AdaptersReviewed++

    try {

        if ($Adapter.Status -ne "Up") {

            $AdaptersSkipped++

            Write-Log "SKIP: '$($Adapter.Name)' Status=$($Adapter.Status)"

            continue
        }

        if ($Adapter.InterfaceDescription -match `
            "Loopback|TAP|VPN|Tunnel|Bluetooth|ISATAP|Teredo|6to4") {

            $AdaptersSkipped++

            Write-Log "SKIP: '$($Adapter.Name)' excluded interface type"

            continue
        }

        $IsHyperVHostSwitch =
            $Adapter.Name -match "^vEthernet"

        if ($IsHyperVHostSwitch) {

            $AdaptersSkipped++

            Write-Log "SKIP: '$($Adapter.Name)' Hyper-V virtual switch adapter"

            continue
        }

        $IsGuestVirtualNic =
            $Adapter.InterfaceDescription -match `
            "Hyper-V Network Adapter|VMware|VirtualBox"

        if ($IsGuestVirtualNic -and -not $IncludeVirtualMachines) {

            $AdaptersSkipped++

            Write-Log "SKIP: '$($Adapter.Name)' guest virtual NIC"

            continue
        }

        Write-Log "Checking Adapter: Name='$($Adapter.Name)' IfIndex=$($Adapter.IfIndex)"

$IPv6Interface = Get-NetIPInterface `
    -InterfaceIndex $Adapter.IfIndex `
    -AddressFamily IPv6 `
    -ErrorAction SilentlyContinue |
    Select-Object -First 1

if (-not $IPv6Interface) {

    $AdaptersSkipped++

    Write-Log (
        "SKIP: '$($Adapter.Name)' " +
        "No IPv6 interface object present"
    )

    continue
}

        $CurrentRouterDiscovery = $IPv6Interface.RouterDiscovery

        Write-Log (
            "ROLLBACK-REFERENCE: " +
            "Name=$($Adapter.Name); " +
            "IfIndex=$($Adapter.IfIndex); " +
            "RouterDiscovery=$CurrentRouterDiscovery"
        )

        Write-Log (
            "BACKUP: " +
            "Name=$($Adapter.Name); " +
            "IfIndex=$($Adapter.IfIndex); " +
            "Description=$($Adapter.InterfaceDescription); " +
            "RouterDiscovery=$CurrentRouterDiscovery; " +
            "Dhcp=$($IPv6Interface.Dhcp)"
        )
$SkipAdapter = $false

if ($CurrentRouterDiscovery -eq "Disabled") {

    $AdaptersAlreadyDisabled++

    Write-Log "OK: Router Discovery already disabled."

    $SkipAdapter = $true
}
elseif ($CurrentRouterDiscovery -eq "ControlledByDHCP") {

    $WarningCount++

    Write-Log (
        "WARNING: RouterDiscovery=ControlledByDHCP; " +
        "Name=$($Adapter.Name); " +
        "IfIndex=$($Adapter.IfIndex)"
    )
}
elseif ($CurrentRouterDiscovery -ne "Enabled") {

    $WarningCount++

    Write-Log (
        "WARNING: Unexpected RouterDiscovery state: " +
        "$CurrentRouterDiscovery"
    )
}

if ($SkipAdapter) {
    continue
}

if ($AuditOnly) {

    $AdaptersWouldChange++

    Write-Log (
        "AUDIT: " +
        "Name=$($Adapter.Name); " +
        "IfIndex=$($Adapter.IfIndex); " +
        "CurrentState=$CurrentRouterDiscovery; " +
        "ProposedState=Disabled"
    )

    continue
}

Write-Log "Applying hardening..."

Set-NetIPInterface `
    -InterfaceIndex $Adapter.IfIndex `
    -AddressFamily IPv6 `
    -RouterDiscovery Disabled `
    -ErrorAction Stop

Start-Sleep -Seconds 2

$PostRouterDiscovery = (
    Get-NetIPInterface `
        -InterfaceIndex $Adapter.IfIndex `
        -AddressFamily IPv6 `
        -ErrorAction Stop |
        Select-Object -First 1
).RouterDiscovery

if ($PostRouterDiscovery -eq "Disabled") {

    $AdaptersChanged++

    Write-Log "SUCCESS: Router Discovery disabled."

}
else {

    $AdaptersFailed++

    Write-Log "FAILURE: Validation unsuccessful."
    Write-Log "Current State = $PostRouterDiscovery"

}
    }
    catch {

        $AdaptersFailed++

        Write-Log "ERROR processing adapter '$($Adapter.Name)': $_"

    }
}

# ==========================================================
# Summary
# ==========================================================
Write-Log "============================================================"
Write-Log "SUMMARY"
Write-Log "============================================================"

Write-Log "Execution Mode      : $(if ($AuditOnly) { 'AUDIT' } else { 'ENFORCEMENT' })"
Write-Log "Pre-Flight Warnings : $WarningCount"
Write-Log "Adapters Reviewed   : $AdaptersReviewed"
Write-Log "Adapters Skipped    : $AdaptersSkipped"
Write-Log "Already Disabled    : $AdaptersAlreadyDisabled"

if ($AuditOnly) {

    Write-Log "Would Be Modified   : $AdaptersWouldChange"

}
else {

    Write-Log "Modified            : $AdaptersChanged"

}

Write-Log "Failures            : $AdaptersFailed"
Write-Log "Log File            : $LogFile"

Write-Log "============================================================"
Write-Log "IPv6 Router Discovery Hardening Script END"
Write-Log "============================================================"

# ==========================================================
# Exit Code
# ==========================================================
if ($AdaptersFailed -gt 0) {

    Write-Log "COMPLETED WITH ERRORS"
    exit 2

}
else {

    Write-Log "COMPLETED SUCCESSFULLY"
    exit 0

}
