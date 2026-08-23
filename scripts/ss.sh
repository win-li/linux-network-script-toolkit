#!/bin/bash
# 弹性多IP Shadowsocks代理搭建脚本（支持Ubuntu/CentOS，支持国内服务器）

set -euo pipefail

GREEN='\033[0;32m'
WHITE='\033[1;37m'
RED='\033[0;31m'
NC='\033[0m'

step=0
total=6

declare -g choice=""
declare -ga ALL_IPS=()
declare -ga SS_PORTS=()
declare -g SS_USER=""

IP_FILE="/root/ip.txt"
LOG_DIR="/var/log/xray"
CONFIG_PATH="/etc/xray/serve.toml"
SERVICE_PATH="/etc/systemd/system/xray.service"
NETWORK_SETUP_SCRIPT="/usr/local/bin/setup-multi-ip.sh"
NETWORK_SERVICE="/etc/systemd/system/multi-ip-setup.service"
XRAY_BIN="/usr/local/bin/xray"
MAX_RETRIES=3
RETRY_INTERVAL=2
INTERFACE="eth0"

PM=""
DISTRO_ID=""

check_sys() {
    if [[ -f /etc/redhat-release ]] || grep -Eqi 'centos|rhel|rocky|alma' /etc/os-release 2>/dev/null; then
        PM="yum"
        DISTRO_ID="rhel"
    elif grep -Eqi 'debian|ubuntu' /etc/os-release 2>/dev/null; then
        PM="apt"
        DISTRO_ID="debian"
    else
        echo -e "${RED}不支持的系统，仅支持 CentOS/RHEL/Ubuntu/Debian${NC}"
        exit 1
    fi
}

check_sys

fix_dns() {
    local need_fix=0
    if ! grep -q '8.8.8.8' /etc/resolv.conf 2>/dev/null; then
        need_fix=1
    fi
    if ! host -W3 www.baidu.com >/dev/null 2>&1 && ! nslookup www.baidu.com >/dev/null 2>&1; then
        need_fix=1
    fi
    if [[ $need_fix -eq 1 ]]; then
        echo -e "${WHITE}🔧 DNS不可用，配置公共DNS...${NC}"
        cp /etc/resolv.conf /etc/resolv.conf.bak."$(date +%Y%m%d%H%M%S)" 2>/dev/null || true
        cat > /etc/resolv.conf <<EOF
nameserver 8.8.8.8
nameserver 114.114.114.114
nameserver 223.5.5.5
nameserver 1.1.1.1
EOF
        echo -e "${WHITE}✔ DNS已配置${NC}"
    fi
}

fix_dns

is_china() {
    local lang="${LANG:-}"
    local tz=$(readlink /etc/localtime 2>/dev/null || echo "")
    if [[ "$lang" =~ zh_CN ]] || [[ "$tz" =~ Shanghai ]] || [[ "$tz" =~ Chongqing ]]; then
        return 0
    fi
    if curl -s --connect-timeout 3 http://ip.sb 2>/dev/null | grep -qE '^(10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.)'; then
        return 0
    fi
    return 1
}

IN_CHINA=0
if is_china; then
    IN_CHINA=1
fi

box_msg() {
    local text="$1"
    local current_step=$((++step))
    local formatted_step="$(printf '%02d' $current_step)/$(printf '%02d' $total)"
    echo -e "\n${GREEN}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE} [${formatted_step}] ${text}${GREEN}"
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}"
}

box_err() {
    local text="$1"
    echo -e "\n${RED}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE} ✘ 错误：${text}${RED}"
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}" >&2
    exit 1
}

box_success() {
    local text="$1"
    echo -e "${GREEN}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE} ✅ ${text}${GREEN}"
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}"
}

run_pkg_silent() {
    local cmd="$1"
    local desc="$2"
    local start_time=$(date +%s)
    echo -e "   ${WHITE}▶ ${desc}...${NC}"
    if $cmd > /tmp/pkg_output.log 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        echo -e "   ${WHITE}✔ ${desc}完成 (耗时 ${duration}s)${NC}"
        return 0
    else
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        echo -e "   ${WHITE}❌ ${desc}失败 (耗时 ${duration}s)${NC}"
        return 1
    fi
}

