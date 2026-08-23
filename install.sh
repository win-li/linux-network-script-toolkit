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
8. 虚拟子网：自定义地址
9. 虚拟子网：自动匹配
t. VLAN 辅助配置
s. Shadowsocks（Xray-core）
0. 重新应用已保存的网络配置
99. 退出
---------------------------------------------
MENU
read -r -p "请选择服务（默认 1）: " choice
choice=${choice:-1}
case "$choice" in
  1) target=socks5.sh;; 2) target=usocks5.sh;; 3) target=l2tp.sh;;
  4) target=pptp.sh;; 5) target=http.sh;; 6) target=vmess.sh;;
  7) target=uninstall.sh;; 8) target=network-custom.sh;; 9) target=network-auto.sh;;
  t|T) target=vlan.sh;; s|S) target=shadowsocks.sh;; 0) target=network-apply.sh;;
  99) exit 0;; *) echo "无效选择"; exit 2;;
esac
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
curl -fL --retry 3 --connect-timeout 10 "$BASE_URL/scripts/clean/$target" -o "$tmp"
chmod 700 "$tmp"; exec "$tmp"
