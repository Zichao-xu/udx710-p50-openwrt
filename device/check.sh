#!/bin/sh
# 在主系统里运行（只读）：确认自检、基带和 SIM 状态。不输出 IMEI / ICCID / IMSI 全号。
cat /etc/udx-openwrt-root 2>/dev/null || cat /etc/udx-recovery-root
b=$(cat /proc/sys/kernel/random/boot_id)
[ "$(cat /run/udx-boot-accepted 2>/dev/null)" = "$b" ] && echo "自检：通过" || echo "自检：未通过"
for v in /sys/class/ubi/ubi0_*; do [ "$(cat $v/name)" = misc ] && head -c 65536 /dev/${v##*/} | tr '\0' '\n' | grep -a -o 'udx_boot_state=[a-z]*'; done
echo "基带：$(ubus call udx.runtime status | jsonfilter -e '@.baseband')"
s=$(ubus call udx.cellular status); g() { echo "$s" | jsonfilter -e "$1"; }
echo "SIM：$(g '@.sim.state')  卡号前 6 位：$(g '@.iccid' | cut -c1-6)  已注册：$(g '@.registration.registered')"
