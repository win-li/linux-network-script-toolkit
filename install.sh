#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
[[ ${EUID:-$(id -u)} -eq 0 ]] || { echo "请使用 root 运行。"; exit 1; }
cat <<'MENU'
独立开源网络服务工具箱
---------------------------------------------
1. Socks5（Dante）
2. Socks5（自定义参数）
3. L2TP/IPsec（strongSwan + xl2tpd）
4. PPTP（仅兼容用途，不推荐）
5. HTTP 代理（Squid）
6. VMess（Xray-core）
7. 停止已安装服务
0. 退出
---------------------------------------------
MENU
read -r -p "请选择服务 [0-7]（默认 1）: " choice
choice=${choice:-1}
case "$choice" in
  1) target=socks5.sh;; 2) target=usocks5.sh;; 3) target=l2tp.sh;;
  4) target=pptp.sh;; 5) target=http.sh;; 6) target=vmess.sh;;
  7) target=uninstall.sh;; 0) exit 0;; *) echo "无效选择"; exit 2;;
esac
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
curl -fL --retry 3 --connect-timeout 10 "$BASE_URL/scripts/clean/$target" -o "$tmp"
chmod 700 "$tmp"; exec "$tmp"
