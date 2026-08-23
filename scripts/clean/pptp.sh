#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
[[ $PKG_FAMILY == deb ]] || die "PPTP 当前仅支持提供 pptpd 包的 Debian/Ubuntu；建议使用 L2TP/IPsec"
if [[ ${AUTO_MODE:-0} == 1 ]]; then USERNAME=vpnuser; PASSWORD=$(random_password); else prompt_value USERNAME "用户名" vpnuser; prompt_value PASSWORD "密码（留空自动生成）" "" true; PASSWORD=${PASSWORD:-$(random_password)}; fi
valid_name "$USERNAME" || die "用户名格式无效"
install_packages pptpd ppp curl iptables
cat >/etc/pptpd.conf <<'EOF'
option /etc/ppp/pptpd-options
localip 10.20.20.1
remoteip 10.20.20.10-250
EOF
cat >/etc/ppp/pptpd-options <<'EOF'
name pptpd
refuse-pap
refuse-chap
refuse-mschap
require-mschap-v2
require-mppe-128
ms-dns 1.1.1.1
ms-dns 8.8.8.8
proxyarp
lock
nobsdcomp
EOF
printf '%s pptpd %s *\n' "$USERNAME" "$PASSWORD" >/etc/ppp/chap-secrets
echo net.ipv4.ip_forward=1 >/etc/sysctl.d/99-localfoundry-pptp.conf; sysctl --system >/dev/null
iface=$(ip -4 route show default | awk 'NR==1{print $5}')
iptables -t nat -C POSTROUTING -s 10.20.20.0/24 -o "$iface" -j MASQUERADE 2>/dev/null || iptables -t nat -A POSTROUTING -s 10.20.20.0/24 -o "$iface" -j MASQUERADE
systemctl enable --now pptpd
echo "PPTP: $(public_ip)  用户: $USERNAME  密码: $PASSWORD（PPTP 加密较弱，仅用于兼容旧设备）"
