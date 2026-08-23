#!/bin/bash

#check system
source /etc/os-release
system(){
    if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
        sysA=$(more /etc/redhat-release | awk '{print $1$4}' |cut -c1-9)
              if [ "$sysA" != "CentOS7.6" ] ; then
                  if [ "$sysA" != "CentOS8.2" ] ; then
             		echo "请将云服务器的系统版本切换成CentOS 7.6 或者 Ubuntu 22.04 再尝试运行代码。"
              		exit 1
                  fi
              fi
        INS="yum"
    elif [[ "${ID}" == "debian" && ${VERSION_ID} -ge 8 ]];then
        INS="apt"
        mkdir -p /etc/rc.d/init.d
    elif [[ "${ID}" == "ubuntu" && `echo "${VERSION_ID}" | cut -d '.' -f1` -ge 18 ]];then
        INS="apt"
        mkdir -p /etc/rc.d/init.d
    else
        echo -e "${Red}目前仅支持Centos 7+，Debian 9+，Ubuntu 18+系统，安装退出${Font} "
        exit 1
    fi
}
system

quickhttp(){
ping1=$(ping -c 1 www.bt.cn | grep "time=" | awk '{print $7}' | cut -f2 -d=)
ping2=$(ping -c 1 ipv4.icanhazip.com | grep "time=" | awk '{print $7}' | cut -f2 -d=)
ping3=$(ping -c 1 ifconfig.me | grep "time=" | awk '{print $7}' | cut -f2 -d=)
if [ -n "$ping1" ]; then
num1=$ping1
else
num1=500
fi
if [ -n "$ping2" ]; then
num2=$ping2
else
num2=600
fi
if [ -n "$ping3" ]; then
num3=$ping3
else
num3=700
fi
if (( $(echo "$num1 < $num2" | bc -l) )); then
    if (( $(echo "$num1 < $num3" | bc -l) )); then
            min="num1"
        Ahttp=https://www.bt.cn/api/getipaddress
        if (( $(echo "$num2 < $num3" | bc -l) )); then
            mid="num2"
	Bhttp=ipv4.icanhazip.com
            max="num3"
	Chttp=https://ifconfig.me/ip
        else
            mid="num3"
	Bhttp=https://ifconfig.me/ip
            max="num2"
	Chttp=ipv4.icanhazip.com
        fi
    else
        min="num3"
	Ahttp=https://ifconfig.me/ip
        mid="num1"
	Bhttp=https://www.bt.cn/api/getipaddress
        max="num2"
	Chttp=ipv4.icanhazip.com
    fi
else
    if (( $(echo "$num2 < $num3" | bc -l) )); then
        min="num2"
	Ahttp=ipv4.icanhazip.com
        if (( $(echo "$num1 < $num3" | bc -l) )); then
            mid="num1"
	Bhttp=https://www.bt.cn/api/getipaddress
            max="num3"
	Chttp=https://ifconfig.me/ip
        else
            mid="num3"
	Bhttp=https://ifconfig.me/ip
            max="num1"
	Chttp=https://www.bt.cn/api/getipaddress
        fi
    else
        min="num3"
	Ahttp=https://ifconfig.me/ip
        mid="num2"
	Bhttp=ipv4.icanhazip.com
        max="num1"
	Chttp=https://www.bt.cn/api/getipaddress
    fi
fi
}

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

if [ -e /etc/motd ] ; then
	if grep -q "Huawei" /etc/motd ; then
                	begin1=11
                	begin2=12
	elif grep -q "Alibaba" /etc/motd ; then
			touch ip.txt
	elif [ "$(dmidecode -s system-Manufacturer | awk '{print $1}')" == "Tencent" ] ;then
			touch ip.txt
	elif [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "OpenStack" ] ;then
                	begin1=11
                	begin2=19
	elif [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "GoStack" ] ; then
                	begin1=11
                	begin2=19
	elif [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "Gostack" ] ; then
                	begin1=11
                	begin2=19
	else
			touch ip.txt
	fi
else
	if  [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "OpenStack" ] ; then
                	begin1=11
                	begin2=19
	elif [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "GoStack" ] ; then
                	begin1=11
                	begin2=19
	elif [ "$(dmidecode -t 1 | grep 'Product Name:'|   awk '{print $3}')" == "Gostack" ] ; then
                	begin1=11
                	begin2=19
	else
			touch ip.txt
	fi
fi

