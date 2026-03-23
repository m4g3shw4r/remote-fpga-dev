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
