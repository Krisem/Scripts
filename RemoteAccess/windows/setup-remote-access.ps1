<#
Setup OpenSSH server on Windows for remote access from Claude Code over Tailscale.

Run as Administrator in PowerShell:
    Set-ExecutionPolicy -Scope Process Bypass
    .\setup-remote-access.ps1 -PublicKey "ssh-ed25519 AAAA... comment"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$PublicKey
)

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "This script must be run as Administrator."
}

Write-Host "Installing OpenSSH Server..." -ForegroundColor Cyan
$cap = Get-WindowsCapability -Online -Name OpenSSH.Server*
if ($cap.State -ne 'Installed') {
    Add-WindowsCapability -Online -Name $cap.Name | Out-Null
}

Write-Host "Starting sshd and enabling autostart..." -ForegroundColor Cyan
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic

Write-Host "Setting Windows PowerShell as default SSH shell..." -ForegroundColor Cyan
New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" -Name DefaultShell `
    -Value "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" `
    -PropertyType String -Force | Out-Null

$keyPath = 'C:\ProgramData\ssh\administrators_authorized_keys'
Write-Host "Writing public key to $keyPath..." -ForegroundColor Cyan
Set-Content -Path $keyPath -Value $PublicKey -Encoding UTF8
icacls $keyPath /inheritance:r /grant "Administrators:F" /grant "SYSTEM:F" | Out-Null

Write-Host "Verifying firewall rule for sshd..." -ForegroundColor Cyan
if (-not (Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' `
        -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
}

Write-Host "Done. Connect from a Tailscale-connected client with: ssh $env:USERNAME@<tailscale-ip>" -ForegroundColor Green
