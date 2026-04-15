CV1812H Huashan Pi Linux 6.18 Port
==================================

[简体中文](README.zh-CN.md)

What is this?
-------------

This repository contains the board-specific pieces used to bring Linux 6.18 up
on the CV1812H Huashan Pi while keeping the stock Huashan U-Boot boot chain.

Mainline already has the base DTS support for this board. The work collected
here turns that base support into something that is usable on real hardware:

- a Huashan-specific kernel config fragment
- a validated board DTS
- a FIT template matching the stock Huashan `bootm` flow
- a watchdog reboot fix for `dw_wdt`
- WSL build scripts
- vendor-dependency export helpers used by the 6.18 TPU bring-up

What works?
-----------

Validated on real hardware as of April 15, 2026:

- Linux `6.18.0` boots through the stock Huashan U-Boot flow
- the board reaches `systemd`
- `serial-getty@ttyS0.service` is active
- `systemd-networkd` obtains DHCP on `eth0`
- `ssh.service` is active and reachable from the host
- `reboot -f` returns through U-Boot and boots Linux 6.18 again
- Linux 6.18 can be made the default boot target
- the CVITEK TPU module chain works on 6.18
- `/dev/cvi-tpu0` appears and a runtime self-test passes

The validated operating model is:

- Linux 6.18 is the default boot target
- NPU is enabled by default
- audio remains disabled by default

What does not work yet?
-----------------------

This is not vendor 5.10 BSP feature parity.

Still incomplete:

- board audio is not ready for default enable
- camera and ISP pipeline
- vendor multimedia stack
- additional vendor userspace integration beyond the validated TPU path

Reboot support
--------------

The reboot fix is kernel-side, not a userspace workaround.

It depends on:

- `CONFIG_DW_WATCHDOG=y`
- a Huashan watchdog node in the DTS
- a `dw_wdt` quirk for `sophgo,cv1812h-wdt`

The patch is in:

- [`patches/linux-6.18/0001-watchdog-dw_wdt-add-cv1812h-reset-quirk.patch`](patches/linux-6.18/0001-watchdog-dw_wdt-add-cv1812h-reset-quirk.patch)

NPU support
-----------

The validated default 6.18 module chain is:

```text
ion_legacy_core.ko
cvitek_ion_platform.ko
tee_cv_private.ko
cv181x_sys.ko
cv181x_base.ko
cv181x_rtos_cmdqu.ko
cv181x_tpu.ko
```

`cv181x_fast_image.ko` is intentionally excluded from the default boot path
because it still triggers an Oops on this port.

The following runtime checks were verified on board:

- `/dev/cvi-tpu0` exists
- `cvitek-npu-init.service` is active
- the runtime probe initializes the device and allocates memory

Repository layout
-----------------

- `configs/linux-6.18-huashan.fragment`
  Huashan-specific config changes on top of `riscv defconfig`
- `configs/cv1812h-huashan-pi.dts`
  validated DTS used for this port
- `configs/huashan-mainline-6.18.its`
  FIT template for the stock Huashan U-Boot flow
- `configs/huashan-mainline-6.18-uboot.txt`
  one-shot boot commands and persisted default-boot commands
- `patches/linux-6.18/*.patch`
  kernel patches applied during the WSL build
- `scripts/build_linux_6_18_huashan_wsl.sh`
  main kernel build entry point
- `scripts/build_cv1812h_audio_module_wsl.sh`
  external ALSA board-module build entry point
- `scripts/pack_huashan_fit_wsl.sh`
  FIT packaging step
- `scripts/export_vendor_5_10_npu_deps*.{ps1,sh}`
  export vendor 5.10 ION and TEE sources for the 6.18 TPU work

Building
--------

The scripts assume a workspace layout similar to:

```text
<workspace>/
  artifacts/
  repos/cv1812h-linux-6.18-port/
  work/linux-6.18/
  work/ports/linux-6.18-cv1812h/audio/
  work/third_party/...
```

By default the scripts derive `<workspace>` as the parent of `repos/`.
Override with environment variables if your layout differs.

Important variables:

- `WORKSPACE_ROOT`
- `LINUX_SOURCE_WINDOWS_DIR`
- `ARTIFACT_DIR`
- `CROSS_COMPILE_DIR`
- `MKIMAGE`
- `AUDIO_PORT_DIR`

Build from Windows:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_linux_6_18_huashan_wsl.ps1
```

Build directly from WSL:

```bash
./scripts/build_linux_6_18_huashan_wsl.sh
```

What gets built?
----------------

After a successful build the generated files are copied to:

```text
<workspace>/artifacts/linux-6.18-huashan
```

Typical outputs:

- `Image.gz`
- `cv1812h-huashan-pi.dtb`
- `linux-6.18-huashan.config`
- `System.map`
- `ramboot-mainline-6.18.itb`
- `cv1812h_audio.ko`
- `npu/*.ko`

Booting
-------

The generated FIT image uses this configuration name:

```text
config-cv1812h_wevb_0007a_emmc_huashan
```

For a one-shot TF/SD boot test:

```text
setenv root 'rootfstype=ext4 rootwait rw root=/dev/mmcblk2p7'
setenv mtdparts 'blkdevparts=mmcblk2:8192K(BOOT),512K(MISC),128K(ENV),70656K(ROOTFS),40960K(SYSTEM),15240K(CFG),3145728K(DATA);mmcblk2boot0:1M(fip),1M(fip_bak)'
setenv uImage_addr ${update_addr}
run sdboot
```

To make Linux 6.18 the default boot target while preserving the vendor fallback
path, use the commands recorded in:

- [`configs/huashan-mainline-6.18-uboot.txt`](configs/huashan-mainline-6.18-uboot.txt)

Runtime checks
--------------

Known-good checks on a successful Linux 6.18 boot:

```sh
uname -r
systemctl is-active serial-getty@ttyS0.service systemd-networkd.service ssh.service
ls -l /dev/cvi-tpu0
/usr/local/bin/cvitek-npu-selftest
grep -E '^(CVITEK_NPU_AUTOSTART|CV1812H_AUDIO_AUTOSTART)=' /etc/default/cvitek-npu /etc/default/cv1812h-audio
```

Expected outcomes:

- `uname -r` prints `6.18.0`
- serial, network, and SSH services are `active`
- `/dev/cvi-tpu0` exists
- the NPU self-test passes
- `CVITEK_NPU_AUTOSTART=1`
- `CV1812H_AUDIO_AUTOSTART=0`

License
-------

This repository is released under `GPL-3.0-only`.
