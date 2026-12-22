#!/bin/sh
# 在主系统里运行（只读）：读 eSIM 芯片信任的证书（EuiccInfo1），不写入任何内容。
at() {
 r=$(ubus -t 40 call udx.cellular at_debug "{\"command\":\"$(echo "$1" | sed 's/"/\\"/g')\",\"timeout\":10}")
 eval "$(echo "$r" | jsonfilter -e 'I=@.operation_id' -e 'K=@.broker_id' -e 'B=@.boot_id')"
 n=0; while [ $n -lt 15 ]; do
  o=$(ubus call udx.cellular operation_status "{\"id\":$I,\"broker_id\":\"$K\",\"boot_id\":\"$B\"}")
  case "$o" in *'"queued"'*|*'"running"'*) sleep 1; n=$((n+1));; *) break;; esac
 done
 echo "$o" | jsonfilter -e '@.result.response' | tr -d '\r'
}
ch=$(at 'AT+CCHO="A0000005591010FFFFFFFF8900000100"' | sed -n 's/^+CCHO: *//p')
[ -n "$ch" ] || { echo "打不开 eSIM 管理程序：没有 eUICC，或选错了卡槽"; exit 1; }
len=$(at "AT+CGLA=$ch,16,\"8${ch}E2910003BF2000\"" | sed -n 's/.*,61\(..\)$/\1/p')
info=$(at "AT+CGLA=$ch,10,\"8${ch}C00000$len\"" | tr 'a-f' 'A-F')
at "AT+CCHC=$ch" >/dev/null
echo "$info" | head -1
has() { case "$info" in *$1*) echo "信任：$2";; esac; }
has 81370F5125D0B1D408D4C3B232E6D25E795BEBFB "GSMA 国际通用（可写通用 / 境外套餐）"
has CDF6D1C0A7B07F98A861B6E378B82F648D99663E "中国移动"
has 16B5D16048E3EA02BD4B606E5F77A4BF20808D83 "中国联通"
has D3EF83FC503F9C6EC4B7F6AE055B7F1373D4AB1E "中国电信"
