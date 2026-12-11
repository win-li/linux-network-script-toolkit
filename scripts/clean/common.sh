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

valid_ipv4(){
  local ip=${1:-} octet
  [[ $ip =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || return 1
  local -a octets=()
  IFS=. read -r -a octets <<<"$ip"
  ((${#octets[@]} == 4)) || return 1
  for octet in "${octets[@]}"; do
    ((10#$octet <= 255)) || return 1
  done
}

is_public_ipv4(){
  valid_ipv4 "${1:-}" || return 1
  local -a octets=()
  IFS=. read -r -a octets <<<"$1"
  local a=$((10#${octets[0]})) b=$((10#${octets[1]})) c=$((10#${octets[2]}))
  ((a > 0 && a < 224 && a != 10 && a != 127)) || return 1
  ((a != 169 || b != 254)) || return 1
  ((a != 172 || b < 16 || b > 31)) || return 1
  ((a != 192 || b != 168)) || return 1
  ((a != 100 || b < 64 || b > 127)) || return 1
  ((a != 192 || b != 0 || c != 2)) || return 1
  ((a != 198 || b != 51 || c != 100)) || return 1
  ((a != 203 || b != 0 || c != 113)) || return 1
}

aliyun_metadata_value(){
  local key=$1 value token url="http://100.100.100.200/latest/meta-data/$1"
  value=$(curl -4fsS --noproxy '*' --connect-timeout 1 --max-time 2 "$url" 2>/dev/null || true)
  if [[ -n $value ]]; then printf '%s' "$value"; return 0; fi
  token=$(curl -4fsS --noproxy '*' --connect-timeout 1 --max-time 2 -X PUT \
    -H 'X-aliyun-ecs-metadata-token-ttl-seconds: 60' \
    http://100.100.100.200/latest/api/token 2>/dev/null || true)
  [[ -n $token ]] || return 1
  curl -4fsS --noproxy '*' --connect-timeout 1 --max-time 2 \
    -H "X-aliyun-ecs-metadata-token: $token" "$url" 2>/dev/null
}

probe_public_ipv4(){
  local local_ip=$1 endpoint detected
  for endpoint in \
    https://api.ipify.org \
    https://checkip.amazonaws.com \
    https://ifconfig.me/ip \
    https://icanhazip.com; do
    detected=$(curl -4fsS --interface "$local_ip" --connect-timeout 3 --max-time 5 "$endpoint" 2>/dev/null | tr -d '[:space:]' || true)
    if is_public_ipv4 "$detected"; then printf '%s' "$detected"; return 0; fi
  done
  return 1
}

public_ip_for_local(){
  local local_ip=$1 metadata_private=$2 metadata_public=$3
  if [[ $local_ip == "$metadata_private" ]] && is_public_ipv4 "$metadata_public"; then
    printf '%s' "$metadata_public"
    return 0
  fi
  probe_public_ipv4 "$local_ip"
}

public_ip(){
  local iface local_ip metadata_private metadata_public
  iface=$(ip -4 route show default | awk 'NR==1{print $5}')
  [[ -n $iface ]] || return 1
  local_ip=$(ip -4 -o addr show dev "$iface" scope global | awk 'NR==1{sub(/\/.*/,"",$4); print $4}')
  [[ -n $local_ip ]] || return 1
  metadata_private=$(aliyun_metadata_value private-ipv4 || true)
  metadata_public=$(aliyun_metadata_value public-ipv4 || true)
  if ! is_public_ipv4 "$metadata_public"; then metadata_public=$(aliyun_metadata_value eipv4 || true); fi
  public_ip_for_local "$local_ip" "$metadata_private" "$metadata_public"
}

load_bindings() {
  local iface=${1:-$(ip -4 route show default | awk 'NR==1{print $5}')}
  [[ -n $iface ]] || die "找不到默认网卡"
  local -a candidates=()
  mapfile -t candidates < <(ip -4 -o addr show dev "$iface" scope global | awk '{sub(/\/.*/,"",$4); print $4}' | awk '!seen[$0]++')
  ((${#candidates[@]} > 0)) || die "网卡 $iface 没有可用的 IPv4 地址"
  LOCAL_IPS=(); PUBLIC_IPS=()
  local metadata_private metadata_public local_ip detected known
  metadata_private=$(aliyun_metadata_value private-ipv4 || true)
  metadata_public=$(aliyun_metadata_value public-ipv4 || true)
  if ! is_public_ipv4 "$metadata_public"; then metadata_public=$(aliyun_metadata_value eipv4 || true); fi
  for local_ip in "${candidates[@]}"; do
    detected=$(public_ip_for_local "$local_ip" "$metadata_private" "$metadata_public" || true)
    if ! is_public_ipv4 "$detected"; then
      echo "跳过：$local_ip 无法通过云元数据或公网检测服务验证公网出口" >&2
      continue
    fi
    known=0
    for public_ip in "${PUBLIC_IPS[@]:-}"; do [[ $public_ip == "$detected" ]] && known=1; done
    if ((known)); then
      echo "跳过：$local_ip 与已有地址共用公网出口 $detected" >&2
      continue
    fi
    LOCAL_IPS+=("$local_ip")
    PUBLIC_IPS+=("$detected")
    ((${#PUBLIC_IPS[@]} == 10)) && break
  done
  BINDING_COUNT=${#PUBLIC_IPS[@]}
  ((BINDING_COUNT > 0)) || die "没有检测到可用的公网出口；请确认实例已分配公网 IPv4，并允许访问云元数据服务或公网 IP 检测服务"
  echo "检测到 $BINDING_COUNT 个独立公网出口，将配置 $BINDING_COUNT 组服务（最多10组）。"
}

write_accounts_header() {
  local file=$1 service=$2
  install -d -m 700 /root/linux-network-toolkit
  printf '# %s connection accounts\n' "$service" >"$file"
  chmod 600 "$file"
}