run_wget_silent() {
    local url="$1"
    local desc="$2"
    local output="$3"
    local start_time=$(date +%s)
    echo -e "   ${WHITE}▶ ${desc}...${NC}"
    if wget --no-check-certificate -q --timeout=30 --tries=3 -O "$output" "$url" > /tmp/wget_output.log 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        echo -e "   ${WHITE}✔ ${desc}完成 (耗时 ${duration}s)${NC}"
        return 0
    elif curl -k -fsSL --connect-timeout 30 --retry 2 -o "$output" "$url" > /tmp/wget_output.log 2>&1; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        echo -e "   ${WHITE}✔ ${desc}完成(curl) (耗时 ${duration}s)${NC}"
        return 0
    else
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        echo -e "   ${WHITE}❌ ${desc}失败 (耗时 ${duration}s)${NC}"
        if [ -s /tmp/wget_output.log ]; then
            echo -e "   ${WHITE}错误日志: $(tail -1 /tmp/wget_output.log)${NC}"
        fi
        return 1
    fi
}

read_with_validation() {
    local prompt="$1"
    local default="$2"
    local pattern="$3"
    local errmsg="$4"
    local timeout=${5:-10}
    local retries=3
    local input
    for ((i=0;i<retries;i++)); do
        read -t "$timeout" -rp "$prompt" input || input=""
        input=$(echo "$input" | tr -d '\r')
        if [ -z "$input" ]; then
            echo "$default"
            return 0
        fi
        if [[ "$input" =~ $pattern ]]; then
            echo "$input"
            return 0
        else
            echo -e "\n   ${WHITE}❗ 输入不合法：${errmsg}${NC}\n"
            timeout=10
        fi
    done
    echo "$default"
}

