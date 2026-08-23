#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os; install_packages curl unzip; load_bindings
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=8388; else prompt_value PORT "统一端口" 8388; fi; valid_port "$PORT" || die "端口无效"
curl -fLsS https://github.com/XTLS/Xray-install/raw/main/install-release.sh -o /tmp/xray-install.sh
bash /tmp/xray-install.sh install; rm -f /tmp/xray-install.sh
PASSWORDS=(); install -d -m 755 /usr/local/etc/xray
{
  echo '{"log":{"loglevel":"warning"},"inbounds":['
  for ((i=0; i<BINDING_COUNT; i++)); do pass=$(random_password); PASSWORDS[$i]=$pass; ((i>0)) && echo ','; printf '{"tag":"in%s","listen":"%s","port":%s,"protocol":"shadowsocks","settings":{"method":"aes-256-gcm","password":"%s","network":"tcp,udp"}}' "$i" "${LOCAL_IPS[$i]}" "$PORT" "$pass"; done
  echo '],"outbounds":['
  for ((i=0; i<BINDING_COUNT; i++)); do ((i>0)) && echo ','; printf '{"tag":"out%s","protocol":"freedom","sendThrough":"%s"}' "$i" "${LOCAL_IPS[$i]}"; done
  echo '],"routing":{"rules":['
  for ((i=0; i<BINDING_COUNT; i++)); do ((i>0)) && echo ','; printf '{"type":"field","inboundTag":["in%s"],"outboundTag":"out%s"}' "$i" "$i"; done
  echo ']}}'
} >/usr/local/etc/xray/config.json
xray run -test -config /usr/local/etc/xray/config.json
systemctl enable --now xray; systemctl restart xray; open_tcp_port "$PORT"
accounts=/root/linux-network-toolkit/shadowsocks.txt; write_accounts_header "$accounts" SHADOWSOCKS
for ((i=0; i<BINDING_COUNT; i++)); do printf '%s/%s/aes-256-gcm/%s\n' "${PUBLIC_IPS[$i]}" "$PORT" "${PASSWORDS[$i]}" | tee -a "$accounts"; done
echo "$BINDING_COUNT 组 Shadowsocks 配置已保存到 $accounts"
