# setup-openssh.ps1
# Configures OpenSSH Server and firewall on the Windows FPGA host.
# Run this script in PowerShell as Administrator.

Write-Host "=== Remote FPGA Host: OpenSSH Server Setup ===" -ForegroundColor Cyan

Write-Host "`n[1/4] Installing OpenSSH Server..." -ForegroundColor Yellow
$capability = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'
if ($capability.State -eq 'Installed') {
    Write-Host "      Already installed. Skipping." -ForegroundColor Green
} else {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Write-Host "      Installed." -ForegroundColor Green
}

Write-Host "`n[2/4] Enabling and starting sshd service..." -ForegroundColor Yellow
Set-Service -Name sshd -StartupType Automatic
Start-Service sshd
Write-Host "      sshd status: $((Get-Service sshd).Status)" -ForegroundColor Green

Write-Host "`n[3/4] Configuring firewall rule for SSH (port 22)..." -ForegroundColor Yellow
$existingRule = Get-NetFirewallRule -Name "sshd" -ErrorAction SilentlyContinue
if ($existingRule) {
    Write-Host "      Rule already exists. Skipping." -ForegroundColor Green
} else {
    New-NetFirewallRule -Name "sshd" -DisplayName "OpenSSH Server (sshd)" `
        -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
    Write-Host "      Firewall rule added." -ForegroundColor Green
}

Write-Host "`n[4/4] Setup complete." -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Enable Remote Desktop: Settings -> System -> Remote Desktop -> On"
Write-Host "  2. Install Tailscale from https://tailscale.com/download/windows"
Write-Host "  3. Add your Linux public key to:"
Write-Host "       C:\Users\<YOUR_USERNAME>\.ssh\authorized_keys"
Write-Host "  4. Test from Linux: ssh <WINDOWS_USERNAME>@<TAILSCALE_IP>"