get_public_ip() {
    local public_ip=""
    local api_servers=(
        "ifconfig.me"
        "api.ipify.org"
        "icanhazip.com"
        "ident.me"
        "4.ipw.cn"
    )
    for api in "${api_servers[@]}"; do
        public_ip=$(curl -s --connect-timeout 5 "$api" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
        if [[ $public_ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
            if [[ ! $public_ip =~ ^10\. ]] && \
               [[ ! $public_ip =~ ^172\.(1[6-9]|2[0-9]|3[0-1])\. ]] && \
               [[ ! $public_ip =~ ^192\.168\. ]] && \
               [[ ! $public_ip =~ ^127\. ]] && \
               [[ ! $public_ip =~ ^169\.254\. ]]; then
                echo "$public_ip"
                return 0
            fi
        fi
        sleep 1
    done
    local LOCAL_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)
    echo "$LOCAL_IP"
}

setup_china_mirror() {
    if [[ $IN_CHINA -ne 1 ]]; then
        return 0
    fi
    echo -e "\n${WHITE}🔧 检测到国内服务器，配置国内镜像源...${NC}"
    if [[ "$PM" == "apt" ]]; then
        local codename=$(lsb_release -sc 2>/dev/null || echo "")
        if [[ -n "$codename" ]] && ! grep -q 'mirrors.aliyun.com' /etc/apt/sources.list 2>/dev/null; then
            echo -e "   ${WHITE}▶ 配置阿里云APT镜像源...${NC}"
            cp /etc/apt/sources.list /etc/apt/sources.list.bak."$(date +%Y%m%d)" 2>/dev/null || true
            cat > /etc/apt/sources.list <<EOF
deb http://mirrors.aliyun.com/ubuntu/ ${codename} main restricted universe multiverse
deb http://mirrors.aliyun.com/ubuntu/ ${codename}-security main restricted universe multiverse
deb http://mirrors.aliyun.com/ubuntu/ ${codename}-updates main restricted universe multiverse
deb http://mirrors.aliyun.com/ubuntu/ ${codename}-backports main restricted universe multiverse
EOF
            echo -e "   ${WHITE}✔ APT镜像源配置完成${NC}"
        fi
    elif [[ "$PM" == "yum" ]]; then
        if grep -q 'CentOS' /etc/redhat-release 2>/dev/null; then
            local ver=$(rpm -E %{rhel} 2>/dev/null || echo "7")
            if [[ "$ver" == "8" ]] || [[ "$ver" == "9" ]]; then
                if ! grep -q 'mirrors.aliyun.com' /etc/yum.repos.d/CentOS-Base.repo 2>/dev/null; then
                    echo -e "   ${WHITE}▶ 配置阿里云YUM镜像源...${NC}"
                    cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak."$(date +%Y%m%d)" 2>/dev/null || true
                    sed -i 's|mirrorlist=|#mirrorlist=|g' /etc/yum.repos.d/CentOS-*.repo 2>/dev/null || true
                    sed -i 's|#baseurl=http://mirror.centos.org|baseurl=http://mirrors.aliyun.com|g' /etc/yum.repos.d/CentOS-*.repo 2>/dev/null || true
                    echo -e "   ${WHITE}✔ YUM镜像源配置完成${NC}"
                fi
            else
                if ! grep -q 'mirrors.aliyun.com' /etc/yum.repos.d/CentOS-Base.repo 2>/dev/null; then
                    echo -e "   ${WHITE}▶ 配置阿里云YUM镜像源...${NC}"
                    cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak."$(date +%Y%m%d)" 2>/dev/null || true
                    curl -s -o /etc/yum.repos.d/CentOS-Base.repo "https://mirrors.aliyun.com/repo/Centos-${ver}.repo" 2>/dev/null || true
                    echo -e "   ${WHITE}✔ YUM镜像源配置完成${NC}"
                fi
            fi
        fi
    fi
}

install_base_deps() {
    if [[ "$PM" == "apt" ]]; then
        run_pkg_silent "apt update -y" "更新软件包列表"
        run_pkg_silent "apt install -y wget curl unzip net-tools iproute2" "安装基础依赖"
    elif [[ "$PM" == "yum" ]]; then
        run_pkg_silent "yum install -y epel-release" "安装EPEL源" || true
        run_pkg_silent "yum install -y wget curl unzip net-tools iproute" "安装基础依赖"
    fi
}

generate_credentials() {
    local user=$(cat /dev/urandom 2>/dev/null | tr -dc 'a-zA-Z' | fold -w 8 | head -n 1 | tr -d '\n\r' || echo "user$(date +%s | cut -c1-4)")
    user=$(echo "$user" | cut -c1-8)
    echo "$user"
}

create_network_setup_script() {
    echo -e "   ${WHITE}▶ 创建网络配置脚本...${NC}"
    sudo cat > "$NETWORK_SETUP_SCRIPT" << 'NETEOF'
#!/bin/bash
set -e
LOG_FILE="/var/log/multi-ip-setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1
INTERFACE="eth0"
IP_FILE="/root/ip.txt"
NETMASK="255.255.255.0"

MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)

ALL_IPS=("$MAIN_IP")
if [ -f "$IP_FILE" ]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=$(echo "$line" | tr -d '\r\n' | xargs)
        if [ -n "$line" ] && [ "$line" != "$MAIN_IP" ]; then
            ALL_IPS+=("$line")
        fi
    done < "$IP_FILE"
fi

sub_idx=1
for ip in "${ALL_IPS[@]}"; do
    if [ "$ip" = "$MAIN_IP" ]; then
        continue
    fi
    if ! ip addr show "$INTERFACE" 2>/dev/null | grep -q "$ip"; then
        ifconfig "$INTERFACE:$sub_idx" "$ip" netmask "$NETMASK" up 2>/dev/null || \
        ip addr add "$ip/24" dev "$INTERFACE" 2>/dev/null || true
    fi
    sub_idx=$((sub_idx + 1))
done

echo "$(date): IP配置完成"
echo "$(date): 当前网络配置:"
ip addr show "$INTERFACE" 2>/dev/null | grep "inet " || echo "  无IP配置"
NETEOF
    sudo chmod +x "$NETWORK_SETUP_SCRIPT"
    sudo chown root:root "$NETWORK_SETUP_SCRIPT"
    echo -e "   ${WHITE}✔ 网络配置脚本创建完成${NC}"
}

create_network_service() {
    echo -e "   ${WHITE}▶ 创建网络配置服务...${NC}"
    sudo cat > "$NETWORK_SERVICE" << EOF
[Unit]
Description=Multi-IP Network Setup
Wants=network-online.target
After=network-online.target systemd-networkd-wait-online.service
Before=xray.service

[Service]
Type=oneshot
ExecStart=$NETWORK_SETUP_SCRIPT
RemainAfterExit=yes
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    sudo systemctl daemon-reload
    echo -e "   ${WHITE}✔ 网络配置服务创建完成${NC}"
}

network_config() {
    box_msg "开始进行网络配置..."

    if [ ! -f "$IP_FILE" ]; then
        echo -e "   ${WHITE}⚠ IP信息文件 '$IP_FILE' 不存在，自动生成...${NC}"
        local MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)
        local Aduan=$(echo "$MAIN_IP" | cut -d'.' -f1)
        local Bduan=$(echo "$MAIN_IP" | cut -d'.' -f2)
        local Cduan=$(echo "$MAIN_IP" | cut -d'.' -f3)
        local existing_ips=($(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}'))
        local found_count=0
        for n in $(seq 11 20); do
            local sub_ip="${Aduan}.${Bduan}.${Cduan}.${n}"
            local skip=0
            for item in "${existing_ips[@]}"; do
                if [[ "$item" == "$sub_ip" ]]; then
                    skip=1
                    break
                fi
            done
            if [[ $skip -eq 0 ]]; then
                ifconfig "$INTERFACE:$n" "$sub_ip" netmask 255.255.255.0 up 2>/dev/null || true
                local test_ip=$(curl -s --connect-timeout 5 --interface "$sub_ip" https://ifconfig.me/ip 2>/dev/null | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
                if [ -z "$test_ip" ]; then
                    test_ip=$(curl -s --connect-timeout 5 --interface "$sub_ip" https://api.ipify.org 2>/dev/null | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
                fi
                if [ -z "$test_ip" ]; then
                    test_ip=$(curl -s --connect-timeout 5 --interface "$sub_ip" https://icanhazip.com 2>/dev/null | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
                fi
                if [ -z "$test_ip" ]; then
                    test_ip=$(curl -s --connect-timeout 5 --interface "$sub_ip" https://checkip.amazonaws.com 2>/dev/null | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
                fi
                if [ -z "$test_ip" ]; then
                    ifconfig "$INTERFACE:$n" down 2>/dev/null || true
                else
                    found_count=$((found_count + 1))
                fi
            fi
        done
        ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' > "$IP_FILE"
        echo -e "   ${WHITE}✔ 已探测并写入 ${found_count} 个可用虚拟IP${NC}"
    else
        local MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)
        if [ -s "$IP_FILE" ]; then
            sed -i "1i\\$MAIN_IP" "$IP_FILE"
        else
            echo "$MAIN_IP" > "$IP_FILE"
        fi
        awk '!seen[$0]++' "$IP_FILE" > /tmp/ip_temp.txt && mv /tmp/ip_temp.txt "$IP_FILE"
    fi

    dos2unix "$IP_FILE" 2>/dev/null || true

    local MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)
    echo "  主IP: $MAIN_IP"

    echo -e "\n📖 读取IP列表文件..."
    ALL_IPS=()
    ALL_IPS+=("$MAIN_IP")
    mapfile -t lines < "$IP_FILE"
    for line in "${lines[@]}"; do
        cleaned_line=$(echo "$line" | tr -d '\r' | xargs)
        if [ -n "$cleaned_line" ] && [ "$cleaned_line" != "$MAIN_IP" ]; then
            ALL_IPS+=("$cleaned_line")
        fi
    done

    local -a TMP=()
    for ip in "${ALL_IPS[@]}"; do
        local found=0
        for t in "${TMP[@]}"; do [ "$t" = "$ip" ] && found=1 && break; done
        [ $found -eq 0 ] && TMP+=("$ip")
    done
    ALL_IPS=("${TMP[@]}")

    if [ ${#ALL_IPS[@]} -eq 0 ]; then
        box_err "未找到有效的IP地址"
    fi
    echo "✔ 共 ${#ALL_IPS[@]} 个IP地址: ${ALL_IPS[*]}"

    echo -e "\n🌐 配置多IP网络 >>> "

    local MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)
    local GATEWAY=$(ip route show default | awk '/default/ {print $3}' 2>/dev/null)
    local NETMASK="255.255.255.0"

    local sub_idx=1
    for ip in "${ALL_IPS[@]}"; do
        cleaned_ip=$(echo "$ip" | tr -d '\r' | xargs)
        if [ "$cleaned_ip" = "$MAIN_IP" ]; then
            echo "  主IP: $cleaned_ip (已存在)"
            continue
        fi
        if ! ip addr show "$INTERFACE" 2>/dev/null | grep -q "$cleaned_ip"; then
            echo "  创建子接口 $INTERFACE:$sub_idx -> $cleaned_ip"
            ifconfig "$INTERFACE:$sub_idx" "$cleaned_ip" netmask "$NETMASK" up 2>/dev/null || \
            sudo ip addr add "$cleaned_ip/24" dev "$INTERFACE" 2>/dev/null || true
        else
            echo "  已存在: $cleaned_ip"
        fi
        sub_idx=$((sub_idx + 1))
    done
    echo "  ✔ IP配置完成"

    echo "  验证配置的IP是否生效..."
    ip_count=0
    for ip in "${ALL_IPS[@]}"; do
        cleaned_ip=$(echo "$ip" | tr -d '\r' | xargs)
        if ip addr show "$INTERFACE" | grep -q "$cleaned_ip"; then
            ip_count=$((ip_count + 1))
        fi
    done
    if [ $ip_count -eq ${#ALL_IPS[@]} ]; then
        echo "  ✔ 所有IP（共$ip_count个）均配置生效"
    else
        echo "  ⚠ 仅$ip_count个IP生效，部分IP配置失败"
    fi

    setup_policy_routing
}

setup_policy_routing() {
    echo -e "\n  🔧 配置策略路由（使每个IP独立出网）..."

    echo "  开启IP转发并关闭rp_filter..."
    cp -pf /etc/sysctl.conf /etc/sysctl.conf.bak 2>/dev/null || true
    sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
    for each in $(ls /proc/sys/net/ipv4/conf/ 2>/dev/null); do
        sysctl -w net.ipv4.conf.${each}.rp_filter=0 >/dev/null 2>&1 || true
        sysctl -w net.ipv4.conf.${each}.accept_source_route=0 >/dev/null 2>&1 || true
        sysctl -w net.ipv4.conf.${each}.accept_redirects=0 >/dev/null 2>&1 || true
        sysctl -w net.ipv4.conf.${each}.send_redirects=0 >/dev/null 2>&1 || true
    done
    if ! grep -q 'net.ipv4.ip_forward=1' /etc/sysctl.conf 2>/dev/null; then
        echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
    fi
    for each in $(ls /proc/sys/net/ipv4/conf/ 2>/dev/null); do
        grep -q "net.ipv4.conf.${each}.rp_filter=0" /etc/sysctl.conf 2>/dev/null || \
            echo "net.ipv4.conf.${each}.rp_filter=0" >> /etc/sysctl.conf
    done
    sysctl -p >/dev/null 2>&1 || true
    echo "  ✔ IP转发和rp_filter配置完成"

    local GATEWAY=$(ip route show default | awk '/default/ {print $3}' 2>/dev/null)
    if [ -z "$GATEWAY" ]; then
        echo "  ⚠ 无法获取网关，跳过策略路由"
        return
    fi

    mkdir -p /etc/iproute2
    for i in "${!ALL_IPS[@]}"; do
        local inner_ip="${ALL_IPS[$i]}"
        inner_ip=$(echo "$inner_ip" | tr -d '\r' | xargs)
        local table_id=$((200 + i))
        local table_name="ss_ip${i}"

        if ! grep -q "$table_name" /etc/iproute2/rt_tables 2>/dev/null; then
            echo "$table_id $table_name" >> /etc/iproute2/rt_tables
        fi

        if ! ip rule show 2>/dev/null | grep -q "from $inner_ip"; then
            ip rule add from "$inner_ip" table "$table_id" 2>/dev/null || true
        fi

        if ! ip route show table "$table_id" 2>/dev/null | grep -q "default"; then
            ip route add default via "$GATEWAY" dev "$INTERFACE" table "$table_id" 2>/dev/null || true
        fi

        echo "  ✔ 策略路由: $inner_ip -> table $table_id -> $GATEWAY"
    done

    sleep 2
    echo "  验证策略路由..."
    for i in "${!ALL_IPS[@]}"; do
        local inner_ip="${ALL_IPS[$i]}"
        inner_ip=$(echo "$inner_ip" | tr -d '\r' | xargs)
        local table_id=$((200 + i))
        if ! ip rule show 2>/dev/null | grep -q "from $inner_ip"; then
            echo "  ⚠ 规则丢失，重新添加: $inner_ip -> table $table_id"
            ip rule add from "$inner_ip" table "$table_id" 2>/dev/null || true
        fi
        if ! ip route show table "$table_id" 2>/dev/null | grep -q "default"; then
            echo "  ⚠ 路由丢失，重新添加: table $table_id -> $GATEWAY"
            ip route add default via "$GATEWAY" dev "$INTERFACE" table "$table_id" 2>/dev/null || true
        fi
    done
    echo "  ✔ 策略路由验证完成"

    cat > /usr/local/bin/ss-policy-routes.sh << 'ROUTEOF'
#!/bin/bash
INTERFACE="eth0"
IP_FILE="/root/ip.txt"
GATEWAY=$(ip route show default | awk '/default/ {print $3}' 2>/dev/null)
[ -z "$GATEWAY" ] && exit 1

MAIN_IP=$(ip -4 addr show "$INTERFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)

ALL_IPS=("$MAIN_IP")
if [ -f "$IP_FILE" ]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=$(echo "$line" | tr -d '\r\n' | xargs)
        if [ -n "$line" ] && [ "$line" != "$MAIN_IP" ]; then
            ALL_IPS+=("$line")
        fi
    done < "$IP_FILE"
fi

for i in "${!ALL_IPS[@]}"; do
    local_ip="${ALL_IPS[$i]}"
    table_id=$((200 + i))
    table_name="ss_ip${i}"
    if ! grep -q "$table_name" /etc/iproute2/rt_tables 2>/dev/null; then
        echo "$table_id $table_name" >> /etc/iproute2/rt_tables
    fi
    ip rule add from "$local_ip" table "$table_id" 2>/dev/null || true
    ip route add default via "$GATEWAY" dev "$INTERFACE" table "$table_id" 2>/dev/null || true
done
ROUTEOF
    chmod +x /usr/local/bin/ss-policy-routes.sh
    echo "  ✔ 策略路由配置完成"
}

check_reachable_ips() {
    echo -e "\n  🔍 检测可联网IP..."
    local UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"
    local -a test_apis=("http://www.9i0.cn/1.php" "https://www.bt.cn/api/getipaddress" "4.ipw.cn" "ifconfig.me")

    local -a REACHABLE_IPS=()
    for ip in "${ALL_IPS[@]}"; do
        local clean_ip=$(echo "$ip" | tr -d '\r' | xargs)
        local reachable=0
        for attempt in 1 2 3; do
            for api in "${test_apis[@]}"; do
                local result=$(curl -s --connect-timeout 8 --interface "$clean_ip" -A "$UA" "$api" 2>/dev/null || true)
                local test_ip=$(echo "$result" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
                if [[ -n "$test_ip" ]]; then
                    reachable=1
                    break 2
                fi
            done
            sleep 2
        done
        if [[ $reachable -eq 1 ]]; then
            REACHABLE_IPS+=("$clean_ip")
            echo "  ✔ $clean_ip 可联网"
        else
            echo "  ✘ $clean_ip 不可联网，跳过"
        fi
    done

    if [ ${#REACHABLE_IPS[@]} -eq 0 ]; then
        box_err "没有可联网的IP，请检查策略路由和网络配置"
    fi

    if [ ${#REACHABLE_IPS[@]} -lt ${#ALL_IPS[@]} ]; then
        echo "  ⚠ 原${#ALL_IPS[@]}个IP中仅${#REACHABLE_IPS[@]}个可联网"
    fi
    ALL_IPS=("${REACHABLE_IPS[@]}")
    echo "  ✔ 可用IP共 ${#ALL_IPS[@]} 个"
}

install_xray() {
    box_msg "下载并安装Xray核心文件..."

    if sudo systemctl is-active --quiet xray; then
        echo "⚠ 检测到 Xray 服务正在运行，执行停止操作..."
        sudo systemctl stop xray 2>/dev/null || true
    fi

    if [[ "$PM" == "apt" ]]; then
        run_pkg_silent "apt install -y unzip" "安装unzip解压工具"
    elif [[ "$PM" == "yum" ]]; then
        run_pkg_silent "yum install -y unzip" "安装unzip解压工具"
    fi

    local XRAY_ZIP="/tmp/Xray-linux-64.zip"
    local CUSTOM_URL="https://www.yeexun.net/load/Xray-linux-64.zip"
    local GH_URL="https://github.com/XTLS/Xray-core/releases/download/v1.5.3/Xray-linux-64.zip"
    local -a MIRROR_URLS=(
        "${CUSTOM_URL}"
        "https://ghfast.top/${GH_URL}"
        "https://mirror.ghproxy.com/${GH_URL}"
        "https://gh-proxy.com/${GH_URL}"
        "https://gh.ddlc.top/${GH_URL}"
        "https://hub.cmoko.com/${GH_URL}"
    )

    local download_ok=0

    for m_url in "${MIRROR_URLS[@]}"; do
        echo -e "   ${WHITE}▶ 尝试: $m_url ...${NC}"
        if run_wget_silent "$m_url" "下载 Xray" "$XRAY_ZIP"; then
            if [ -f "$XRAY_ZIP" ] && [ -s "$XRAY_ZIP" ]; then
                download_ok=1
                break
            fi
        fi
        rm -f "$XRAY_ZIP" 2>/dev/null
    done

    if [[ $download_ok -eq 0 ]]; then
        if run_wget_silent "$GH_URL" "下载 Xray (GitHub直连)" "$XRAY_ZIP"; then
            if [ -f "$XRAY_ZIP" ] && [ -s "$XRAY_ZIP" ]; then
                download_ok=1
            fi
        fi
    fi

    if [[ $download_ok -eq 0 ]]; then
        box_err "Xray下载失败，所有地址均不可用，请检查网络"
    fi

    echo -e "   ${WHITE}▶ 解压 Xray 核心文件...${NC}"
    unzip -q -o "$XRAY_ZIP" xray -d /usr/local/bin/ > /dev/null 2>&1
    rm -f "$XRAY_ZIP"
    chmod +x "$XRAY_BIN"
    echo -e "   ${WHITE}✔ Xray安装完成${NC}"
}

install_shadowsocks_proxy() {
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${WHITE}      开始安装 Shadowsocks 代理 ${NC}"
    echo -e "${GREEN}========================================${NC}\n"

    SS_USER=$(generate_credentials)
    step=0
    total=6

    setup_china_mirror
    install_base_deps

    if [ ${#ALL_IPS[@]} -eq 0 ]; then
        network_config
    fi

    check_reachable_ips

    create_network_setup_script
    create_network_service

    install_xray

    box_msg "配置Shadowsocks账号和密码..."
    echo -e "\n 配置Shadowsocks代理参数（10秒内不输入则用默认值）"
    SS_USER=$(read_with_validation "请输入SS统一密码(8位纯字母，默认：$SS_USER)：" "$SS_USER" '^[a-zA-Z]{8}$' "必须是8位纯字母")
    echo -e "\n✔ 代理参数确认：加密=aes-256-gcm，端口为每个IP随机生成，统一密码:$SS_USER"

    box_msg "生成Shadowsocks代理配置文件..."

    echo -e " 生成代理配置文件（包含所有IP）..."
    sudo mkdir -p "$LOG_DIR" /etc/xray
    sudo tee "$CONFIG_PATH" > /dev/null 2>&1 << EOF
# Xray 多IP Shadowsocks 代理配置

[log]
loglevel = "info"
access = "$LOG_DIR/access.log"
error = "$LOG_DIR/error.log"

[routing]
EOF

    echo "  正在生成路由规则..."
    for inner_ip in "${ALL_IPS[@]}"; do
        tag=$(echo "$inner_ip" | awk -F '.' '{print $4}' | tr -d '\r')
        sudo tee -a "$CONFIG_PATH" > /dev/null 2>&1 << EOF
  [[routing.rules]]
  type = "field"
  inboundTag = "ip-$tag"
  outboundTag = "ip-$tag"

EOF
    done

    SS_PORTS=()

    for i in "${!ALL_IPS[@]}"; do
        inner_ip="${ALL_IPS[$i]}"
        tag=$(echo "$inner_ip" | awk -F '.' '{print $4}' | tr -d '\r')

        local rand_port=$((RANDOM % 50000 + 10000))

        SS_PORTS+=("$rand_port")

        sudo tee -a "$CONFIG_PATH" > /dev/null 2>&1 << EOF
[[inbounds]]
listen = "$inner_ip"
port = $rand_port
protocol = "shadowsocks"
tag = "ip-$tag"
[inbounds.settings]
method = "aes-256-gcm"
password = "$SS_USER"
network = "tcp,udp"

[[outbounds]]
sendThrough = "$inner_ip"
protocol = "freedom"
tag = "ip-$tag"

EOF
    done

    sudo chmod 644 "$CONFIG_PATH"
    sudo chown root:root "$CONFIG_PATH"

    echo -e "\n 配置代理系统服务..."
    sudo tee "$SERVICE_PATH" > /dev/null 2>&1 << EOF
[Unit]
Description=Xray Service (Multi-IP Shadowsocks Proxy)
Wants=network-online.target multi-ip-setup.service
After=network-online.target systemd-networkd-wait-online.service multi-ip-setup.service
Requires=multi-ip-setup.service

[Service]
Type=simple
ExecStart=/usr/local/bin/xray run -c /etc/xray/serve.toml
Restart=always
RestartSec=5
User=root
LimitNOFILE=65535
ExecStartPre=/bin/sleep 3

[Install]
WantedBy=multi-user.target
EOF

    sudo systemctl daemon-reload
    echo "✔ 代理服务文件配置完成"

    echo -e " 启动网络配置服务..."
    sudo systemctl enable multi-ip-setup.service > /dev/null 2>&1
    echo -e " 执行网络配置..."
    sudo bash "$NETWORK_SETUP_SCRIPT"

    if sudo systemctl is-enabled multi-ip-setup.service >/dev/null 2>&1; then
        echo "✔ 网络配置服务已启用"
    else
        echo "⚠ 网络配置服务启用失败"
    fi

    sudo systemctl stop xray > /dev/null 2>&1
    sudo systemctl start xray
    sleep 3
    if sudo systemctl is-active --quiet xray; then
        sudo systemctl enable xray > /dev/null 2>&1
        echo "✔ 代理服务启动成功"
    else
        echo "❌ 代理服务启动失败，最近10条错误日志："
        sudo journalctl -u xray -n 10 --no-pager
        return 1
    fi

    return 0
}

show_installation_summary() {
    echo -e "\n${GREEN}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE}                   安装完成汇总${GREEN}"
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}"

    echo "========================================"
    echo "Shadowsocks 代理配置信息"
    echo "========================================"
    >/root/shadowsocks.txt

    for i in "${!ALL_IPS[@]}"; do
        inner_ip="${ALL_IPS[$i]}"
        local ss_port="${SS_PORTS[$i]}"

        public_ip=""

        local UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"
        local -a ip_apis=("http://www.9i0.cn/1.php" "4.ipw.cn" "ifconfig.me" "icanhazip.com" "https://www.bt.cn/api/getipaddress")

        for api in "${ip_apis[@]}"; do
            public_ip=$(curl -s --connect-timeout 5 --interface "$inner_ip" -A "$UA" "$api" 2>/dev/null || true)
            public_ip=$(echo "$public_ip" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
            if [[ -n "$public_ip" ]] && [[ ! "$public_ip" =~ ^(10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.|127\.|169\.254\.) ]]; then
                break
            fi
            public_ip=""
        done

        if [[ -z "$public_ip" ]]; then
            local -a meta_urls=(
                "http://169.254.169.254/latest/meta-data/public-ipv4"
                "http://100.100.100.200/latest/meta-data/eipv4"
                "http://100.100.100.200/latest/meta-data/public-ipv4"
                "http://metadata.tencentyun.com/latest/meta-data/public-ipv4"
            )
            for m_url in "${meta_urls[@]}"; do
                local tmp_ip=$(curl -s --connect-timeout 3 "$m_url" 2>/dev/null || true)
                tmp_ip=$(echo "$tmp_ip" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
                if [[ -n "$tmp_ip" ]] && [[ ! "$tmp_ip" =~ ^(10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.|127\.|169\.254\.) ]]; then
                    public_ip="$tmp_ip"
                    break
                fi
            done
        fi

        if [[ -z "$public_ip" ]]; then
            for api in "${ip_apis[@]}"; do
                public_ip=$(curl -s --connect-timeout 5 -A "$UA" "$api" 2>/dev/null || true)
                public_ip=$(echo "$public_ip" | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
                if [[ -n "$public_ip" ]] && [[ ! "$public_ip" =~ ^(10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.|127\.|169\.254\.) ]]; then
                    break
                fi
                public_ip=""
            done
        fi

        if [ -n "$public_ip" ] && [[ "$public_ip" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
            local method="aes-256-gcm"
            local userinfo="${method}:${SS_USER}"
            local userinfo_base64=$(echo -n "$userinfo" | base64 -w 0 2>/dev/null || echo -n "$userinfo" | base64)
            local ss_link="ss://${userinfo_base64}@${public_ip}:${ss_port}"

            echo "${public_ip}:${ss_port} (aes-256-gcm) 密码:${SS_USER}"
            echo "节点分享链接: ${ss_link}"
            echo ""
            echo "${public_ip}:${ss_port} (aes-256-gcm) 密码:${SS_USER}" >> /root/shadowsocks.txt
            echo "节点分享链接: ${ss_link}" >> /root/shadowsocks.txt
            echo "" >> /root/shadowsocks.txt
        else
            echo "获取失败: $inner_ip"
            echo "获取失败: $inner_ip" >> /root/shadowsocks.txt
        fi
    done
    echo "========================================"

    echo -e "\n${GREEN}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE}                    重启说明${GREEN}"
    echo -e "│${WHITE}  已创建自动网络配置服务，服务器重启后:${GREEN}"
    echo -e "│${WHITE}  1. 系统会先配置所有IP地址${GREEN}"
    echo -e "│${WHITE}  2. 然后自动启动代理服务${GREEN}"
    echo -e "│${WHITE}  3. 无需手动干预${GREEN}"
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}"

    box_success "所有配置流程已完成！"
}

main() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}请使用root权限运行此脚本${NC}"
        exit 1
    fi

    local sys_name="Ubuntu/Debian"
    if [[ "$DISTRO_ID" == "rhel" ]]; then
        sys_name="CentOS/RHEL"
    fi

    echo -e "${GREEN}┌──────────────────────────────────────────────────────────────┐"
    echo -e "│${WHITE}           Shadowsocks多IP代理安装脚本${GREEN}"
    echo -e "│${WHITE}           系统: ${sys_name}${GREEN}"
    if [[ $IN_CHINA -eq 1 ]]; then
        echo -e "│${WHITE}           模式: 国内服务器（已启用镜像加速）${GREEN}"
    else
        echo -e "│${WHITE}           模式: 海外服务器${GREEN}"
    fi
    echo -e "└──────────────────────────────────────────────────────────────┘${NC}"

    install_shadowsocks_proxy
    show_installation_summary
}

main "$@"
