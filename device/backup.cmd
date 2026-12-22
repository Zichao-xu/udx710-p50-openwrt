@echo off
rem 在 Windows 上运行：把设备全部 UBI 卷备份到当前目录的 stock\，并生成设备端哈希
rem 用法：backup.cmd <ssh私钥路径>
if not exist stock mkdir stock
set K=ssh -T -i %1 -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL root@192.168.9.1
%K% "for v in /sys/class/ubi/ubi0_*; do echo ${v##*/} $(cat $v/name); done" > stock\volumes.txt
for /f "tokens=1,2" %%a in (stock\volumes.txt) do %K% "cat /dev/%%a" > stock\%%b.img
%K% "for v in /sys/class/ubi/ubi0_*; do echo $(sha256sum < /dev/${v##*/} | cut -c1-64) $(cat $v/name); done" > stock\device_sha256.txt
