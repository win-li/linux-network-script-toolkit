#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
[[ $PKG_FAMILY == deb ]] || die "L2TP 当前仅支持 Debian/Ubuntu"
if [[ ${AUTO_MODE:-0} == 1 ]]; then USERNAME=vpnuser; PASSWORD=$(random_password); PSK=$(random_password); else prompt_value USERNAME "用户名" vpnuser; prompt_value PASSWORD "密码（留空自动生成）" "" true; PASSWORD=${PASSWORD:-$(random_password)}; prompt_value PSK "IPsec 预共享密钥（留空自动生成）" "" true; PSK=${PSK:-$(random_password)}; fi
valid_name "$USERNAME" || die "用户名格式无效"
install_packages strongswan xl2tpd ppp curl
cat >/etc/ipsec.conf <<'EOF'
config setup
  uniqueids=no
conn l2tp-psk
  type=transport
  authby=secret
  pfs=no
  auto=add
  keyingtries=3
  dpddelay=30
  dpdtimeout=120
  dpdaction=clear
  rekey=no
  left=%defaultroute
  leftprotoport=17/1701
  right=%any
  rightprotoport=17/%any
EOF
printf '%%any %%any : PSK "%s"\n' "$PSK" >/etc/ipsec.secrets
cat >/etc/xl2tpd/xl2tpd.conf <<'EOF'
[global]
port = 1701
[lns default]
ip range = 10.10.10.10-10.10.10.250
local ip = 10.10.10.1
require authentication = yes
pppoptfile = /etc/ppp/options.xl2tpd
length bit = yes
EOF
cat >/etc/ppp/options.xl2tpd <<'EOF'
require-mschap-v2
ms-dns 1.1.1.1
ms-dns 8.8.8.8
auth
mtu 1400
mru 1400
lock
proxyarp
connect-delay 5000
EOF
printf '%s l2tpd %s *\n' "$USERNAME" "$PASSWORD" >/etc/ppp/chap-secrets
cat >/etc/sysctl.d/99-localfoundry-vpn.conf <<'EOF'
net.ipv4.ip_forward=1
net.ipv4.conf.all.accept_redirects=0
net.ipv4.conf.all.send_redirects=0
EOF
sysctl --system >/dev/null
iface=$(ip -4 route show default | awk 'NR==1{print $5}')
iptables -t nat -C POSTROUTING -s 10.10.10.0/24 -o "$iface" -j MASQUERADE 2>/dev/null || iptables -t nat -A POSTROUTING -s 10.10.10.0/24 -o "$iface" -j MASQUERADE
systemctl enable --now strongswan-starter xl2tpd
echo "L2TP/IPsec: $(public_ip)  用户: $USERNAME  密码: $PASSWORD  PSK: $PSK"
