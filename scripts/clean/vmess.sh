#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
install_packages curl unzip
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=10086; else prompt_value PORT "端口" 10086; fi; valid_port "$PORT" || die "端口无效"
curl -fLsS https://github.com/XTLS/Xray-install/raw/main/install-release.sh -o /tmp/xray-install.sh
bash /tmp/xray-install.sh install; rm -f /tmp/xray-install.sh
UUID=$(xray uuid)
install -d -m 755 /usr/local/etc/xray
cat >/usr/local/etc/xray/config.json <<EOF
{"log":{"loglevel":"warning"},"inbounds":[{"listen":"0.0.0.0","port":$PORT,"protocol":"vmess","settings":{"clients":[{"id":"$UUID","alterId":0}]},"streamSettings":{"network":"tcp"}}],"outbounds":[{"protocol":"freedom"}]}
EOF
systemctl enable --now xray; open_tcp_port "$PORT"
echo "VMess: $(public_ip):$PORT  UUID: $UUID  传输: TCP"
