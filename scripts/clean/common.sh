#!/usr/bin/env bash
set -Eeuo pipefail
require_root(){ [[ ${EUID:-$(id -u)} -eq 0 ]] || { echo "请使用 root 运行。"; exit 1; }; }
have(){ command -v "$1" >/dev/null 2>&1; }
die(){ echo "错误: $*" >&2; exit 1; }
detect_os(){
  [[ -r /etc/os-release ]] || die "无法识别操作系统"; . /etc/os-release
  case "${ID:-} ${ID_LIKE:-}" in *debian*|*ubuntu*) PKG_FAMILY=deb;; *rhel*|*fedora*|*centos*|*rocky*|*almalinux*) PKG_FAMILY=rpm;; *) die "暂不支持: ${ID:-unknown}";; esac
}
install_packages(){ if [[ $PKG_FAMILY == deb ]]; then export DEBIAN_FRONTEND=noninteractive; apt-get update; apt-get install -y "$@"; elif have dnf; then dnf install -y "$@"; else yum install -y "$@"; fi; }
prompt_value(){ local var=$1 label=$2 default=${3:-} secret=${4:-false} value; if [[ $secret == true ]]; then read -r -s -p "$label${default:+ [$default]}: " value; echo; else read -r -p "$label${default:+ [$default]}: " value; fi; printf -v "$var" '%s' "${value:-$default}"; }
valid_port(){ [[ $1 =~ ^[0-9]+$ ]] && ((1 <= $1 && $1 <= 65535)); }
valid_name(){ [[ $1 =~ ^[A-Za-z0-9_.-]{1,64}$ ]]; }
random_password(){ local p; set +o pipefail; p=$(LC_ALL=C tr -dc A-Za-z0-9 </dev/urandom | head -c 20); set -o pipefail; printf '%s' "$p"; }
open_tcp_port(){ local p=$1; if have ufw && ufw status | grep -q '^Status: active'; then ufw allow "$p/tcp"; fi; if have firewall-cmd && firewall-cmd --state >/dev/null 2>&1; then firewall-cmd --permanent --add-port="$p/tcp"; firewall-cmd --reload; fi; }
public_ip(){ curl -4fsS --connect-timeout 5 https://api.ipify.org 2>/dev/null || hostname -I | awk '{print $1}'; }

load_bindings() {
  local iface=${1:-$(ip -4 route show default | awk 'NR==1{print $5}')}
  [[ -n $iface ]] || die "找不到默认网卡"
  mapfile -t LOCAL_IPS < <(ip -4 -o addr show dev "$iface" scope global | awk '{sub(/\/.*/,"",$4); print $4}' | awk '!seen[$0]++' | head -n 10)
  ((${#LOCAL_IPS[@]} == 10)) || die "需要10个已绑定到 $iface 的 IPv4 地址，当前仅发现 ${#LOCAL_IPS[@]} 个。请先用菜单8/9配置，并确认云平台路由。"
  PUBLIC_IPS=()
  local local_ip detected
  for local_ip in "${LOCAL_IPS[@]}"; do
    detected=$(curl -4fsS --interface "$local_ip" --connect-timeout 6 https://api.ipify.org 2>/dev/null || true)
    [[ $detected =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || die "地址 $local_ip 无法验证公网出口"
    PUBLIC_IPS+=("$detected")
  done
  local unique
  unique=$(printf '%s\n' "${PUBLIC_IPS[@]}" | sort -u | wc -l | tr -d ' ')
  ((unique == 10)) || die "10个本地地址没有映射成10个不同公网出口（仅检测到 $unique 个）"
}

write_accounts_header() {
  local file=$1 service=$2
  install -d -m 700 /root/linux-network-toolkit
  printf '# %s connection accounts\n' "$service" >"$file"
  chmod 600 "$file"
}
