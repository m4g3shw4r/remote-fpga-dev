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
