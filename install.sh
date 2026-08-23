#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
[[ ${EUID:-$(id -u)} -eq 0 ]] || { echo "请使用 root 运行。"; exit 1; }
GREEN='\033[32m'; RED='\033[31m'; RESET='\033[0m'
line='-----------------------------------------------------------------------------'
echo -e "免费一键脚本严禁止于非法用途，支持socks5/l2tp/pptp/http"
echo "$line"
echo -e "${GREEN}1. Socks5 一键脚本                        适用于比特指纹浏览器/模拟器${RESET}"
echo "$line"
echo -e "${GREEN}2. Socks5 一键脚本_自定义参数             适用于比特指纹浏览器/模拟器${RESET}"
echo "$line"
echo -e "${GREEN}3. L2TP 一键脚本                          适用于系统自带的拨号${RESET}"
echo "$line"
echo -e "${GREEN}4. PPTP 一键脚本                          适用于系统自带的拨号${RESET}"
echo "$line"
echo -e "${GREEN}5. HTTP 一键脚本${RESET}"
echo "$line"
echo -e "${GREEN}6. Vmess 一键脚本${RESET}"
echo "$line"
echo -e "${GREEN}7. 关闭已安装的脚本服务${RESET}"
echo "$line"
echo "8. 虚拟子网自定义_匹配任意子网"
echo "$line"
echo -e "${GREEN}9. 虚拟子网自匹配一键安装(单台耗时约3分钟)${RESET}"
echo "$line"
read -r -p "选择你需要搭建的服务(请选择序号，默认:1):" choice
choice=${choice:-1}
case "$choice" in
  1) target=socks5.sh; mode=1;; 2) target=usocks5.sh; mode=0;; 3) target=l2tp.sh; mode=1;;
  4) target=pptp.sh; mode=1;; 5) target=http.sh; mode=1;; 6) target=vmess.sh; mode=1;;
  7) target=uninstall.sh;; 8) target=network-custom.sh;; 9) target=network-auto.sh;;
  t|T) target=vlan.sh;; s|S) target=shadowsocks.sh; mode=1;; 0) target=network-apply.sh;;
  99) exit 0;; *) echo "无效选择"; exit 2;;
esac
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
curl -fL --retry 3 --connect-timeout 10 "$BASE_URL/scripts/clean/$target" -o "$tmp"
chmod 700 "$tmp"; exec env AUTO_MODE="${mode:-0}" "$tmp"
