#!/usr/bin/env bash
# bootstrap-remote-fpga-dev.sh
# Run this on your Arch Linux machine to create the full project repo.
# Usage: bash bootstrap-remote-fpga-dev.sh

set -e

PROJECT="$HOME/remote-fpga-dev"

echo "[*] Creating project structure at $PROJECT"
mkdir -p "$PROJECT"/{docs,scripts/windows,scripts/linux,examples}
cd "$PROJECT"

# ── README.md ─────────────────────────────────────────────────────────────────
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

# ── docs/windows-setup.md ─────────────────────────────────────────────────────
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
# Generate a key (if you don't have one already)
ssh-keygen -t ed25519 -C "arch-to-fpga-host"

# Display your public key
cat ~/.ssh/id_ed25519.pub
```

On the **Windows host**, paste the public key into the authorized keys file:

```powershell
# Create the .ssh directory if it doesn't exist
New-Item -ItemType Directory -Path "C:\Users\<WINDOWS_USERNAME>\.ssh" -Force

# Open the authorized_keys file and paste your public key in
notepad "C:\Users\<WINDOWS_USERNAME>\.ssh\authorized_keys"
```

> Replace `<WINDOWS_USERNAME>` with the actual Windows account name.

**Important for Windows admin accounts:** The authorized keys file location is different for administrators:
```
C:\ProgramData\ssh\administrators_authorized_keys
```
And it requires specific permissions:
```powershell
icacls "C:\ProgramData\ssh\administrators_authorized_keys" /inheritance:r /grant "SYSTEM:(F)" /grant "BUILTIN\Administrators:(F)"
```

---

## Step 5 — Verify SSH Connection

From the Arch Linux machine:
```bash
ssh <WINDOWS_USERNAME>@<WINDOWS_HOST_TAILSCALE_IP>
```

You should land in a Windows Command Prompt or PowerShell session without being asked for a password.

---

## Tailscale Admin Verification

Visit https://login.tailscale.com/admin/machines to confirm both devices are listed and showing as **Connected**.
EOF

# ── docs/linux-setup.md ───────────────────────────────────────────────────────
cat > docs/linux-setup.md << 'EOF'
# Arch Linux Client Setup Guide

This guide sets up the Arch Linux machine as the remote client for accessing Vivado/Vitis on the Windows host.

---

## Step 1 — Install Required Packages

```bash
# Update system
sudo pacman -Syu

# Install SSH client, FreeRDP for GUI, and Tailscale
sudo pacman -S openssh freerdp tailscale
```

---

## Step 2 — Set Up Tailscale

```bash
# Start the Tailscale daemon
sudo systemctl enable --now tailscaled

# Authenticate (opens a browser link)
sudo tailscale up
```

Visit the printed URL to authenticate. Once done, your machine gets a stable `100.x.x.x` IP on the Tailscale network.

**Check your Tailscale IP:**
```bash
tailscale ip -4
```

---

## Step 3 — Generate SSH Key Pair

```bash
# Generate an Ed25519 key
ssh-keygen -t ed25519 -C "arch-to-fpga-host"

# View your public key to copy to Windows
cat ~/.ssh/id_ed25519.pub
```

Follow the [Windows setup guide](windows-setup.md) to add this key to the Windows host's `authorized_keys` file.

---

## Step 4 — Test SSH Connection

```bash
ssh <WINDOWS_USERNAME>@<WINDOWS_HOST_TAILSCALE_IP>
```

You should drop into a Windows shell without a password prompt.

---

## Step 5 — Add SSH Config Entry (Recommended)

Edit `~/.ssh/config`:

```
Host fpga-host
    HostName <WINDOWS_HOST_TAILSCALE_IP>
    User <WINDOWS_USERNAME>
    IdentityFile ~/.ssh/id_ed25519
```

After this, you can simply use:
```bash
ssh fpga-host
```

---

## Step 6 — Test RDP GUI Access

```bash
# Create the SSH tunnel in the background
ssh -L 3390:localhost:3389 fpga-host -N &

# Connect via RDP through the tunnel
xfreerdp /v:localhost:3390 /u:<WINDOWS_USERNAME> /size:1920x1080
```

A full Windows desktop will appear. Launch Vivado or Vitis normally from there.

**Useful FreeRDP flags:**
| Flag | Effect |
|------|--------|
| `/f` | Fullscreen |
| `/size:WxH` | Set resolution |
| `/dynamic-resolution` | Resize window dynamically |
| `/clipboard` | Enable clipboard sharing |
| `/drive:linux,/home/<USER>` | Mount a local folder inside the RDP session |

---

## Installed Tools Summary

| Tool | Purpose |
|------|---------|
| `openssh` | SSH client and tunneling |
| `freerdp` | RDP client for GUI access |
| `tailscale` | Encrypted VPN for cross-network connectivity |
| `scp` | File transfer to/from Windows host |
EOF

# ── docs/workflow.md ──────────────────────────────────────────────────────────
cat > docs/workflow.md << 'EOF'
# Daily Workflow

Once setup is complete, this is the typical day-to-day usage of the remote FPGA environment.

---

## Mode 1 — CLI Workflow (Batch Synthesis / TCL Scripts)

Best for: running builds, generating bitstreams, scripted flows — no GUI needed.

```bash
# 1. SSH into the Windows host
ssh fpga-host

