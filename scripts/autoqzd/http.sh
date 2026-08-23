#!/bin/bash

#Check System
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
	sudo apt update
	apt install -y apache2-utils
    else
        echo -e "${Red}目前仅支持Centos 7+，Debian 9+，Ubuntu 18+系统，安装退出${Font} "
        exit 1
    fi
}
system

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

quickhttp(){
ping1=$(ping -c 1 www.9i0.cn | grep "time=" | awk '{print $7}' | cut -f2 -d=)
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
        Ahttp=http://www.9i0.cn/1.php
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
	Bhttp=http://www.9i0.cn/1.php
        max="num2"
	Chttp=ipv4.icanhazip.com
    fi
else
    if (( $(echo "$num2 < $num3" | bc -l) )); then
        min="num2"
	Ahttp=ipv4.icanhazip.com
        if (( $(echo "$num1 < $num3" | bc -l) )); then
            mid="num1"
	Bhttp=http://www.9i0.cn/1.php
            max="num3"
	Chttp=https://ifconfig.me/ip
        else
            mid="num3"
	Bhttp=https://ifconfig.me/ip
            max="num1"
	Chttp=http://www.9i0.cn/1.php
        fi
    else
        min="num3"
	Ahttp=https://ifconfig.me/ip
        mid="num2"
	Bhttp=ipv4.icanhazip.com
        max="num1"
	Chttp=http://www.9i0.cn/1.php
    fi
fi
}

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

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

yum_start
function run() {
    eth_list=`ifconfig |egrep -v ether | awk -F':' '/eth/{print $1}'|uniq`
    count=`ifconfig |egrep -v ether | awk -F':' '/eth/{print $1}'|uniq|wc -l`
    echo "网卡数量: " $count 
    echo "$eth_list"
    num=0
    get_args $num
}
function get_args() {
    interface=eth$1
    ipaddr=`ifconfig ${interface} |egrep -v inet6 |awk '/inet/{print $2}'`
    default_gateway=$(ip route show dev ${interface} | grep -oP '(?<=via\s)\d+\.\d+\.\d+\.\d+' | head -1)
    echo "当前设置的接口是[$interface],IP地址为[$ipaddr],当前网关地址[$default_gateway]，为节省时间仅设置此接口"
    default_range=1-254
    ips=($(ip a | grep eth | grep -v "secondary"|grep -v ":"| awk '/inet/{print $2}'| awk -F'.' '{print $4}'|awk -F'/' '{print$1}'))
    default_ipaddr_range=`echo $ipaddr.$default_range | awk -F'.' '{print $1"."$2"."$3"."$5}'`
    set_ipaddr_range=$default_ipaddr_range
    ## 可以判断是否输入正确
    echo "--------- 搜索可用子网IP ------------"
	quickhttp
    for n in `echo $set_ipaddr_range|awk -F'[.-]+' '{print "seq ",$(NF-1), $NF}' |bash`
    do
            cunzai=0
            for item in "${ips[@]}";do
                  if [[ $item == $n ]]; then
                  cunzai=1
		  echo "跳过$n"
		  fi
           done
		 
	     if [[ ${cunzai} == "0" ]]; then
    		sub_ip=`echo $ipaddr.$n | awk -F'.' '{print $1"."$2"."$3"."$5}'`
    		echo "ifconfig $interface:$n $sub_ip up/down"
   		echo "ifconfig $interface:$n $sub_ip up"|bash
		public_ip1=`curl -s --interface $sub_ip -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62" --connect-timeout 1 $Ahttp`
		if [ -z "$public_ip1" ]; then
			ifconfig $interface:$n down
		else
			echo -e "$public_ip1"
		fi
	     fi
    done
}
run
ip addr show | grep eth0 |grep -v inet6 | awk '/global/{print $2}' | grep -Eo "^[0-9]{1,3}(.[0-9]{1,3}){3}" >ip.txt

