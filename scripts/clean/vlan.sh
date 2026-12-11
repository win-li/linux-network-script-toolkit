#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20261211.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
prompt_value PARENT "父网卡" "$(ip -4 route show default | awk 'NR==1{print $5}')"; ip link show "$PARENT" >/dev/null 2>&1 || die "网卡不存在"
prompt_value VLAN_ID "VLAN ID" 100; [[ $VLAN_ID =~ ^[0-9]+$ ]] && ((VLAN_ID >= 1 && VLAN_ID <= 4094)) || die "VLAN ID 无效"
prompt_value CIDR "VLAN 地址/CIDR" ""; [[ -n $CIDR ]] || die "必须填写 CIDR"
NAME="$PARENT.$VLAN_ID"
ip link show "$NAME" >/dev/null 2>&1 || ip link add link "$PARENT" name "$NAME" type vlan id "$VLAN_ID"
ip address replace "$CIDR" dev "$NAME"; ip link set "$NAME" up
echo "VLAN 已启用: $NAME $CIDR（当前为运行时配置）"