adsyx=$(wget -qO - http://www.yeexun.net/txtad/adsyx.txt)
if [ "$adsyx" != "" ]; then
echo -e "-----------------------------------------------------------------------------"
echo -e "${Green_font_prefix}$adsyx${Font_color_suffix}"
echo -e "-----------------------------------------------------------------------------"
fi

open=$(wget -qO - https://ty01.obs.cn-east-3.myhuaweicloud.com/txtad/open.txt)
if [ "$open" != "" ]; then
echo ""
echo -e "${Green_font_prefix}                                            序列号在网站 http://www.yeexun.net 页面的最下方有最新的序列号。${Font_color_suffix}"
while true; do
    read -e -p "请输入你在网站 yeexun.net 最下方看到的序列号:" nip
    if [[ -z "${nip}" ]]; then
        echo "输入不能为空!"
        echo -e ""
        continue
    else
        break
    fi
done
if [[ ${nip} == "$open" ]];then
	echo "您输入的是特权码，感谢您的支持，安装继续中"
else
	wget -qO - http://www.yeexun.net/txtad/sn.txt | grep -q "^${nip}$"
	if [ $? -ne 0 ]; then
        echo -e ""
	echo -e "${Green_font_prefix}你的输入不正确,请用浏览器访问网站 http://www.yeexun.net 在网站页面的最下方有序列号。${Font_color_suffix}"
	echo -e "${Red_font_prefix}安装已退出，请重新运行代码！${Font_color_suffix}"
	echo ""
	rm -f $0
	exit 0
	fi
fi
fi

echo "一键脚本正在执行中，预计用时3-5分钟，请耐心等待。" 
ads=$(wget -qO - https://ty01.obs.cn-east-3.myhuaweicloud.com/txtad/ads.txt)

if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
$INS install -y epel-release
$INS install -y pptpd ppp libreswan lsof
else
$INS install -y pptpd
$INS install -y ppp libreswan lsof
fi
# 获取ABC段的IP地址
Aduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $1}' | head -1)
Bduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $2}' | head -1)
Cduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $3}' | head -1)

# 获取第一个IP地址
zhengduan=$(ip a | grep -o -e 'inet [0-9]\{1,3\}.[0-9]\{1,3\}.[0-9]\{1,3\}.[0-9]\{1,3\}' | grep -v "127.0.0" | awk '{print $2}' | head -n 1)

# 拼接固定虚拟IP地址
virtual_ip="${zhengduan}"

echo "服务器主子网IP地址为: $virtual_ip"

if [ ! -e /root/ip.txt ];then

	# 写入第一个IP地址
	echo "$zhengduan" > ip.txt

        # 生成连续的IP地址并写入文件
	#begin1=11
	#begin2=19

	for ((i=begin1;i<=begin2;i++));
        do
        echo "${Aduan}.${Bduan}.${Cduan}.${i}" >> ip.txt
        done
        echo "已生成从${Aduan}.${Bduan}.${Cduan}.${begin1}到${Aduan}.${Bduan}.${Cduan}.${begin2}的连续IP地址，请确保你在后台添加的子网IP地址是从${begin1}到${begin2}。" 
	mask=255.255.255.0
else
# 服务器第一个虚拟IP追加写入ip.txt
if [ $(du -b /root/ip.txt | awk '{print $1}') -gt 0 ]; then
    #非空
    sed -i '1i\'$virtual_ip'' ip.txt
else
    echo "$zhengduan" > ip.txt
fi
#去重
awk '!seen[$0]++' ip.txt > tempfile.txt && mv tempfile.txt ip.txt
fi

rm -f /etc/rc.d/init.d/mask.sh

if [ ! -e /usr/bin/curl ];then
	$INS install -y curl
fi

if [ ! -e "/usr/bin/bc" ]; then
	$INS install -y bc
fi

if [ ! -e /usr/bin/mkpasswd ];then
	$INS install -y expect
fi

#if [ ! -e /usr/bin/dos2unix ];then
#	$INS install -y dos2unix
#fi

if [ ! -e /usr/bin/expr ];then
	$INS install -y coreutils
fi

if [ ! -e /dev/random ];then
	mknod /dev/random c 1 9
fi

if [ ! -e ./ip.txt ];then
	echo "ip.txt ip文件不存在"
	exit
fi

