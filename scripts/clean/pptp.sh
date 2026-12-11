#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20261211.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
[[ $PKG_FAMILY == deb ]] || die "PPTP 当前仅支持提供 pptpd 包的 Debian/Ubuntu；建议使用 L2TP/IPsec"
install_packages pptpd ppp curl iptables
load_bindings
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
touch /etc/ppp/chap-secrets; sed -i '/ pptpd /d' /etc/ppp/chap-secrets; PASSWORDS=()
for ((i=1; i<=BINDING_COUNT; i++)); do PASSWORDS[$((i-1))]=$(random_password); printf 'user%s pptpd %s 10.20.20.%s\n' "$i" "${PASSWORDS[$((i-1))]}" "$((i+9))" >>/etc/ppp/chap-secrets; done
echo net.ipv4.ip_forward=1 >/etc/sysctl.d/99-localfoundry-pptp.conf; sysctl --system >/dev/null
iface=$(ip -4 route show default | awk 'NR==1{print $5}')
for ((i=0; i<BINDING_COUNT; i++)); do client_ip="10.20.20.$((i+10))"; iptables -t nat -C POSTROUTING -s "$client_ip/32" -o "$iface" -j SNAT --to-source "${LOCAL_IPS[$i]}" 2>/dev/null || iptables -t nat -A POSTROUTING -s "$client_ip/32" -o "$iface" -j SNAT --to-source "${LOCAL_IPS[$i]}"; done
systemctl enable --now pptpd
accounts=/root/linux-network-toolkit/pptp.txt; write_accounts_header "$accounts" PPTP
for ((i=0; i<BINDING_COUNT; i++)); do printf '%s user%s %s exit=%s\n' "${PUBLIC_IPS[$i]}" "$((i+1))" "${PASSWORDS[$i]}" "${PUBLIC_IPS[$i]}" | tee -a "$accounts"; done
echo "$BINDING_COUNT 组 PPTP 账号已保存到 $accounts（PPTP 加密较弱，仅用于兼容旧设备）"
