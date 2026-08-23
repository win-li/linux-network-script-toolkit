#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os; install_packages curl unzip
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=8388; PASSWORD=$(random_password); else prompt_value PORT "端口" 8388; prompt_value PASSWORD "密码（留空自动生成）" "" true; PASSWORD=${PASSWORD:-$(random_password)}; fi; valid_port "$PORT" || die "端口无效"
curl -fLsS https://github.com/XTLS/Xray-install/raw/main/install-release.sh -o /tmp/xray-install.sh
bash /tmp/xray-install.sh install; rm -f /tmp/xray-install.sh
install -d -m 755 /usr/local/etc/xray
cat >/usr/local/etc/xray/config.json <<EOF
{"log":{"loglevel":"warning"},"inbounds":[{"listen":"0.0.0.0","port":$PORT,"protocol":"shadowsocks","settings":{"method":"aes-256-gcm","password":"$PASSWORD","network":"tcp,udp"}}],"outbounds":[{"protocol":"freedom"}]}
EOF
systemctl enable --now xray; open_tcp_port "$PORT"
echo "Shadowsocks: $(public_ip):$PORT  方法: aes-256-gcm  密码: $PASSWORD"
