#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20261211.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
[[ $PKG_FAMILY == deb ]] || die "L2TP 当前仅支持 Debian/Ubuntu"
PSK='win_vip_net'
# Validate a usable public IPv4 before installing packages to avoid partial installs.
load_bindings
install_packages strongswan xl2tpd ppp curl
echo "安装完成"
read -r -p "请输入您需要自定义设置的l2tp密码(默认:12139):" L2TP_PASSWORD
L2TP_PASSWORD=${L2TP_PASSWORD:-12139}
valid_name "$L2TP_PASSWORD" || die "L2TP密码只能包含字母、数字、点、下划线或短横线，长度1-64位"
cat >/etc/ipsec.conf <<'EOF_IPSEC'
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
EOF_IPSEC
printf '%%any %%any : PSK "%s"\n' "$PSK" >/etc/ipsec.secrets
cat >/etc/xl2tpd/xl2tpd.conf <<'EOF_XL2TP'
[global]
port = 1701
[lns default]
ip range = 10.10.10.10-10.10.10.250
local ip = 10.10.10.1
require authentication = yes
pppoptfile = /etc/ppp/options.xl2tpd
length bit = yes
EOF_XL2TP
cat >/etc/ppp/options.xl2tpd <<'EOF_PPP'
require-mschap-v2
ms-dns 1.1.1.1
ms-dns 8.8.8.8
auth
mtu 1400
mru 1400
lock
proxyarp
connect-delay 5000
EOF_PPP
touch /etc/ppp/chap-secrets; sed -i '/ l2tpd /d' /etc/ppp/chap-secrets
PASSWORDS=()
for ((i=1; i<=BINDING_COUNT; i++)); do
  echo "创建第 $i 个"
  PASSWORDS[$((i-1))]=$L2TP_PASSWORD
  printf 'user%s l2tpd %s 10.10.10.%s\n' "$i" "$L2TP_PASSWORD" "$((i+9))" >>/etc/ppp/chap-secrets
done
cat >/etc/sysctl.d/99-localfoundry-vpn.conf <<'EOF_SYSCTL'
net.ipv4.ip_forward=1
net.ipv4.conf.all.accept_redirects=0
net.ipv4.conf.all.send_redirects=0
EOF_SYSCTL
sysctl --system >/dev/null
iface=$(ip -4 route show default | awk 'NR==1{print $5}')
for ((i=0; i<BINDING_COUNT; i++)); do client_ip="10.10.10.$((i+10))"; iptables -t nat -C POSTROUTING -s "$client_ip/32" -o "$iface" -j SNAT --to-source "${LOCAL_IPS[$i]}" 2>/dev/null || iptables -t nat -A POSTROUTING -s "$client_ip/32" -o "$iface" -j SNAT --to-source "${LOCAL_IPS[$i]}"; done
systemctl enable --now strongswan-starter xl2tpd
accounts=/root/l2tp.txt; write_accounts_header "$accounts" L2TP
for ((i=0; i<BINDING_COUNT; i++)); do
  printf 'ip地址  %s  用户名 user%s 密码  %s  预共享秘钥  %s  对应公网ip  %s\n' "${PUBLIC_IPS[$i]}" "$((i+1))" "${PASSWORDS[$i]}" "$PSK" "${PUBLIC_IPS[$i]}" >>"$accounts"
done
install -d -m 700 /root/linux-network-toolkit
cp "$accounts" /root/linux-network-toolkit/l2tp.txt
chmod 600 /root/linux-network-toolkit/l2tp.txt
GREEN='\033[32m'; RED='\033[31m'; RESET='\033[0m'; line='====================================================================='
echo "配置文件路径/etc/ppp/chap-secrets，修改此文件可改变账号密码等信息，修改完成后重启服务生效systemctl restart xl2tpd"
echo "登陆服务器后，输入lsof -i | grep l2tp 可查看当前服务器所有l2tp连接。"
echo "$line"
echo -e "${RED}              仅供学习使用，切勿用于非法用途。${RESET}"
echo "$line"
echo
echo -e "${GREEN}搭建成功，ip信息已放入/root/l2tp.txt。${RESET}"
echo "---------------------------------------------------------------------"
tail -n "$BINDING_COUNT" "$accounts"
