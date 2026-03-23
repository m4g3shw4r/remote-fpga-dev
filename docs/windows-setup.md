# Windows Host Setup Guide

This guide configures the Windows machine (the FPGA workstation) to accept SSH connections and Remote Desktop sessions from the Arch Linux client.

---

## Step 1 — Install Tailscale

1. Download the Tailscale installer from https://tailscale.com/download/windows
2. Run the installer and sign in with your Tailscale account
3. In the system tray, ensure Tailscale shows **Connected**
4. Enable **Run at startup** from the tray menu so it's always available

Note your machine's Tailscale IP from the tray icon or from https://login.tailscale.com/admin/machines (it will look like `100.x.x.x`).

---

## Step 2 — Enable OpenSSH Server

Open **PowerShell as Administrator** and run the following:

```powershell
# Install the OpenSSH Server component
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# Start the SSH service
Start-Service sshd

# Set it to start automatically on boot
Set-Service -Name sshd -StartupType Automatic

# Allow SSH through Windows Firewall
New-NetFirewallRule -Name sshd `
  -DisplayName 'OpenSSH Server (sshd)' `
  -Enabled True `
  -Direction Inbound `
  -Protocol TCP `
  -Action Allow `
  -LocalPort 22
```

Alternatively, run the included [`setup-openssh.ps1`](../scripts/windows/setup-openssh.ps1) script directly.

**Verify it's working:**
```powershell
Get-Service sshd
# Status should show: Running
```

---

## Step 3 — Enable Remote Desktop (RDP)

1. Open **Settings → System → Remote Desktop**
2. Toggle **Enable Remote Desktop** to On
3. Confirm the prompt

RDP listens on port 3389 by default. This port does **not** need to be opened in the firewall for this setup — it will only be accessed through an SSH tunnel from the client side.

---

## Step 4 — Set Up SSH Key Authentication

On the **Arch Linux client**, generate and copy your public key:

```bash
ssh-keygen -t ed25519 -C "arch-to-fpga-host"
cat ~/.ssh/id_ed25519.pub
```

On the **Windows host**, paste the public key into the authorized keys file:

```powershell
New-Item -ItemType Directory -Path "C:\Users\<WINDOWS_USERNAME>\.ssh" -Force
notepad "C:\Users\<WINDOWS_USERNAME>\.ssh\authorized_keys"
```

> Replace `<WINDOWS_USERNAME>` with the actual Windows account name.

**Important for Windows admin accounts:** The authorized keys file location is different:
```
C:\ProgramData\ssh\administrators_authorized_keys
```
Set correct permissions:
```powershell
icacls "C:\ProgramData\ssh\administrators_authorized_keys" /inheritance:r /grant "SYSTEM:(F)" /grant "BUILTIN\Administrators:(F)"
```

---

## Step 5 — Verify SSH Connection

From the Arch Linux machine:
```bash
ssh <WINDOWS_USERNAME>@<WINDOWS_HOST_IP>
```

You should land in a Windows shell without a password prompt.
