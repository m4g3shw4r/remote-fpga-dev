#!/usr/bin/env bash
# bootstrap.sh — Run this on your Arch Linux machine.
# Creates the entire remote-fpga-dev repo structure in the current directory.

set -e

echo "[*] Creating directory structure..."
mkdir -p remote-fpga-dev/{docs,scripts/windows,scripts/linux,examples}
cd remote-fpga-dev

# ── README.md ────────────────────────────────────────────────────────────────
cat > README.md << 'EOF'
# Remote FPGA Development Environment

A fully documented setup for remotely accessing a high-performance Windows machine from an Arch Linux workstation, enabling GUI and CLI usage of Xilinx Vivado and Vitis over a secure encrypted tunnel — without needing physical access to the host machine.

## Motivation

FPGA toolchains like Xilinx Vivado and Vitis are resource-intensive and require powerful hardware. Rather than being tied to a specific machine, this setup enables full remote development — including the graphical block design environment — from any Linux machine over the internet.

---

## Architecture Overview

```
┌─────────────────────────┐         Tailscale VPN          ┌─────────────────────────┐
│     Arch Linux Client   │◄──────(encrypted tunnel)──────►│   Windows Host (FPGA)   │
│                         │                                 │                         │
│  - freerdp (GUI)        │       SSH Tunnel (port 22)      │  - OpenSSH Server       │
│  - openssh (CLI/tunnel) │◄──────────────────────────────►│  - Remote Desktop (RDP) │
│  - tailscale            │                                 │  - Vivado / Vitis       │
│  - scp (file transfer)  │                                 │  - tailscale            │
└─────────────────────────┘                                 └─────────────────────────┘
```

**Two usage modes:**
| Mode | Use Case | Tools Used |
|------|----------|------------|
| CLI (SSH) | Batch synthesis, TCL scripts, file transfers | `ssh`, `scp` |
| GUI (RDP over SSH tunnel) | Block design, IP Integrator, waveform viewer | `xfreerdp`, `ssh -L` |

---

## Prerequisites

### Arch Linux Client
- `openssh` (for SSH client and tunneling)
- `freerdp` (for RDP-based GUI access)
- `tailscale` (for secure cross-network connectivity)

### Windows Host
- Windows 10/11 with OpenSSH Server enabled
- Remote Desktop enabled
- Tailscale installed and signed into the same account
- Vivado / Vitis installed and licensed

---

## Setup Guides

- [Windows Host Setup](docs/windows-setup.md)
- [Arch Linux Client Setup](docs/linux-setup.md)
- [Daily Workflow](docs/workflow.md)

---

## Scripts

| Script | Description |
|--------|-------------|
| [`scripts/windows/setup-openssh.ps1`](scripts/windows/setup-openssh.ps1) | Installs and configures OpenSSH Server on Windows |
| [`scripts/linux/connect-rdp.sh`](scripts/linux/connect-rdp.sh) | Opens a tunneled RDP session to the Windows host |
| [`scripts/linux/sync-project.sh`](scripts/linux/sync-project.sh) | Syncs local FPGA project files to/from the Windows host |

---

## Example FPGA Build Flow

See [`examples/sample-build.tcl`](examples/sample-build.tcl) for a complete non-project batch build script usable over CLI SSH — synthesise, implement, and generate a bitstream without opening the GUI.

---

## Security Notes

- RDP is **never exposed directly** to the network. It is only accessible through an SSH tunnel, keeping port 3389 local.
- All traffic between machines passes through **Tailscale's WireGuard-based encrypted tunnel**.
- SSH key-based authentication is used — no passwords over the wire.
- No sensitive information (IPs, usernames, credentials) is stored in this repository. Placeholders like `<WINDOWS_HOST_IP>` and `<WINDOWS_USERNAME>` are used throughout.

---

## Tech Stack