# 2. Navigate to Vivado binary directory (adjust version/path as needed)
cd "C:\Xilinx\Vivado\2024.1\bin"

# 3a. Run Vivado in interactive TCL mode
vivado -mode tcl

# 3b. Or run a build script non-interactively
vivado -mode batch -source C:\Users\<WINDOWS_USERNAME>\projects\my_project\build.tcl

# 4. Exit SSH when done
exit
```

---

## Mode 2 — GUI Workflow (Block Design, IP Integrator, Waveforms)

Best for: visual design work that needs the full Vivado/Vitis interface.

```bash
# 1. Start the SSH tunnel in the background
ssh -L 3390:localhost:3389 fpga-host -N &

# 2. Launch the RDP session through the tunnel
xfreerdp /v:localhost:3390 /u:<WINDOWS_USERNAME> /size:1920x1080 /clipboard

# 3. In the Windows desktop that appears, open Vivado or Vitis normally

# 4. When done, kill the background tunnel
pkill -f "ssh -L 3390"
```

---

## File Transfer

```bash
# Push local project to Windows host
scp -r ./my_fpga_project fpga-host:"C:/Users/<WINDOWS_USERNAME>/projects/"

# Pull generated bitstream back
scp fpga-host:"C:/Users/<WINDOWS_USERNAME>/projects/my_project/my_project.runs/impl_1/*.bit" ./output/

# Pull all implementation reports
scp -r fpga-host:"C:/Users/<WINDOWS_USERNAME>/projects/my_project/my_project.runs/impl_1/" ./reports/
```

---

## Tips

- **Keep Tailscale running on startup** on the Windows host (tray → Preferences → Run at startup).
- **The CLI workflow is faster** for iterative builds. Write a TCL script once, trigger it with one SSH command from anywhere.
- **Check synthesis logs locally** by pulling `.log` and `.rpt` files back to Arch — no need to keep the RDP session open just to read reports.
EOF

# ── scripts/windows/setup-openssh.ps1 ────────────────────────────────────────
cat > scripts/windows/setup-openssh.ps1 << 'EOF'
# setup-openssh.ps1
# Configures OpenSSH Server and firewall on the Windows FPGA host.
# Run this script in PowerShell as Administrator.

Write-Host "=== Remote FPGA Host: OpenSSH Server Setup ===" -ForegroundColor Cyan

# 1. Install OpenSSH Server
Write-Host "`n[1/4] Installing OpenSSH Server..." -ForegroundColor Yellow
$capability = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'
if ($capability.State -eq 'Installed') {
    Write-Host "      Already installed. Skipping." -ForegroundColor Green
} else {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Write-Host "      Installed." -ForegroundColor Green
}

# 2. Start and enable sshd
Write-Host "`n[2/4] Enabling and starting sshd..." -ForegroundColor Yellow
Set-Service -Name sshd -StartupType Automatic
Start-Service sshd
Write-Host "      sshd status: $((Get-Service sshd).Status)" -ForegroundColor Green

