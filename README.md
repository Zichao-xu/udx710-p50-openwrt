# 数源 5G 通信壳（Dorado P50 / UDX710）刷 OpenWrt 记录

2026-12-22 在一台 Dorado P50 壳（板型 `udx710_4h10`）上刷通。只在这一台上验证过。

**结论**
- 能刷：主系统启动、自检、软件重启、USB 网络、网页后台、基带都正常。
- 内置 eSIM 芯片只认国内三大运营商，境外和通用 eSIM 套餐写不进去。
- 没验证：断电冷启动、蜂窝上网（没有可用的卡）、网速、发热、长期稳定性。

## 能用的组合

| 分区 | 文件 | 来源 | SHA-256 |
|---|---|---|---|
| splloader | `splloader.bin`（下载后改名为 `splloader-p50pro.bin`） | [xuxin1955/Actions](https://github.com/xuxin1955/Actions) 的 `sy108-oem/p50pro/` | `f1d4692cb467ec9c5c2530df39ca5bdd6ebf44ebe6a599fa2aed639f4fc173a5` |
| sml | 原厂，不动 | 设备自带 | |
| uboot | `uboot-p50pro.bin` | [xuxin1955 2026.12.20-1602](https://github.com/xuxin1955/Actions/releases/tag/2026.12.20-1602) | `86ae90c800bff227358b6be1386a494ee86a6c3aeebbd51cfddc4c0d0ec531ab` |
| recovery | `boot-recovery.bin` | [lai-art v2026.12.02-2](https://github.com/lai-art/sy108-mainline/releases/tag/v2026.12.02-2) | `b231e742966b16dadad14116af72fdedb50fad28b7f12f7f9175f9a24f673d4d` |
| 系统 | `sysupgrade.bin` | 同上 | `07b141d4f016ae28127ec00fc5ccd16a3152225b8ebd4cd9f7bec012dfbcd36c` |

刷机工具用 xuxin1955 同一版里的 `spd_dump.zip`。它自带的 Recovery 在这台上起不来（没有 USB），原因没查清，换成 lai-art 的就好了。

## 推荐流程

> 这是按踩坑结果整理的顺序。每一步的操作都单独验证过，例外有两处：第 4 步的 `sysupgrade -n` 是固件作者的官方命令，我们当时是手动分步写的；整套流程没有从头到尾重跑过。

**1. 进下载模式**
驱动用展锐官方的 `sprdvcom`，不要用 Zadig 换驱动。设备显示为 `SPRD U2S Diag`（USB `1782:4D00`）就对了。
- SPL 完好：要短接测试点。
- SPL 已空：普通插拔就会进，不用短接。
- `adb reboot autodloader` 会**擦掉 SPL**，之后原厂系统无法启动。没备份前不要用。

**2. 先备份启动分区**

```
spd_dump.exe --wait 3600 skip_confirm 1 exec_addr 0x3f28 fdl fdl1 0x28007000 fdl fdl2 0x9efffe00 exec timeout 180000 path backup
```

看到 `FDL2 >` 后：

```
read_part splloader 0 262144 splloader.bin
read_part uboot 0 1310720 uboot.bin
read_part sml 0 786432 sml.bin
```

`timeout 180000` 不能省，默认超时太短，会在落盘完成前报错。

**3. 写 Recovery、U-Boot、SPL**

```
w recovery boot-recovery.bin
w uboot uboot-p50pro.bin
w splloader splloader-p50pro.bin
```

每个写完都用 `read_part` 读回比对哈希，全部一致再发 `reset`。约 20 秒后电脑会出现 USB 网卡，地址 `192.168.9.1`，账号 `root` / `admin`。

**4. 备份原厂卷，再装系统**
进 Recovery 后先运行 [`device/backup.cmd`](device/backup.cmd)，把全部 UBI 卷存到电脑并比对哈希。里面有本机的基带校准数据，丢了找不回来。然后把 `sysupgrade.bin` 传到 `/tmp`，执行：

```sh
sysupgrade -n /tmp/sysupgrade.bin
```

这一步会清空原厂系统和数据。

**5. 验收**
在主系统里运行 [`device/check.sh`](device/check.sh)。看到“自检：通过”和 `udx_boot_state=ready`，以后开机才会直接进主系统。

## 踩过的坑

**系统写好了，重启却总回 Recovery**
U-Boot 试启动新系统要同时满足三条：`misc` 状态为 `trial`、RTC 标记为 `0xb65a`、是正常重启。只运行 `udx-boot-state pending` 和 `trial` 缺了 `0xb65a`，必回 Recovery。这个标记由 `/usr/libexec/udx-prepare-upgrade` 负责，官方 `sysupgrade` 会自动调用。手动写系统的话，用 [`device/first-boot.sh`](device/first-boot.sh) 补上。依据是 [U-Boot 源码](https://github.com/jason-liu-4980/sy108-uboot-spl) 的 `boot-policy.c`，补上后一次启动成功。

**SPL 不能在 Linux 里写**
在 Recovery 里用 `mtd write` 写 SPL，Linux 自己读回一致，但芯片不认，重启又进下载模式；用刷机工具读出来的内容也不一样。必须用 `spd_dump` 写。原因推测是启动区的存放格式不同，未证实。

**`system.bin` 写进去不启动**
有的包里 `system.bin` 其实是 `sysupgrade` 升级包（开头是 `sysupgrade-sy108/`），不能直接写分区。

**`FDL2: incompatible partition` 不是错误**
这是执行 FDL2 后的正常分支，会照常继续。

**怎么判断卡在哪一级**
SPL 为空时，把 SPL 只送进内存运行，不写闪存（[`windows/ram.ps1`](windows/ram.ps1)）：
- 约 1 秒就回到下载模式：U-Boot 能跑，只是找不到或不认 Recovery。
- 一直没动静：Recovery 起来了但卡住，换一个 Recovery。
- 出现网卡：成功，再把 SPL 写进闪存。

SPL 为空还有个好处：`reset` 后会自动回到下载模式，可以全程远程反复试。所以 SPL 放到最后写最省事。

## 内置 eSIM

- SIM 1 位置是一颗标准 eUICC（捷德，SGP.22 v2.2.2），用 `AT+CCHO` / `AT+CGLA` 可以访问。
- 只信任移动、联通、电信各一个证书，没有 GSMA 国际证书 `81370F51…`。证书在出厂时就定了，换系统或移植 [lpac](https://github.com/estkme-group/lpac) 都改变不了。证书归属来自[社区对照表](https://euicc-manual.osmocom.org/docs/pki/ci)。
- 国内套餐技术上可行，但需要运营商给这台设备发激活码，没核实现在还办不办。
- 卡号全 0 且“已就绪”，是芯片里没有套餐；显示“中国电信”只是搜到的基站。

用 [`device/esim-info.sh`](device/esim-info.sh) 可以复查，只读取，不写入。

## 硬件和系统

双核 ARM64，可用内存约 200 MB，闪存约 256 MB（装完剩约 43 MB）。OpenWrt 25.12.6，内核 7.3.0。当 5G 网卡或轻量路由够用，跑不了 Docker 或安卓。已知小问题：CPU 调频驱动加载失败；不支持开机状态下换 SIM 卡。

## 文件

| 文件 | 用途 | 状态 |
|---|---|---|
| `device/check.sh` | 主系统验收 | 已实跑 |
| `device/esim-info.sh` | 读 eSIM 证书 | 已实跑 |
| `device/backup.cmd` | 备份全部 UBI 卷 | 改自实跑过的版本，改后未重跑 |
| `device/first-boot.sh` | 补升级交接 | 改自实跑过的版本，改后未重跑 |
| `windows/daemon.ps1`、`send.ps1`、`ram.ps1` | 远程保持刷机会话、发命令、内存启动 | 已实跑；路径写死为 `C:\sy108work\new1220`，要先改 |

固件不在本仓库里，请从上面的来源下载。设备备份含 IMEI 和校准数据，不要上传。
