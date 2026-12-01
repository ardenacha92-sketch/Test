param(
    [int]$Port = 8123,
    [switch]$AddFirewallRule
)

# Run the local web server from this folder so the phone can load index.html over HTTP.
$root = Split-Path -Parent $PSCommandPath
Set-Location -Path $root

$ruleName = "Employee Manager (TCP $Port)"

# This part runs in an elevated window so Windows allows incoming connections.
if ($AddFirewallRule) {
    if (-not (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP `
            -LocalPort $Port -Action Allow -Profile Private,Public -ErrorAction SilentlyContinue | Out-Null
    }
    exit 0
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

$ruleExists = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue

if (-not $isAdmin -and -not $ruleExists) {
    Write-Host "Allowing this app through the Windows firewall (approve the UAC prompt)..." -ForegroundColor Yellow
    try {
        $arguments = @(
            "-NoProfile",
            "-ExecutionPolicy", "Bypass",
            "-File", ('"' + $PSCommandPath + '"'),
            "-AddFirewallRule",
            "-Port", $Port
        )
        Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -ArgumentList $arguments -ErrorAction Stop
    } catch {
        Write-Host "Firewall rule could not be added automatically. See README.md for the manual step." -ForegroundColor Yellow
    }
}

# Show the addresses reachable from other devices on the same network.
$addresses = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
    $_.IPAddress -notlike "127.*" -and
    $_.IPAddress -notlike "169.254.*" -and
    $_.IPAddress -notlike "0.0.0.0"
} | Sort-Object { if ($_.InterfaceAlias -match "Wi-Fi") { 0 } else { 1 } }

Write-Host ""
Write-Host "  Employee Management System" -ForegroundColor Green
Write-Host "  ----------------------------------------"
if ($addresses) {
    Write-Host "  On your phone (connected to this laptop's hotspot Wi-Fi), open:" -ForegroundColor White
    foreach ($address in $addresses) {
        Write-Host ("  http://" + $address.IPAddress + ":" + $Port + "    [" + $address.InterfaceAlias + "]") -ForegroundColor Cyan
    }
    Write-Host "  Use the Wi-Fi address - that is the one your phone can reach." -ForegroundColor DarkGray
} else {
    Write-Host "  No LAN address found. Connect this laptop to the phone's hotspot Wi-Fi first." -ForegroundColor Yellow
}
Write-Host "  ----------------------------------------"
Write-Host "  Press Ctrl+C to stop the server."
Write-Host ""

# Handle a server that is already using this port.
$existing = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if ($existing) {
    $owner = Get-CimInstance Win32_Process -Filter ("ProcessId = " + $existing.OwningProcess) -ErrorAction SilentlyContinue
    if ($owner -and $owner.CommandLine -match "server.py") {
        Write-Host "The server is already running on port $Port. Open the address above on your phone." -ForegroundColor Green
        exit 0
    }
    if ($owner -and $owner.CommandLine -match "http.server") {
        # An older plain file server has no shared-data API; replace it.
        Write-Host "Stopping the old file server on port $Port..." -ForegroundColor DarkGray
        Stop-Process -Id $owner.ProcessId -Force -ErrorAction SilentlyContinue
    } else {
        Write-Host "Port $Port is in use by another app. Start with a different port, e.g. .\\start-server.ps1 -Port 8124" -ForegroundColor Yellow
        exit 1
    }
}

$pythonExe = $null
$candidate = Get-Command python -ErrorAction SilentlyContinue
if ($candidate) {
    try {
        $version = & $candidate.Source --version 2>&1
        if ($LASTEXITCODE -eq 0 -and "$version" -match "Python") { $pythonExe = $candidate.Source }
    } catch { }
}
if (-not $pythonExe) {
    $candidate = Get-Command py -ErrorAction SilentlyContinue
    if ($candidate) {
        try {
            $version = & $candidate.Source -3 --version 2>&1
            if ($LASTEXITCODE -eq 0 -and "$version" -match "Python") { $pythonExe = $candidate.Source }
        } catch { }
    }
}

if (-not $pythonExe) {
    Write-Host "Python was not found. Install Python from https://www.python.org/downloads/" -ForegroundColor Red
    Read-Host "Press Enter to close"
    exit 1
}

if ($pythonExe -like "*\py.exe") {
    & $pythonExe -3 (Join-Path $root "server.py") $Port
} else {
    & $pythonExe (Join-Path $root "server.py") $Port
}