# 3. Firewall rule
Write-Host "`n[3/4] Configuring firewall rule for port 22..." -ForegroundColor Yellow
$existing = Get-NetFirewallRule -Name "sshd" -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host "      Rule already exists. Skipping." -ForegroundColor Green
} else {
    New-NetFirewallRule -Name "sshd" -DisplayName "OpenSSH Server (sshd)" `
        -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
    Write-Host "      Firewall rule added." -ForegroundColor Green
}

# 4. Summary
Write-Host "`n[4/4] Setup complete." -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Enable Remote Desktop: Settings -> System -> Remote Desktop -> On"
Write-Host "  2. Install Tailscale: https://tailscale.com/download/windows"
Write-Host "  3. Add your Linux SSH public key to authorized_keys"
Write-Host ""
Write-Host "Test connection from Linux:" -ForegroundColor Cyan
Write-Host "  ssh <WINDOWS_USERNAME>@<TAILSCALE_IP>"
EOF

# ── scripts/linux/connect-rdp.sh ─────────────────────────────────────────────
cat > scripts/linux/connect-rdp.sh << 'EOF'
#!/usr/bin/env bash
# connect-rdp.sh
# Opens a secure RDP session to the Windows FPGA host through an SSH tunnel.
# Usage: ./connect-rdp.sh [resolution]

set -e

SSH_HOST="${FPGA_SSH_HOST:-fpga-host}"
RDP_USER="${FPGA_RDP_USER:-<WINDOWS_USERNAME>}"
LOCAL_PORT="${FPGA_LOCAL_PORT:-3390}"
RESOLUTION="${1:-1920x1080}"

if ! command -v xfreerdp &>/dev/null; then
    echo "[ERROR] xfreerdp not found. Install: sudo pacman -S freerdp"
    exit 1
fi

echo "[*] Opening SSH tunnel: localhost:${LOCAL_PORT} -> ${SSH_HOST}:3389"
ssh -L "${LOCAL_PORT}:localhost:3389" "${SSH_HOST}" -N -f
sleep 1

echo "[*] Launching RDP session at ${RESOLUTION}..."
xfreerdp \
    /v:localhost:"${LOCAL_PORT}" \
    /u:"${RDP_USER}" \
    /size:"${RESOLUTION}" \
    /clipboard \
    /dynamic-resolution \
    +auto-reconnect

echo "[*] RDP session closed. Killing SSH tunnel..."
pkill -f "ssh -L ${LOCAL_PORT}:localhost:3389" 2>/dev/null || true
echo "[*] Done."
EOF

# ── scripts/linux/sync-project.sh ────────────────────────────────────────────
cat > scripts/linux/sync-project.sh << 'EOF'
#!/usr/bin/env bash
# sync-project.sh
# Transfers FPGA project files to/from the Windows host over SCP.
# Usage:
#   ./sync-project.sh push <local_project_dir>
#   ./sync-project.sh pull <remote_project_name> [local_dest]
#   ./sync-project.sh pull-bit <remote_project_name> [local_dest]

set -e

SSH_HOST="${FPGA_SSH_HOST:-fpga-host}"
REMOTE_DIR="${FPGA_REMOTE_DIR:-C:/Users/<WINDOWS_USERNAME>/projects}"

usage() {
    echo "Usage:"
    echo "  $0 push <local_project_dir>"
    echo "  $0 pull <remote_project_name> [local_dest]"
    echo "  $0 pull-bit <remote_project_name> [local_dest]"
    exit 1
}

[[ $# -lt 2 ]] && usage
MODE="$1"

if [[ "$MODE" == "push" ]]; then
    LOCAL_DIR="$2"
    [[ ! -d "$LOCAL_DIR" ]] && echo "[ERROR] Not found: $LOCAL_DIR" && exit 1
    echo "[*] Pushing '$(basename $LOCAL_DIR)' to ${SSH_HOST}..."
    scp -r "$LOCAL_DIR" "${SSH_HOST}:${REMOTE_DIR}/"
    echo "[✓] Done."

elif [[ "$MODE" == "pull" ]]; then
    REMOTE_PROJECT="$2"
    LOCAL_DEST="${3:-.}"
    echo "[*] Pulling '${REMOTE_PROJECT}' from ${SSH_HOST}..."
    scp -r "${SSH_HOST}:${REMOTE_DIR}/${REMOTE_PROJECT}" "$LOCAL_DEST/"
    echo "[✓] Done."

elif [[ "$MODE" == "pull-bit" ]]; then
    REMOTE_PROJECT="$2"
    LOCAL_DEST="${3:-.}"
    echo "[*] Pulling bitstream from '${REMOTE_PROJECT}'..."
    scp "${SSH_HOST}:${REMOTE_DIR}/${REMOTE_PROJECT}/${REMOTE_PROJECT}.runs/impl_1/*.bit" "$LOCAL_DEST/"
    echo "[✓] Bitstream saved to ${LOCAL_DEST}/"

else
    echo "[ERROR] Unknown mode: $MODE"
    usage
fi
EOF

# ── examples/sample-build.tcl ─────────────────────────────────────────────────
cat > examples/sample-build.tcl << 'EOF'
# sample-build.tcl
# Example Vivado non-project batch build script.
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
# read_vhdl    [glob ${SRC_DIR}/*.vhd]
# read_verilog -sv [glob ${SRC_DIR}/*.sv]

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

puts "=== Generating Bitstream ==="
write_bitstream -force ${OUTPUT_DIR}/${PROJECT_NAME}.bit

puts "=== Build complete: ${OUTPUT_DIR}/${PROJECT_NAME}.bit ==="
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

# Environment / config files with sensitive data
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
vivado_*.backup.jou
vivado_*.backup.log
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

# ── Make shell scripts executable ─────────────────────────────────────────────
chmod +x scripts/linux/connect-rdp.sh scripts/linux/sync-project.sh

echo ""
echo "[✓] Project created at: $PROJECT"
echo ""
echo "Files:"
find "$PROJECT" -type f | sort
echo ""
echo "Next — push to GitHub:"
echo "  cd $PROJECT"
echo "  git init && git add . && git commit -m 'Initial commit: remote FPGA dev environment'"
echo "  gh repo create remote-fpga-dev --public --description 'Secure remote FPGA development via SSH + Tailscale (Vivado/Vitis on Windows from Arch Linux)' --push --source ."
