#!/usr/bin/env bash
set -Eeuo pipefail
[[ ${EUID:-$(id -u)} -eq 0 ]] || exit 1
for s in danted squid xl2tpd strongswan-starter pptpd xray; do systemctl disable --now "$s" 2>/dev/null || true; done
for i in $(seq 1 10); do systemctl disable --now "danted-multi@$i" 2>/dev/null || true; done
echo "已停止工具箱服务；保留软件包与配置，避免误删系统数据。"
