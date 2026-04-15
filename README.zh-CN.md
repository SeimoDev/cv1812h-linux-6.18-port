CV1812H 华山派 Linux 6.18 移植
================================

[English](README.md)

这是什么？
-----------

这个仓库收集的是 CV1812H 华山派适配 Linux 6.18 时需要的板级配置、
补丁和构建脚本，目标是在保留原厂 Huashan U-Boot 启动链的前提下，把
主线 Linux 6.18 变成一套可在实板上使用的结果。

主线内核已经有这块板子的基础 DTS 支持。这里做的事情是把这些基础支持
补齐为真正可启动、可重启、可进用户态、可跑 TPU 的移植流程。

仓库包含：

- 华山派专用内核配置增量
- 已验证的板级 DTS
- 与原厂 U-Boot `bootm` 流程兼容的 FIT 模板
- `dw_wdt` 的 reboot 修复补丁
- WSL 构建脚本
- 给 6.18 TPU bring-up 使用的 vendor 5.10 依赖导出脚本

现在能做什么？
--------------

截至 2026 年 4 月 15 日，已经在实板验证通过：

- Linux `6.18.0` 可通过原厂 Huashan U-Boot 启动
- 系统可进入 `systemd`
- `serial-getty@ttyS0.service` 正常
- `systemd-networkd` 可在 `eth0` 上拿到 DHCP
- `ssh.service` 正常，可从主机侧连通
- `reboot -f` 不再卡死在 `machine_restart()`
- Linux 6.18 可被设置为默认启动内核
- CVITEK TPU 模块链可在 6.18 下工作
- `/dev/cvi-tpu0` 可生成，最小运行时自检通过

当前稳定形态是：

- 默认启动 Linux 6.18
- 默认启用 NPU
- 默认关闭音频

哪些还没完成？
--------------

这还不是原厂 5.10 BSP 的完整功能对齐版本。

仍未完成：

- 板载音频还不适合默认启用
- 摄像头和 ISP 链路
- 原厂多媒体栈
- TPU 之外更完整的 vendor 用户态整合

Reboot 修复
-----------

`reboot` 的修复是内核侧修复，不是用户态绕过。

依赖项：

- `CONFIG_DW_WATCHDOG=y`
- DTS 中增加华山派 watchdog 节点
- 为 `sophgo,cv1812h-wdt` 增加 `dw_wdt` quirk

补丁在：

- [`patches/linux-6.18/0001-watchdog-dw_wdt-add-cv1812h-reset-quirk.patch`](patches/linux-6.18/0001-watchdog-dw_wdt-add-cv1812h-reset-quirk.patch)

NPU 支持
--------

当前已验证的 6.18 默认模块链是：

```text
ion_legacy_core.ko
cvitek_ion_platform.ko
tee_cv_private.ko
cv181x_sys.ko
cv181x_base.ko
cv181x_rtos_cmdqu.ko
cv181x_tpu.ko
```

`cv181x_fast_image.ko` 被刻意排除在默认启动链之外，因为它在这套 6.18
移植上仍会触发 Oops。

板上已验证：

- `/dev/cvi-tpu0` 存在
- `cvitek-npu-init.service` 正常启动
- 运行时探针可以初始化设备并分配显存

仓库结构
--------

- `configs/linux-6.18-huashan.fragment`
  华山派专用的内核配置增量
- `configs/cv1812h-huashan-pi.dts`
  当前已验证的板级 DTS
- `configs/huashan-mainline-6.18.its`
  适配原厂 Huashan U-Boot 流程的 FIT 模板
- `configs/huashan-mainline-6.18-uboot.txt`
  一次性启动命令和默认启动固化命令
- `patches/linux-6.18/*.patch`
  WSL 构建时应用的内核补丁
- `scripts/build_linux_6_18_huashan_wsl.sh`
  主内核构建入口
- `scripts/build_cv1812h_audio_module_wsl.sh`
  外置 ALSA 板级模块构建入口
- `scripts/pack_huashan_fit_wsl.sh`
  FIT 打包步骤
- `scripts/export_vendor_5_10_npu_deps*.{ps1,sh}`
  导出 6.18 TPU bring-up 所需的 vendor 5.10 ION/TEE 依赖

如何构建？
----------

脚本默认假设工作区结构类似：

```text
<workspace>/
  artifacts/
  repos/cv1812h-linux-6.18-port/
  work/linux-6.18/
  work/ports/linux-6.18-cv1812h/audio/
  work/third_party/...
```

脚本默认会把 `<workspace>` 视为 `repos/` 的上一级目录。
如果你的目录布局不同，可以通过环境变量覆盖。

常用变量：

- `WORKSPACE_ROOT`
- `LINUX_SOURCE_WINDOWS_DIR`
- `ARTIFACT_DIR`
- `CROSS_COMPILE_DIR`
- `MKIMAGE`
- `AUDIO_PORT_DIR`

在 Windows 下构建：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_linux_6_18_huashan_wsl.ps1
```

在 WSL 下直接构建：

```bash
./scripts/build_linux_6_18_huashan_wsl.sh
```

会生成什么？
------------

构建成功后，产物默认复制到：

```text
<workspace>/artifacts/linux-6.18-huashan
```

典型产物包括：

- `Image.gz`
- `cv1812h-huashan-pi.dtb`
- `linux-6.18-huashan.config`
- `System.map`
- `ramboot-mainline-6.18.itb`
- `cv1812h_audio.ko`
- `npu/*.ko`

如何启动？
----------

生成的 FIT 使用这个配置名：

```text
config-cv1812h_wevb_0007a_emmc_huashan
```

如果只是做一次性 TF/SD 启动测试，可在 U-Boot 中执行：

```text
setenv root 'rootfstype=ext4 rootwait rw root=/dev/mmcblk2p7'
setenv mtdparts 'blkdevparts=mmcblk2:8192K(BOOT),512K(MISC),128K(ENV),70656K(ROOTFS),40960K(SYSTEM),15240K(CFG),3145728K(DATA);mmcblk2boot0:1M(fip),1M(fip_bak)'
setenv uImage_addr ${update_addr}
run sdboot
```

如果要把 Linux 6.18 固化为默认启动，同时保留原厂回退链，请使用：

- [`configs/huashan-mainline-6.18-uboot.txt`](configs/huashan-mainline-6.18-uboot.txt)

运行态检查
----------

Linux 6.18 正常启动后，以下检查应通过：

```sh
uname -r
systemctl is-active serial-getty@ttyS0.service systemd-networkd.service ssh.service
ls -l /dev/cvi-tpu0
/usr/local/bin/cvitek-npu-selftest
grep -E '^(CVITEK_NPU_AUTOSTART|CV1812H_AUDIO_AUTOSTART)=' /etc/default/cvitek-npu /etc/default/cv1812h-audio
```

预期结果：

- `uname -r` 输出 `6.18.0`
- 串口、网络、SSH 服务都是 `active`
- `/dev/cvi-tpu0` 存在
- NPU 自检通过
- `CVITEK_NPU_AUTOSTART=1`
- `CV1812H_AUDIO_AUTOSTART=0`

许可证
------

本仓库按 `GPL-3.0-only` 发布。
