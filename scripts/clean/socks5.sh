#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
if [[ ${AUTO_MODE:-0} == 1 ]]; then USERNAME=proxyuser; PASSWORD=$(random_password); PORT=1080; else prompt_value USERNAME "用户名" proxyuser; prompt_value PASSWORD "密码（留空自动生成）" "" true; PASSWORD=${PASSWORD:-$(random_password)}; prompt_value PORT "端口" 1080; fi
valid_name "$USERNAME" || die "用户名格式无效"; valid_port "$PORT" || die "端口无效"
install_packages dante-server curl
id "$USERNAME" >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin "$USERNAME"
echo "$USERNAME:$PASSWORD" | chpasswd
iface=$(ip -4 route show default | awk 'NR==1{print $5}'); [[ -n $iface ]] || die "找不到默认网卡"
cat >/etc/danted.conf <<EOF
logoutput: syslog
internal: 0.0.0.0 port = $PORT
external: $iface
socksmethod: username
clientmethod: none
user.privileged: root
user.notprivileged: nobody
client pass { from: 0.0.0.0/0 to: 0.0.0.0/0 log: connect disconnect error }
socks pass { from: 0.0.0.0/0 to: 0.0.0.0/0 command: connect bind udpassociate log: connect disconnect error }
EOF
systemctl enable --now danted; open_tcp_port "$PORT"
echo "Socks5: $(public_ip):$PORT  用户: $USERNAME  密码: $PASSWORD"
