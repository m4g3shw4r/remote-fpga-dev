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
