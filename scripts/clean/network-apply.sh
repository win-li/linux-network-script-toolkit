#!/usr/bin/env bash
set -Eeuo pipefail
[[ ${EUID:-$(id -u)} -eq 0 ]] || { echo "请使用 root 运行。"; exit 1; }
file=/etc/linux-network-toolkit/aliases.conf
[[ -s $file ]] || { echo "没有已保存的虚拟地址。"; exit 0; }
while read -r iface cidr; do ip link show "$iface" >/dev/null 2>&1 && ip address replace "$cidr" dev "$iface"; done <"$file"
echo "已重新应用保存的网络地址。"