- **VPN:** [Tailscale](https://tailscale.com/) (WireGuard-based)
- **Remote Shell:** OpenSSH
- **Remote Desktop Client:** FreeRDP
- **FPGA Toolchain:** Xilinx Vivado / Vitis (AMD)
- **Host OS:** Windows 11
- **Client OS:** Arch Linux

---

## Author

**Magesh** — B.E. EEE, Meenakshi Sundararajan Engineering College
Interests: Embedded Systems, FPGA Design, Power Electronics, Renewable Energy
EOF

# ── docs/windows-setup.md ────────────────────────────────────────────────────
cat > docs/windows-setup.md << 'EOF'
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
EOF

# ── docs/linux-setup.md ──────────────────────────────────────────────────────
cat > docs/linux-setup.md << 'EOF'
# Arch Linux Client Setup Guide

This guide sets up the Arch Linux machine as the remote client for accessing Vivado/Vitis on the Windows host.

---

## Step 1 — Install Required Packages

```bash
sudo pacman -Syu
sudo pacman -S openssh freerdp tailscale
```

---

## Step 2 — Set Up Tailscale

```bash
sudo systemctl enable --now tailscaled
sudo tailscale up
# Visit the printed URL to authenticate
```

**Check your Tailscale IP:**
```bash
tailscale ip -4
```

---

## Step 3 — Generate SSH Key Pair

```bash
ssh-keygen -t ed25519 -C "arch-to-fpga-host"
cat ~/.ssh/id_ed25519.pub
# Copy this output to the Windows host's authorized_keys file
```

---

## Step 4 — Test SSH Connection

```bash
ssh <WINDOWS_USERNAME>@<WINDOWS_HOST_IP>
```

---

## Step 5 — Add SSH Config Entry

Edit `~/.ssh/config`:

```
Host fpga-host
    HostName <WINDOWS_HOST_IP>
    User <WINDOWS_USERNAME>
    IdentityFile ~/.ssh/id_ed25519
```

After this, connect with just:
```bash
ssh fpga-host
```

---

## Step 6 — Test RDP GUI Access

```bash
# Tunnel local port 3390 to Windows RDP port 3389
ssh -L 3390:localhost:3389 fpga-host -N &

# Connect via RDP through the tunnel
xfreerdp /v:localhost:3390 /u:<WINDOWS_USERNAME> /size:1920x1080
```

**Useful FreeRDP flags:**
| Flag | Effect |
|------|--------|
| `/f` | Fullscreen |
| `/size:WxH` | Set resolution |
| `/dynamic-resolution` | Resize window dynamically |
| `/clipboard` | Enable clipboard sharing |
| `/drive:linux,/home/<USER>` | Mount a local folder inside RDP session |
EOF

# ── docs/workflow.md ─────────────────────────────────────────────────────────
cat > docs/workflow.md << 'EOF'
# Daily Workflow

---

## Mode 1 — CLI Workflow (Batch Synthesis / TCL Scripts)

```bash
# SSH into the Windows host
ssh fpga-host

# Navigate to Vivado binary directory
cd "C:\Xilinx\Vivado\2024.1\bin"

# Run a build script non-interactively
vivado -mode batch -source C:\Users\<WINDOWS_USERNAME>\projects\my_project\build.tcl

exit
```

---

## Mode 2 — GUI Workflow (Block Design, IP Integrator, Waveforms)

```bash
# Start the SSH tunnel in the background
ssh -L 3390:localhost:3389 fpga-host -N &

# Launch the RDP session
xfreerdp /v:localhost:3390 /u:<WINDOWS_USERNAME> /size:1920x1080 /clipboard

# When done, kill the tunnel
pkill -f "ssh -L 3390"
```

---

## File Transfer

```bash
# Push project to Windows host
scp -r ./my_fpga_project fpga-host:"C:/Users/<WINDOWS_USERNAME>/projects/"

# Pull bitstream back
scp fpga-host:"C:/Users/<WINDOWS_USERNAME>/projects/my_project/my_project.runs/impl_1/*.bit" ./output/
```

---

## Tips

- Set Tailscale to **run at startup** on the Windows host so you can always connect remotely.
- Use the CLI workflow for iterative builds — write a TCL script once, trigger it with one SSH command.
- Pull `.log` and `.rpt` files back to Arch for local review without keeping the RDP session open.
EOF

# ── scripts/windows/setup-openssh.ps1 ───────────────────────────────────────
cat > scripts/windows/setup-openssh.ps1 << 'EOF'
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
EOF

# ── scripts/linux/connect-rdp.sh ─────────────────────────────────────────────
cat > scripts/linux/connect-rdp.sh << 'EOF'
#!/usr/bin/env bash
# connect-rdp.sh — Opens a secure RDP session through an SSH tunnel.
# Usage: ./connect-rdp.sh [resolution]

set -e

SSH_HOST="${FPGA_SSH_HOST:-fpga-host}"
RDP_USER="${FPGA_RDP_USER:-<WINDOWS_USERNAME>}"
LOCAL_PORT="${FPGA_LOCAL_PORT:-3390}"
RESOLUTION="${1:-1920x1080}"

command -v xfreerdp &>/dev/null || { echo "[ERROR] Install freerdp: sudo pacman -S freerdp"; exit 1; }

echo "[*] Opening SSH tunnel: localhost:${LOCAL_PORT} -> ${SSH_HOST}:3389"
ssh -L "${LOCAL_PORT}:localhost:3389" "${SSH_HOST}" -N -f
sleep 1

echo "[*] Launching RDP at ${RESOLUTION}..."
xfreerdp /v:localhost:"${LOCAL_PORT}" /u:"${RDP_USER}" \
    /size:"${RESOLUTION}" /clipboard /dynamic-resolution +auto-reconnect

echo "[*] Session closed. Killing tunnel..."
pkill -f "ssh -L ${LOCAL_PORT}:localhost:3389" 2>/dev/null || true
echo "[*] Done."
EOF

# ── scripts/linux/sync-project.sh ────────────────────────────────────────────
cat > scripts/linux/sync-project.sh << 'EOF'
#!/usr/bin/env bash
# sync-project.sh — Transfers FPGA project files to/from the Windows host.
# Usage:
#   ./sync-project.sh push <local_project_dir>
#   ./sync-project.sh pull <remote_project_name> [local_dest]
#   ./sync-project.sh pull-bit <remote_project_name> [local_dest]

set -e

SSH_HOST="${FPGA_SSH_HOST:-fpga-host}"
REMOTE_DIR="${FPGA_REMOTE_DIR:-C:/Users/<WINDOWS_USERNAME>/projects}"

usage() {
    echo "Usage:"
    echo "  $0 push <local_dir>"
    echo "  $0 pull <remote_project_name> [local_dest]"
    echo "  $0 pull-bit <remote_project_name> [local_dest]"
    exit 1
}

[[ $# -lt 2 ]] && usage
MODE="$1"

case "$MODE" in
  push)
    [[ ! -d "$2" ]] && { echo "[ERROR] Not found: $2"; exit 1; }
    echo "[*] Pushing $(basename $2) to ${SSH_HOST}..."
    scp -r "$2" "${SSH_HOST}:${REMOTE_DIR}/"
    echo "[✓] Done."
    ;;
  pull)
    echo "[*] Pulling $2 from ${SSH_HOST}..."
    scp -r "${SSH_HOST}:${REMOTE_DIR}/$2" "${3:-.}/"
    echo "[✓] Done."
    ;;
  pull-bit)
    echo "[*] Pulling bitstream from $2..."
    scp "${SSH_HOST}:${REMOTE_DIR}/$2/$2.runs/impl_1/*.bit" "${3:-.}/"
    echo "[✓] Done."
    ;;
  *) usage ;;
