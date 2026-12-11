#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20261211.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=3128; else prompt_value PORT "统一端口" 3128; fi
valid_port "$PORT" || die "端口无效"
if [[ $PKG_FAMILY == deb ]]; then install_packages squid apache2-utils curl; else install_packages squid httpd-tools curl; fi
load_bindings
helper=$(find /usr/lib /usr/lib64 -type f -name basic_ncsa_auth 2>/dev/null | head -n1); [[ -n $helper ]] || die "未找到 Squid 认证程序"
: >/etc/squid/passwd; PASSWORDS=()
for ((i=1; i<=BINDING_COUNT; i++)); do pass=$(random_password); PASSWORDS[$((i-1))]=$pass; htpasswd -b /etc/squid/passwd "user$i" "$pass"; done
{
  echo "http_port $PORT"
  echo "auth_param basic program $helper /etc/squid/passwd"
  echo "auth_param basic realm PrivateProxy"
  for ((i=1; i<=BINDING_COUNT; i++)); do echo "acl account$i proxy_auth user$i"; done
  for ((i=1; i<=BINDING_COUNT; i++)); do echo "tcp_outgoing_address ${LOCAL_IPS[$((i-1))]} account$i"; done
  echo "acl authenticated proxy_auth REQUIRED"
  echo "http_access allow authenticated"
  echo "http_access deny all"
  echo "cache deny all"
} >/etc/squid/squid.conf
squid -k parse; systemctl enable --now squid; systemctl restart squid; open_tcp_port "$PORT"
accounts=/root/linux-network-toolkit/http.txt; write_accounts_header "$accounts" HTTP
for ((i=0; i<BINDING_COUNT; i++)); do printf '%s/%s/user%s/%s\n' "${PUBLIC_IPS[$i]}" "$PORT" "$((i+1))" "${PASSWORDS[$i]}" | tee -a "$accounts"; done
echo "$BINDING_COUNT 组 HTTP 账号已保存到 $accounts"
