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