yum_start(){

    cp -pf /etc/sysctl.conf /etc/sysctl.conf.bak

    echo "# Added by pptp VPN" >> /etc/sysctl.conf
    echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
    echo "net.ipv4.tcp_syncookies=1" >> /etc/sysctl.conf
    echo "net.ipv4.icmp_echo_ignore_broadcasts=1" >> /etc/sysctl.conf
    echo "net.ipv4.icmp_ignore_bogus_error_responses=1" >> /etc/sysctl.conf

    for each in `ls /proc/sys/net/ipv4/conf/`; do
        echo "net.ipv4.conf.${each}.accept_source_route=0" >> /etc/sysctl.conf
        echo "net.ipv4.conf.${each}.accept_redirects=0" >> /etc/sysctl.conf
        echo "net.ipv4.conf.${each}.send_redirects=0" >> /etc/sysctl.conf
        echo "net.ipv4.conf.${each}.rp_filter=0" >> /etc/sysctl.conf
    done
    #sysctl -p
	nohup  sysctl -p >/dev/null 2>&1 &
    sleep 3
}

yum_start
quickhttp
#检查是否存在的mask.sh
if [ ! -e /etc/rc.d/init.d/mask.sh ];then
#dos2unix ip.txt
cat /dev/null > /etc/rc.d/init.d/mask.sh

cat << EOF > /etc/rc.d/init.d/mask.sh
#!/bin/bash
# chkconfig
# chkconfig: 2345 80 90
#decription:autostart
EOF
chmod +x /etc/rc.d/init.d/mask.sh

if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
chkconfig --add mask.sh
else
echo "/etc/rc.d/init.d/mask.sh"  >> /etc/rc.local
chmod +x /etc/rc.local
fi

start=1

sed 1d ip.txt | while read line || [[ -n ${line} ]]
do

echo "正在创建虚拟IP $line"
ifconfig eth0:$start $line netmask $mask up
echo ifconfig eth0:$start $line netmask $mask up >>/etc/rc.d/init.d/mask.sh
start=`expr $start + 1`

done
fi

ip -4 a | grep -v eth0 | grep inet | grep -v "127.0.0.1" | grep -v "172.17.0.1" | awk '{print $2,$NF}' | sed "s/\/[0-9]\{1,2\}//g" | awk '{print $1}' >> ip.txt
sleep 3

sed -i "1i\\$Lip" ip.txt
awk '!seen[$0]++' ip.txt > tempfile.txt && mv tempfile.txt ip.txt