echo "一键脚本正在执行中，预计用时3-5分钟，请耐心等待。" 
ads=$(wget -qO - https://ty01.obs.cn-east-3.myhuaweicloud.com/txtad/ads.txt)

if [ ! -e /usr/bin/epel-release ];then
	$INS install -y epel-release httpd-tools
fi

if [ ! -e /usr/bin/squid ];then
	$INS install -y squid
fi

if [ ! -e /usr/bin/bc ];then
	$INS install -y bc
fi

if [ ! -e /usr/bin/curl ];then
	$INS install -y curl
fi

if [ ! -e /usr/bin/expect ];then
	$INS install -y expect
fi

if [ ! -e /usr/bin/coreutils ];then
	$INS install -y coreutils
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
# 去重
awk '!seen[$0]++' ip.txt > tempfile.txt && mv tempfile.txt ip.txt
fi

rm -f /etc/rc.d/init.d/mask.sh

if [ ! -e ./ip.txt ];then
	echo "ip.txt ip文件不存在"
	exit
fi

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
echo systemctl restart squid  >>/etc/rc.d/init.d/mask.sh

yum_install(){
    config_install
}

ip -4 a | grep -v eth0 | grep inet | grep -v "127.0.0.1" | grep -v "172.17.0.1" | awk '{print $2,$NF}' | sed "s/\/[0-9]\{1,2\}//g" | awk '{print $1}' >> ip.txt
sleep 3

sed -i "1i\\$Lip" ip.txt
awk '!seen[$0]++' ip.txt > tempfile.txt && mv tempfile.txt ip.txt

add_dynamic_route_tables() {
    local start_id=101
    local table_id=$start_id
    interfaces=$(ip -o link show | awk -F': ' '{print $2}' | grep '^eth')
    for iface in $interfaces; do
        table_name="${iface}_table"
        if ! grep -q "$table_name" /etc/iproute2/rt_tables; then
            echo "$table_id $table_name" >> /etc/iproute2/rt_tables
        else
            table_id=$(grep "$table_name" /etc/iproute2/rt_tables | awk '{print $1}')
        fi
        table_id=$((table_id + 1))
    done
}
add_dynamic_route_tables

add_dynamic_route() {
interfaces=$(ip -o link show | awk -F': ' '{print $2}' | grep '^eth')
existing_ips=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+\.\d+\.\d+\.\d+')
eth0_gateway=$(ip route show dev eth0 | grep -oP '(?<=via\s)\d+\.\d+\.\d+\.\d+' | head -1)
    for iface in $interfaces; do
        ip_addr=$(ip -4 addr show $iface | grep -v "secondary" | grep -v "eth0:" |grep -oP '(?<=inet\s)\d+\.\d+\.\d+\.\d+')
        if [[ -n $ip_addr ]]; then
            table_id=$(grep "${iface}_table" /etc/iproute2/rt_tables | awk '{print $1}')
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
                if ! ip route show table $table_id | grep -q "default via $eth0_gateway"; then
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
if [ ! -z "$public_ip1" ]; then
    echo $line >> system_ip.txt
	start3=`expr $start3 + 1`
    echo "已获取第 $start3 条可联网IP"
fi
done <ip.txt
echo "共获取 $start3 条IP，若与弹性IP数量不符，请检查虚拟IP是否按要求配置"

awk '!seen[$0]++' system_ip.txt > tempfile.txt && mv tempfile.txt system_ip.txt

rm -f $0
# Squid 代理配置部分
# 定义配置文件路径
config_file="/etc/squid/squid.conf"
if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
> $config_file 
# 基础配置部分
cat > $config_file << EOF

#设置帐号密码认证
#使用basic_ncsa_auth，并在/etc/squid/passwd文件中寻找用户名和密码
auth_param basic program /usr/lib64/squid/basic_ncsa_auth /etc/squid/passwd.db
#对客户端执行http身份认证。指定名为auth_users的proxy_auth；指定可以信任的用户，使用REQUIRED接受任何有效的用户名。
acl auth_user proxy_auth REQUIRED
#允许auth_user定义的访问列表
http_access allow auth_user

# Basic ACL settings
acl SSL_ports port 443
acl Safe_ports port 80       # http
acl Safe_ports port 21       # ftp
acl Safe_ports port 443      # https
acl Safe_ports port 70       # gopher
acl Safe_ports port 210      # wais
acl Safe_ports port 1025-65535 # unregistered ports
acl Safe_ports port 280      # http-mgmt
acl Safe_ports port 488      # gss-http
acl Safe_ports port 591      # filemaker
acl Safe_ports port 777      # multiling http
acl CONNECT method CONNECT

acl localnet src 10.0.0.0/8
acl localnet src 172.16.0.0/12
acl localnet src 192.168.0.0/16
acl localnet src fc00::/7
acl localnet src fe80::/10

http_access deny !Safe_ports
http_access deny CONNECT !SSL_ports
http_access allow localnet
http_access allow localhost
http_access allow all

coredump_dir /var/spool/squid
EOF

else
> $config_file 
# 基础配置部分
cat > $config_file << EOF

#设置帐号密码认证
#使用basic_ncsa_auth，并在/etc/squid/passwd文件中寻找用户名和密码
auth_param basic program /usr/lib/squid/basic_ncsa_auth /etc/squid/passwd.db
#对客户端执行http身份认证。指定名为auth_users的proxy_auth；指定可以信任的用户，使用REQUIRED接受任何有效的用户名。
acl auth_user proxy_auth REQUIRED
#允许auth_user定义的访问列表
http_access allow auth_user

# Basic ACL settings
acl SSL_ports port 443
acl Safe_ports port 80       # http
acl Safe_ports port 21       # ftp
acl Safe_ports port 443      # https
acl Safe_ports port 70       # gopher
acl Safe_ports port 210      # wais
acl Safe_ports port 1025-65535 # unregistered ports
acl Safe_ports port 280      # http-mgmt
acl Safe_ports port 488      # gss-http
acl Safe_ports port 591      # filemaker
acl Safe_ports port 777      # multiling http
acl CONNECT method CONNECT

acl localnet src 10.0.0.0/8
acl localnet src 172.16.0.0/12
acl localnet src 192.168.0.0/16
acl localnet src fc00::/7
acl localnet src fe80::/10

http_access deny !Safe_ports
http_access deny CONNECT !SSL_ports
http_access allow localnet
http_access allow localhost
http_access allow all

coredump_dir /var/spool/squid
EOF
fi

# 动态添加 IP 配置
port=50000
while IFS= read -r ip; do
    echo "acl ip_${port} myip $ip" >> $config_file
    echo "tcp_outgoing_address $ip ip_${port}" >> $config_file
    echo "http_port $ip:$port" >> $config_file
    port=$((port+1))
done < /root/system_ip.txt

# 日志和刷新模式
cat >> $config_file << EOF
logformat squid %tl.%03tu %6tr %>a %Ss/%03>Hs %<st %rm %ru %un %Sh/%<A %mt
refresh_pattern ^ftp:       1440    20%     10080
refresh_pattern ^gopher:    1440    0%      1440
refresh_pattern -i (/cgi-bin/|\?) 0 0%      0
refresh_pattern .       0   20%     4320

request_header_access X-Forwarded-For deny all
request_header_access From deny all
request_header_access Via deny all
EOF

# 重启 Squid 服务
systemctl restart squid
systemctl enable squid

echo "Squid 代理服务器配置完成。"

# 确定输入和输出文件的路径
input_file="/root/system_ip.txt"  # 输入文件，包含 nic_ip 地址
output_file="/root/http.txt"  # 输出文件，保存结果

# 确保输出文件存在且为空
> $output_file  

# 初始化用户名序号
start_num=1
#password=`rand_pass`  # 定义一个密码，可根据需要更改
port=50000  # 初始端口号

if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
function rand_pass()
{
	# 6位随机数字
	pass=`mkpasswd -l 6 -s 0 -c 1 -C 1 -d 4`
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

#password=`rand_pass`
password1=`rand_pass`
read -e -p "请输入您需要自定义设置的http帐号密码(默认:$password1):" password
[[ -z "${password}" ]] && password=$password1
if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
#设置登陆帐号密码
	sudo htpasswd -bc /etc/squid/passwd.db user $password
else
	sudo htpasswd -b -c /etc/squid/passwd.db user $password
fi
# 读取每一个 IP 地址，并执行 curl 命令获取公网 IP

echo "正在生成HTTP多IP，格式为IP/端口/账号/密码"
while read line; do
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Ahttp`
# 检查结果是否为空
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Bhttp`
fi
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Chttp`
fi

	echo "$public_ip/$port/user/$password"
        echo "$public_ip/$port/user/$password" >> $output_file
        start_num=$((start_num + 1))
        port=$((port + 1))
done < $input_file
rm -f /root/system_ip.txt
rm -f /root/ip.txt

echo -e "配置文件路径/etc/squid/squid.conf，运行[ sudo htpasswd -bc /etc/squid/passwd.db 新帐号 新密码 ]可修改帐号密码，修改完成后重启服务生效systemctl restart squid"
echo -e "登陆服务器后，输入ss -nat 可查看当前服务器所有连接。或者ss -nat | grep 端口号"
    echo -e "============================================================="
    echo -e "              ${Red_font_prefix}仅供学习使用，切勿用于非法用途。${Font_color_suffix}             "
    echo -e "============================================================="

echo ""
if [ -e /etc/motd ] ; then
	if grep -q "Huawei" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入http.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif grep -q "Alibaba" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入http.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif [ "$(dmidecode -s system-Manufacturer | awk '{print $1}')" == "Tencent" ] ;then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入http.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	else
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入http.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
        fi
else
	echo -e "${Green_font_prefix}搭建成功,ip信息已放入http.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
fi
echo "------------------------------------------------------------------------------------"
echo " 主机IP   /   端口   /   用户名   /   密码"         
echo "------------------------------------------------------------------------------------"
cat http.txt
rm -f ip.txt
if [ "$ads" != "" ]; then
    echo "------------------------------------------------------------------------------------"
    echo -e "${Green_font_prefix}$ads${Font_color_suffix}"
fi