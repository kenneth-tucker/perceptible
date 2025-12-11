# Deploy script for Raspberry Pi (Windows PowerShell wrapper)
# This is a wrapper that calls deploy.sh in WSL
# Usage: .\scripts\deploy.ps1 -PiHost <hostname-or-ip> -PiUser <username> [-Password <password>]

param(
    [Parameter(Mandatory=$true)]
    [string]$PiHost,
    
    [Parameter(Mandatory=$true)]
    [string]$PiUser,
    
    [string]$Password,
    
    [string]$PiDeployDir,
    [string]$BuildType = "Release"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Perceptible Deployment (Windows) ===" -ForegroundColor Blue
Write-Host ""

# Check for WSL
$wslAvailable = (Get-Command wsl -ErrorAction SilentlyContinue) -ne $null
if (-not $wslAvailable) {
    Write-Host "Error: WSL is required for deployment on Windows" -ForegroundColor Red
    Write-Host "Install WSL from: https://aka.ms/wslinstall" -ForegroundColor Yellow
    exit 1
}

# Convert Windows path to WSL path (e.g., C:\Users\... -> /mnt/c/Users/...)
$currentDir = (Get-Location).Path
$wslPath = $currentDir -replace '\\', '/'
# Convert drive letter (C: -> /mnt/c)
if ($wslPath -match '^([A-Z]):') {
    $driveLetter = $matches[1].ToLower()
    $wslPath = $wslPath -replace '^[A-Z]:', "/mnt/$driveLetter"
}

# Check if bash script exists
if (-not (Test-Path "scripts/deploy.sh")) {
    Write-Host "Error: scripts/deploy.sh not found" -ForegroundColor Red
    exit 1
}

# Resolve hostname to IP address (WSL has DNS issues, so resolve in Windows)
Write-Host "Resolving hostname..." -ForegroundColor Blue
try {
    $resolvedIP = $PiHost
    # Try to resolve if it's not already an IP address
    if ($PiHost -notmatch '^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$') {
        $dnsResult = [System.Net.Dns]::GetHostAddresses($PiHost) | Where-Object { $_.AddressFamily -eq 'InterNetwork' } | Select-Object -First 1
        if ($dnsResult) {
            $resolvedIP = $dnsResult.IPAddressToString
            Write-Host "Resolved $PiHost -> $resolvedIP" -ForegroundColor Green
        } else {
            Write-Host "Warning: Could not resolve hostname, will try using it directly" -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "Warning: DNS resolution failed, will try using hostname directly" -ForegroundColor Yellow
    $resolvedIP = $PiHost
}
Write-Host ""

# Handle password-based authentication - check for sshpass
if ($Password) {
    $sshpassCheck = wsl bash -c "command -v sshpass" 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Installing sshpass in WSL (one-time setup)..." -ForegroundColor Yellow
        Write-Host "You may be prompted for your WSL sudo password" -ForegroundColor Yellow
        wsl bash -c "sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y sshpass -qq"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Error: Could not install sshpass" -ForegroundColor Red
            Write-Host "Please install manually: wsl sudo apt-get install sshpass" -ForegroundColor Yellow
            exit 1
        }
        Write-Host "sshpass installed successfully" -ForegroundColor Green
        Write-Host ""
    }
}

# Run the bash deploy script in WSL
Write-Host "Running deployment script in WSL..." -ForegroundColor Blue
Write-Host ""

# Build the environment variable exports for bash
$envVars = "export PI_USER='$PiUser' PI_HOST='$resolvedIP' BUILD_TYPE='$BuildType'"
if ($PiDeployDir) {
    $envVars += " PI_DEPLOY_DIR='$PiDeployDir'"
}
if ($Password) {
    $envVars += " USE_PASSWORD='true' SSHPASS='$Password'"
}

wsl bash -c "cd '$wslPath' && $envVars && chmod +x scripts/deploy.sh && scripts/deploy.sh '$resolvedIP'"

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Deployment failed. See errors above." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Deployment completed successfully!" -ForegroundColor Green
