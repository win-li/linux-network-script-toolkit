#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root
IFACE=$(ip -4 route show default | awk 'NR==1{print $5}'); [[ -n $IFACE ]] || die "找不到默认网卡"
PRIMARY=$(ip -4 -o addr show dev "$IFACE" scope global | awk 'NR==1{print $4}')
[[ $PRIMARY =~ ^([0-9]+\.[0-9]+\.[0-9]+)\.([0-9]+)/([0-9]+)$ ]] || die "无法自动识别 IPv4 子网"
PREFIX=${BASH_REMATCH[1]}; MASK=${BASH_REMATCH[3]}
prompt_value COUNT "添加地址数量" 5
[[ $COUNT =~ ^[0-9]+$ ]] && ((COUNT >= 1 && COUNT <= 64)) || die "数量必须为 1-64"
install -d -m 700 /etc/linux-network-toolkit; : >/etc/linux-network-toolkit/aliases.conf
added=0
for host in $(seq 2 254); do
  cidr="$PREFIX.$host/$MASK"
  [[ $cidr == "$PRIMARY" ]] && continue
  if ! ping -c1 -W1 "$PREFIX.$host" >/dev/null 2>&1; then
    ip address replace "$cidr" dev "$IFACE"; printf '%s %s\n' "$IFACE" "$cidr" >>/etc/linux-network-toolkit/aliases.conf
    added=$((added+1)); ((added >= COUNT)) && break
  fi
done
((added == COUNT)) || die "只找到 $added 个可用候选地址"
echo "已自动添加 $added 个候选地址。请确认云平台已把这些地址路由到本机。"
