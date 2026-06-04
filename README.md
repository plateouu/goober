# goober

Safe runtime optimization scripts for an already-built Minecraft server host.

These scripts do not install a kernel, do not edit GRUB, and do not reinstall the server.

## Included

- `donutsmp.sh`
- `supertune.sh`
- `tcptune.sh`
- `setup-hugepages-2m.sh`
- `run_p2.sh`
- `install_autoboot.sh`

## Do not include / do not run

The original installer scripts were intentionally left out because this server is already built:

- `installscx.sh`
- `install_psycachy.sh`

## What to run

Run one of the main safe optimizers:

```bash
sudo bash donutsmp.sh
```

or

```bash
sudo bash supertune.sh
```

Optional extra network tuning:

```bash
sudo bash tcptune.sh
```

Optional hugepages setup:

```bash
sudo bash setup-hugepages-2m.sh
```

Start the SCX scheduler launcher:

```bash
sudo bash run_p2.sh
```

## Auto-run on reboot

Install the boot-time service:

```bash
sudo bash install_autoboot.sh
sudo systemctl start goober-boot.service
```

Check status:

```bash
sudo systemctl status goober-boot.service
```

This service reruns:

- `donutsmp.sh`
- `tcptune.sh`
- `run_p2.sh` only if `scx_p2dq` exists on that server