add_dynamic_route_tables() {
    local start_id=101
    local table_id=$start_id
    interfaces=$(ip -o link show | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^eth|^[0-9]')
    for iface in $interfaces; do
        table_name="${iface}_table"
        if ! grep -wq "$table_name" /etc/iproute2/rt_tables; then
            echo "$table_id $table_name" >> /etc/iproute2/rt_tables
            table_id=$((table_id + 1))
        fi
    done
}
add_dynamic_route_tables

add_dynamic_route() {
interfaces=$(ip -o link show | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^eth|^[0-9]')
existing_ips=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+\.\d+\.\d+\.\d+')
eth0_gateway=$(ip route show dev eth0 | grep -oP '(?<=via\s)\d+\.\d+\.\d+\.\d+' | head -1)
    for iface in $interfaces; do
        ip_addr=$(ip -4 addr show $iface | grep -v "secondary" | grep -v "eth0:" |grep -oP '(?<=inet\s)\d+\.\d+\.\d+\.\d+')
        if [[ -n $ip_addr ]]; then
            table_id=$(grep -w "${iface}_table" /etc/iproute2/rt_tables | awk '{print $1}' | head -1)
            if [ -n "$table_id" ]; then
                if ! ip rule show | grep -q "from $ip_addr"; then
                    ip rule add from $ip_addr table $table_id || echo "添加路由规则失败，检查表 ID 是否有效"
                fi
                if ! grep -q "ip rule add from $ip_addr table $table_id" /etc/rc.d/init.d/mask.sh; then
                    echo "ip rule add from $ip_addr table $table_id" >> /etc/rc.d/init.d/mask.sh
                fi
            else
                echo "未找到有效的表 ID，跳过..."
            fi
            if [ "$iface" != "eth0" ]; then
                if ! ip route show table $table_id 2>/dev/null | grep -q "default via $eth0_gateway"; then
                    ip route add default via $eth0_gateway dev $iface table $table_id || echo "添加默认路由失败，检查表 ID 是否有效"
                fi
                if ! grep -q "ip route add default via $eth0_gateway dev $iface table $table_id" /etc/rc.d/init.d/mask.sh; then
                    echo "ip route add default via $eth0_gateway dev $iface table $table_id" >> /etc/rc.d/init.d/mask.sh
                fi
            fi
        else
            echo "$iface 未找到有效的网卡IP 地址，跳过..."
        fi
    done
}
add_dynamic_route


#获取可联网虚拟IP
echo "正在获取可联网IP"
start3=0
while read line; do
public_ip1=`curl -s --connect-timeout 5 --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Ahttp`
# 检查结果是否为空
if [ -z "$public_ip1" ]; then
public_ip1=`curl -s --connect-timeout 5 --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62" $Bhttp`
fi
if [ -z "$public_ip1" ]; then
public_ip1=`curl -s --connect-timeout 5 --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Chttp`
fi
if [ ! -z "$public_ip1" ]; then
    echo $line >> system_ip.txt
	start3=`expr $start3 + 1`
    echo "已获取第 $start3 条可联网IP"
fi
done <ip.txt
echo "共获取 $start3 条IP，若与弹性IP数量不符，请检查虚拟IP是否按要求配置"

awk '!seen[$0]++' system_ip.txt > tempfile.txt && mv tempfile.txt system_ip.txt

rm -f $0
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH

rootness(){
    if [[ $EUID -ne 0 ]]; then
       echo "必须使用root账号运行!" 1>&2
       exit 1
    fi
}

tunavailable(){
    if [[ ! -e /dev/net/tun ]]; then
        echo "TUN/TAP设备不可用!" 1>&2
        exit 1
    fi
}

disable_selinux(){
if [ -s /etc/selinux/config ] && grep 'SELINUX=enforcing' /etc/selinux/config; then
    sed -i 's/SELINUX=enforcing/SELINUX=disabled/g' /etc/selinux/config
    setenforce 0
fi
}

get_os_info(){
    IP=$( ip addr | egrep -o '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | egrep -v "^192\.168|^192\.169|^172\.1[6-9]\.|^172\.2[0-9]\.|^172\.3[0-2]\.|^10\.|^127\.|^255\.|^0\." | head -n 1 )
    [ -z ${IP} ] && IP=$( wget -qO- -t1 -T2  ipv4.icanhazip.com )
	if [ -z ${IP} ] ; then
	IP=$( wget -qO- -t1 -T2 https://ifconfig.me/ip )
	fi
	if [ -z ${IP} ] ; then
	IP=$( wget -qO- -t1 -T2 https://www.bt.cn/api/getipaddress )
	fi
}


rand(){
    index=0
    str=""
    for i in {a..z}; do arr[index]=${i}; index=`expr ${index} + 1`; done
    for i in {A..Z}; do arr[index]=${i}; index=`expr ${index} + 1`; done
    for i in {0..9}; do arr[index]=${i}; index=`expr ${index} + 1`; done
    for i in {1..10}; do str="$str${arr[$RANDOM%$index]}"; done
    echo ${str}
}


preinstall_pptp(){
    if [ -d "/proc/vz" ]; then
        echo -e "\033[41;37m WARNING: \033[0m Your VPS is based on OpenVZ, and IPSec might not be supported by the kernel."
        echo "Continue installation? (y/n)"
        read -p "(Default: n)" agree
        [ -z ${agree} ] && agree="n"
        if [ "${agree}" == "n" ]; then
            echo
            echo "pptp installation cancelled."
            echo
            exit 0
        fi
    fi
    
    # 交互信息固定
    iprange="172.16.0"
    mypsk="46438843"
    VPN_LOCAL="172.16.0.1"
    VPN_REMOTE="172.16.0.2-254"
}

install_pptp(){
#    mknod /dev/random c 1 9
    $INS -y install  iptables iptables-services iptables-persistent
    yum_install
}

config_install(){
[ -z "`grep '^localip' /etc/pptpd.conf`" ] && echo "localip $VPN_LOCAL" >> /etc/pptpd.conf # Local IP address of your VPN server
[ -z "`grep '^remoteip' /etc/pptpd.conf`" ] && echo "remoteip $VPN_REMOTE" >> /etc/pptpd.conf # Scope for your home network
[ -z "`grep '^stimeout' /etc/pptpd.conf`" ] && echo "stimeout 172800" >> /etc/pptpd.conf
[ -z "`grep '^ipsec' /etc/pptpd.conf`" ] && echo "ipsec saref = yes" >> /etc/pptpd.conf
[ -z "`grep '^listen-addr' /etc/pptpd.conf`" ] && echo "listen-addr = 0.0.0.0" >> /etc/pptpd.conf


    cat > /etc/ipsec.conf<<EOF
version 2.0

config setup
    protostack=netkey
    nhelpers=0
    uniqueids=no
#    interfaces=%defaultroute
    virtual_private=%v4:10.0.0.0/8,%v4:192.168.0.0/16,%v4:172.16.0.0/12,%v4:!${iprange}.0/24

conn l2tp-psk
    rightsubnet=vhost:%priv
    also=l2tp-psk-nonat

conn l2tp-psk-nonat
    authby=secret
    pfs=no
    auto=add
    keyingtries=3
    rekey=no
    ikelifetime=8h
    keylife=1h
    type=transport
    left=%any
#    leftid=${IP}
    leftprotoport=17/1701
    right=%any
    rightprotoport=17/%any
    dpddelay=40
    dpdtimeout=130
    dpdaction=clear
    sha2-truncbug=yes
EOF

     cat > /etc/ipsec.secrets<<EOF
%any %any : PSK "${mypsk}"
EOF

     cat >> /etc/ppp/options.pptpd << EOF
ms-dns 223.5.5.5 # Aliyun DNS Primary
ms-dns 119.29.29.29 # tenxun DNS Primary
ms-dns 8.8.8.8 # Google DNS Primary
ms-dns 209.244.0.3 # Level3 Primary
ms-dns 208.67.222.222 # OpenDNS Primary
EOF


    #rm -f /etc/ppp/chap-secrets
    cat >> /etc/ppp/chap-secrets<<EOF
# Secrets for authentication using CHAP
# client    server    secret    IP addresses
EOF
sed -i '/pptpd/d' /etc/ppp/chap-secrets
}


yum_install(){

    config_install

    systemctl enable ipsec
    systemctl enable pptpd
    systemctl restart ipsec
    systemctl restart pptpd
}

finally(){
    echo "验证安装"
    ipsec verify # ipsec内置命令
    systemctl stop firewalld
    systemctl disable firewalld
    systemctl start iptables
    systemctl enable iptables
    echo "安装完成"
}


pptp(){
    echo "开始安装"
    rootness
    tunavailable
    disable_selinux
    get_os_info
    preinstall_pptp
    install_pptp
    finally
}

if [ -s /etc/selinux/config ] && grep 'SELINUX=enforcing' /etc/selinux/config; then
    sed -i 's/SELINUX=enforcing/SELINUX=disabled/g' /etc/selinux/config
    setenforce 0
fi

if [ ! -e "/usr/bin/wget" ]; then
  $INS install -y wget
fi

if [ ! -e "/usr/bin/netstat" ]; then
  $INS install -y net-tools
fi

if [ ! -e /usr/bin/mkpasswd ];then
  $INS install -y expect
fi

if [ ! -e /usr/bin/expr ];then
  $INS install -y coreutils
fi

if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
function rand_pass()
{
	# 6位随机数字
	pass=`mkpasswd -l 5 -s 0 -c 1 -C 0 -d 4`
	#pass=1234
	echo $pass
}
else
function rand_pass()
{
pass=$(echo $(( RANDOM % 65535 + 1024 )))
echo $pass
}
fi

pptp

iptables -F
iptables -t nat -F
iptables -P INPUT ACCEPT

start_num=2
rm -f ./pptp.txt
psk=`cat /etc/ipsec.secrets | awk '{print $5}' | sed 's/"//g'`
ip=`cat /etc/ipsec.conf | grep leftid | awk -F "=" '{print $2}'`

#password=`rand_pass`
password1=`rand_pass`
read -e -p "请输入您需要自定义设置的pptp密码(默认:$password1):" password
[[ -z "${password}" ]] && password=$password1

while read line || [[ -n ${line} ]]
do
    nic_ip=`echo $line | awk '{print $1}'`
    echo "创建第" `expr $start_num - 1` "个"
    echo "user`expr $start_num - 1`     pptpd     $password     $iprange.$start_num" >> /etc/ppp/chap-secrets

    iptables -t nat -A POSTROUTING -s $iprange.$start_num -j SNAT --to-source $nic_ip

    # 为PPTP虚拟IP添加策略路由
    nic_iface=$(ip -4 addr show | grep " $nic_ip/" | awk '{print $NF}' | sed 's/@.*//')
    if [ -n "$nic_iface" ] && [ "$nic_iface" != "eth0" ]; then
        pptp_table_id=$(grep -w "${nic_iface}_table" /etc/iproute2/rt_tables 2>/dev/null | awk '{print $1}' | head -1)
        if [ -n "$pptp_table_id" ]; then
            if ! ip rule show | grep -q "from $iprange.$start_num"; then
                ip rule add from $iprange.$start_num table $pptp_table_id
            fi
            if ! grep -q "ip rule add from $iprange.$start_num table $pptp_table_id" /etc/rc.d/init.d/mask.sh; then
                echo "ip rule add from $iprange.$start_num table $pptp_table_id" >> /etc/rc.d/init.d/mask.sh
            fi
        fi
    fi

public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  http://www.9i0.cn/1.php`
# 检查结果是否为空
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Bhttp`
fi
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Chttp`
fi
    
    echo "ip地址  $ip  用户名 user`expr $start_num - 1` 密码  $password  对应出口ip  $public_ip" >> ./pptp.txt
    start_num=`expr $start_num + 1`

done < system_ip.txt
rm -f system_ip.txt
iptables -I FORWARD -p tcp --syn -i ppp+ -j TCPMSS --set-mss 1356

if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
iptables-save > /etc/sysconfig/iptables
systemctl restart pptpd
systemctl restart ipsec
else
iptables-save > /etc/iptables.up.rules
systemctl restart pptpd
systemctl restart ipsec
fi


rm -f /etc/systemd/system/iptables.service

# 判断是否需要下载 fzcq.sh
if [ -f "/usr/share/tabset/vlan.txt" ]; then
    if [ ! -f "/opt/fzcq.sh" ]; then
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/f1/fzcq.sh -O /opt/fzcq.sh
        if [ -f "/opt/fzcq.sh" ]; then
            chmod +x /opt/fzcq.sh
        else
            echo "fzcq.sh下载失败"
        fi
    fi
fi

# 判断系统是否为 Ubuntu
if grep -q "Ubuntu" /etc/os-release; then
    # 当 /opt/fzcq.sh 存在时，才添加对应的 ExecStartPre
    if [ -f "/opt/fzcq.sh" ]; then
        fzcq_pre="ExecStartPre=/opt/fzcq.sh"
    else
        fzcq_pre=""  # 不存在则为空，不添加该行
    fi

    # 当文件不存在时才创建
    if [ ! -f /etc/systemd/system/iptables.service ]; then
        cat > /etc/systemd/system/iptables.service <<EOF
[Unit]
Description=Restore network interface configuration
After=network.target NetworkManager.service
Requires=NetworkManager.service

[Service]
ExecStartPre=/bin/sleep 5
ExecStartPre=/etc/rc.d/init.d/mask.sh
$fzcq_pre
ExecStart=/bin/bash -c 'iptables-restore < /etc/iptables.up.rules' 
User=root
Type=oneshot
RemainAfterExit=yes
Restart=on-failure
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    fi
    sudo systemctl daemon-reload
    systemctl enable iptables.service
fi

echo -e "配置文件路径/etc/ppp/chap-secrets，修改此文件可改变帐号密码等信息，修改完成后重启服务生效systemctl restart pptpd"
echo -e "登陆服务器后，输入lsof -i | grep pptp 可查看当前服务器所有pptp连接。"
    echo -e "============================================================="
    echo -e "              ${Red_font_prefix}仅供学习使用，切勿用于非法用途。${Font_color_suffix}             "
    echo -e "============================================================="

echo ""
if [ -e /etc/motd ] ; then
	if grep -q "Huawei" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入pptp.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif grep -q "Alibaba" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入pptp.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif [ "$(dmidecode -s system-Manufacturer | awk '{print $1}')" == "Tencent" ] ;then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入pptp.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	else
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入pptp.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
        fi
else
	echo -e "${Green_font_prefix}搭建成功,ip信息已放入pptp.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
fi
echo "------------------------------------------------------------------------------------"
cat pptp.txt
rm ip.txt
if [ "$ads" != "" ]; then
    echo "------------------------------------------------------------------------------------"
    echo -e "${Green_font_prefix}$ads${Font_color_suffix}"
fi