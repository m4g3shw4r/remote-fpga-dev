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
