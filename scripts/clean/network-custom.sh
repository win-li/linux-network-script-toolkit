#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root
prompt_value IFACE "网卡名称" "$(ip -4 route show default | awk 'NR==1{print $5}')"
ip link show "$IFACE" >/dev/null 2>&1 || die "网卡不存在"
prompt_value CIDRS "要添加的 CIDR（多个用空格分隔）" ""
[[ -n $CIDRS ]] || die "未输入地址"
install -d -m 700 /etc/linux-network-toolkit
: >/etc/linux-network-toolkit/aliases.conf
for cidr in $CIDRS; do
  [[ $cidr =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$ ]] || die "CIDR 格式无效: $cidr"
  ip address replace "$cidr" dev "$IFACE"
  printf '%s %s\n' "$IFACE" "$cidr" >>/etc/linux-network-toolkit/aliases.conf
done
echo "虚拟地址已添加并保存。使用菜单 0 可重新应用。"
