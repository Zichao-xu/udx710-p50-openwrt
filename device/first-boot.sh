#!/bin/sh
# 在 Recovery 里运行：系统已写好、但重启总落回 Recovery 时，补上升级交接再试启动一次。
# 正常安装请直接用 sysupgrade -n，不需要这个脚本。
set -e
[ "$(cat /etc/udx-recovery-root)" = 'OpenWrt Recovery RAM root' ]
[ "$(cat /sys/class/ubi/ubi0_21/name)" = rootfs ]
/usr/libexec/udx-prepare-upgrade      # 写 pending，并让下次重启带上 0xb65a；之后只有 60 秒窗口
/usr/libexec/udx-boot-state trial
sync; (sleep 1; reboot -f) >/dev/null 2>&1 &
echo rebooting
