#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20261211.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os; install_packages curl unzip; load_bindings
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=10086; else prompt_value PORT "统一端口" 10086; fi; valid_port "$PORT" || die "端口无效"
curl -fLsS https://github.com/XTLS/Xray-install/raw/main/install-release.sh -o /tmp/xray-install.sh
bash /tmp/xray-install.sh install; rm -f /tmp/xray-install.sh
UUIDS=(); install -d -m 755 /usr/local/etc/xray
{
  echo '{"log":{"loglevel":"warning"},"inbounds":['
  for ((i=0; i<BINDING_COUNT; i++)); do uuid=$(xray uuid); UUIDS[$i]=$uuid; ((i>0)) && echo ','; printf '{"tag":"in%s","listen":"%s","port":%s,"protocol":"vmess","settings":{"clients":[{"id":"%s","alterId":0}]},"streamSettings":{"network":"tcp"}}' "$i" "${LOCAL_IPS[$i]}" "$PORT" "$uuid"; done
  echo '],"outbounds":['
  for ((i=0; i<BINDING_COUNT; i++)); do ((i>0)) && echo ','; printf '{"tag":"out%s","protocol":"freedom","sendThrough":"%s"}' "$i" "${LOCAL_IPS[$i]}"; done
  echo '],"routing":{"rules":['
  for ((i=0; i<BINDING_COUNT; i++)); do ((i>0)) && echo ','; printf '{"type":"field","inboundTag":["in%s"],"outboundTag":"out%s"}' "$i" "$i"; done
  echo ']}}'
} >/usr/local/etc/xray/config.json
xray run -test -config /usr/local/etc/xray/config.json
systemctl enable --now xray; systemctl restart xray; open_tcp_port "$PORT"
accounts=/root/linux-network-toolkit/vmess.txt; write_accounts_header "$accounts" VMESS
for ((i=0; i<BINDING_COUNT; i++)); do printf '%s/%s/%s\n' "${PUBLIC_IPS[$i]}" "$PORT" "${UUIDS[$i]}" | tee -a "$accounts"; done
echo "$BINDING_COUNT 组 VMess 配置已保存到 $accounts"
