#!/usr/bin/env bash
set -Eeuo pipefail
BASE_URL="https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com"
source /dev/stdin <<<"$(curl -fLsS "$BASE_URL/scripts/clean/common.sh")"
require_root; detect_os
if [[ ${AUTO_MODE:-0} == 1 ]]; then PORT=1080; else prompt_value PORT "统一端口" 1080; fi
valid_port "$PORT" || die "端口无效"
install_packages dante-server curl; load_bindings
install -d -m 700 /etc/linux-network-toolkit/danted
PASSWORDS=()
for ((i=1; i<=BINDING_COUNT; i++)); do
  user="proxy$i"; pass=$(random_password); PASSWORDS[$((i-1))]=$pass
  id "$user" >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin "$user"
  echo "$user:$pass" | chpasswd
  cat >"/etc/linux-network-toolkit/danted/$i.conf" <<EOF
logoutput: syslog
internal: ${LOCAL_IPS[$((i-1))]} port = $PORT
external: ${LOCAL_IPS[$((i-1))]}
socksmethod: username
clientmethod: none
user.privileged: root
user.notprivileged: nobody
client pass { from: 0.0.0.0/0 to: 0.0.0.0/0 }
socks pass { from: 0.0.0.0/0 to: 0.0.0.0/0 command: connect bind udpassociate }
EOF
done
binary=$(command -v danted || command -v sockd); [[ -n $binary ]] || die "找不到 Dante 程序"
cat >/etc/systemd/system/danted-multi@.service <<EOF
[Unit]
Description=Dante SOCKS instance %i
After=network-online.target
[Service]
ExecStart=$binary -f /etc/linux-network-toolkit/danted/%i.conf
Restart=on-failure
[Install]
WantedBy=multi-user.target
EOF
systemctl disable --now danted 2>/dev/null || true; systemctl daemon-reload
for ((i=1; i<=BINDING_COUNT; i++)); do systemctl enable --now "danted-multi@$i"; done
open_tcp_port "$PORT"
accounts=/root/linux-network-toolkit/socks5.txt; write_accounts_header "$accounts" SOCKS5
for ((i=0; i<BINDING_COUNT; i++)); do printf '%s/%s/proxy%s/%s\n' "${PUBLIC_IPS[$i]}" "$PORT" "$((i+1))" "${PASSWORDS[$i]}" | tee -a "$accounts"; done
echo "$BINDING_COUNT 组 Socks5 账号已保存到 $accounts"
