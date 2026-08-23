#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
if [[ ${AUTO_MODE:-0} == 1 ]]; then USERNAME=proxyuser; PASSWORD=$(random_password); PORT=3128; else prompt_value USERNAME "用户名" proxyuser; prompt_value PASSWORD "密码（留空自动生成）" "" true; PASSWORD=${PASSWORD:-$(random_password)}; prompt_value PORT "端口" 3128; fi
valid_name "$USERNAME" || die "用户名格式无效"; valid_port "$PORT" || die "端口无效"
if [[ $PKG_FAMILY == deb ]]; then install_packages squid apache2-utils curl; else install_packages squid httpd-tools curl; fi
htpasswd -bc /etc/squid/passwd "$USERNAME" "$PASSWORD"
helper=$(find /usr/lib /usr/lib64 -type f -name basic_ncsa_auth 2>/dev/null | head -n1); [[ -n $helper ]] || die "未找到 Squid 认证程序"
cat >/etc/squid/squid.conf <<EOF
http_port $PORT
auth_param basic program $helper /etc/squid/passwd
auth_param basic realm PrivateProxy
acl authenticated proxy_auth REQUIRED
http_access allow authenticated
http_access deny all
cache deny all
EOF
systemctl enable --now squid; open_tcp_port "$PORT"
echo "HTTP: $(public_ip):$PORT  用户: $USERNAME  密码: $PASSWORD"