esac
EOF

# ── examples/sample-build.tcl ────────────────────────────────────────────────
cat > examples/sample-build.tcl << 'EOF'
# sample-build.tcl
# Full CLI-driven Vivado build: read sources → synthesise → implement → bitstream.
# Run via: vivado -mode batch -source sample-build.tcl

set PROJECT_NAME  "my_fpga_project"
set PART          "xc7a35tcpg236-1"
set TOP_MODULE    "top"
set SRC_DIR       "./src"
set CONSTRAINTS   "./constraints/pins.xdc"
set OUTPUT_DIR    "./output"

file mkdir $OUTPUT_DIR

puts "=== Reading sources ==="
read_verilog [glob ${SRC_DIR}/*.v]

puts "=== Reading constraints ==="
read_xdc $CONSTRAINTS

puts "=== Synthesis ==="
synth_design -top $TOP_MODULE -part $PART
write_checkpoint -force ${OUTPUT_DIR}/post_synth.dcp
report_timing_summary -file ${OUTPUT_DIR}/post_synth_timing.rpt
report_utilization    -file ${OUTPUT_DIR}/post_synth_util.rpt

puts "=== Placement ==="
opt_design
place_design
phys_opt_design
write_checkpoint -force ${OUTPUT_DIR}/post_place.dcp

puts "=== Routing ==="
route_design
write_checkpoint -force ${OUTPUT_DIR}/post_route.dcp
report_timing_summary -file ${OUTPUT_DIR}/post_route_timing.rpt
report_utilization    -file ${OUTPUT_DIR}/post_route_util.rpt
report_power          -file ${OUTPUT_DIR}/post_route_power.rpt
report_drc            -file ${OUTPUT_DIR}/post_route_drc.rpt

puts "=== Bitstream ==="
write_bitstream -force ${OUTPUT_DIR}/${PROJECT_NAME}.bit
puts "=== Done: ${OUTPUT_DIR}/${PROJECT_NAME}.bit ==="
EOF

# ── .gitignore ────────────────────────────────────────────────────────────────
cat > .gitignore << 'EOF'
# SSH keys and credentials
*.pem
*.key
id_rsa
id_ed25519
id_ed25519.pub
authorized_keys
known_hosts
.env
.env.*

# Vivado/Vitis generated files
*.runs/
*.cache/
*.hw/
*.ip_user_files/
*.sim/
*.jou
*.log
vivado_*.backup.*
*.xpr
*.bit
*.ltx
*.mmi

# OS clutter
.DS_Store
Thumbs.db
desktop.ini

# Editor files
.vscode/
.idea/
*.swp
*~
EOF

# ── LICENSE ───────────────────────────────────────────────────────────────────
cat > LICENSE << 'EOF'
MIT License

Copyright (c) 2026 Magesh

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

# ── Finalize ─────────────────────────────────────────────────────────────────
chmod +x scripts/linux/connect-rdp.sh scripts/linux/sync-project.sh

echo ""
echo "[✓] Repo structure created in: $(pwd)"
echo ""
find . -type f | sort
