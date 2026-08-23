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

if [ ! -e /root/socks5service ] && [ ! -e /usr/local/bin/socks5service ];then
	wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c http://www.yeexun.net/load/socks5service
	if [ ! -e /root/socks5service ]; then
		wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c http://119.28.24.220/socks5/socks5service
	else
	     if [ $(du -b /root/socks5service | awk '{print $1}') -lt 18830000 ] ; then
		wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c http://119.28.24.220/socks5/socks5service
	     fi
	fi
	if [ ! -e /root/socks5service ]; then
		wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c https://ty01.obs.cn-east-3.myhuaweicloud.com/soft/socks5service
	else
	     if [ $(du -b /root/socks5service | awk '{print $1}') -lt 18830000 ] ; then
 		echo -e "${Red_font_prefix}运行错误，请反馈给QQ:46438843${Font_color_suffix}"
		exit 1
	     fi
	fi
else
	if [ -e /root/socks5service ] ;then
		Ask5=$(du -b /root/socks5service | awk '{print $1}')
	else
		Ask5=$(du -b /usr/local/bin/socks5service | awk '{print $1}')
	fi
	if [ "$Ask5" -lt 18830000 ] ;then
		rm -f /root/socks5service
		rm -f /usr/local/bin/socks5service
		echo -e "${Green_font_prefix}服务加载出错，请重新运行代码${Font_color_suffix}"
		exit 1
	fi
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

if [ ! -e /usr/bin/expr ];then
	$INS install -y coreutils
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

echo "正在配置虚拟IP $line"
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
if [ -z "$public_ip1" ]; then
public_ip1=`curl -s --connect-timeout 5 --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Chttp`
fi
if [ ! -z "$public_ip1" ]; then
    echo $line >> system_ip.txt
	start3=`expr $start3 + 1`
    echo "已获取第 $start3 条可联网IP"
fi
done <ip.txt
echo "共获取 $start3 条IP，若与弹性IP数量不符，请检查虚拟IP是否按要求配置以及IP是否绑定了服务器"

awk '!seen[$0]++' system_ip.txt > tempfile.txt && mv tempfile.txt system_ip.txt

rm -f $0
# 随机端口号，5位
if [[ "${ID}" == "centos" && ${VERSION_ID} -ge 7 ]]; then
function rand_port()
{
    while true
    do
        while true
        do
			head_num=`mkpasswd -l 1 -s 0 -c 0 -C 0 -d 1`
			if [ $head_num -gt 6 ]; then
				continue
			elif [ $head_num == 0 ]; then
				continue
			else
				break
			fi
        done


        while true
        do
                foo_port=`mkpasswd -l 4 -s 0 -c 0 -C 0 -d 4`
                if [ $foo_port -gt 5000 ]; then
                        continue
                else
                        break
                fi
        done

	final_port=$head_num$foo_port

        c=`netstat -tnlp | grep $final_port | wc -l`
        if [ $c != 0 ]; then
                continue
        else
                break
        fi

    done

    echo $final_port
}

function rand_pass()
{
	# 6位随机数字
	pass=`mkpasswd -l 6 -s 0 -c 1 -C 1 -d 4`
	#pass=1234
	echo $pass
}
else
function rand_port()
{
final_port=$(echo $(( RANDOM % 65535 + 1024 )))
echo $final_port
}
function rand_pass()
{
pass=$(echo $(( RANDOM % 65535 + 1024 )))
echo $pass
}
fi


#systemctl stop firewalld
#systemctl disable firewalld
#systemctl stop iptables
#systemctl disable iptables

#rm -f /usr/local/bin/socks5service

mv socks5service /usr/local/bin/socks5service >/dev/null 2>&1

chmod 777 /usr/local/bin/socks5service

cat <<EOF > /etc/systemd/system/socks5service.service
[Unit]
Description=The socks5service Proxy Server
After=network-online.target
[Service]
LimitCORE=infinity
LimitNOFILE=1024000
LimitNPROC=1024000
ExecStart=/usr/local/bin/socks5service -c /etc/socks5service/config.toml
ExecStop=/bin/kill -s QUIT \$MAINPID
Restart=always
RestartSec=15s
[Install]
WantedBy=multi-user.target
EOF

if [ ! -d /etc/socks5service ]; then
    mkdir /etc/socks5service
fi
systemctl daemon-reload
systemctl enable socks5service

# 用户名前缀字符
username_pre=user
# 前缀字符+001格式
username_start_num=1

cat /dev/null > /etc/socks5service/config.toml
cat /dev/null > /tmp/temp_account

port=`rand_port`

echo "正在生成 VMess 多 IP，格式为 IP/端口/UUID 及快速导入链接"
while read line || [[ -n ${line} ]]; do
    nic_ip=$(echo $line | awk -F'/' '{print $1}')
    iface=$(echo $line | awk -F'/' '{print $2}')
    username="${username_pre}${username_start_num}"
    port=$port
    uuid=$(cat /proc/sys/kernel/random/uuid)
    cat <<EOF >> /etc/socks5service/config.toml
[[inbounds]]
listen = "$nic_ip"
port = $port
protocol = "vmess"
tag = "$username_start_num"
[inbounds.settings]
udp = true
ip = "$nic_ip"

[[inbounds.settings.clients]]
id = "$uuid" 
alterId = 0
email = "$username@test.com"

[[outbounds]]
sendThrough = "$nic_ip"
protocol = "freedom"
tag = "$username_start_num"

[[routing.rules]]
type = "field"
inboundTag = "$username_start_num"
outboundTag = "$username_start_num"
#######################################
EOF

public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  http://www.9i0.cn/1.php`
# 检查结果是否为空
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Bhttp`
fi
if [ -z "$public_ip" ]; then
public_ip=`curl -s --interface $line -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/103.0.5060.114 Safari/537.36 Edg/103.0.1264.62"  $Chttp`
fi

json_config=$(cat <<EOF
{
  "v": "2",
  "ps": "$public_ip",
  "add": "$public_ip",
  "port": $port,
  "id": "$uuid",
  "aid": 0,
  "net": "tcp",
  "type": "none",
  "host": "",
  "path": "",
  "tls": "none"
}
EOF
)
    base64_encoded=$(echo -n "$json_config" | base64 | tr -d '\n')
    echo "$public_ip/$port/$uuid"    
    echo "vmess://$base64_encoded"
    echo "$public_ip/$port/$uuid" >> temp_account
    echo "vmess://$base64_encoded" >> temp_account
    echo "----------------" >> temp_account
# 增加用户名编号
    username_start_num=$((username_start_num + 1))
done < system_ip.txt

cat temp_account | column -t > vmess.txt
rm -f temp_account
echo "开始启动服务"
systemctl restart socks5service
echo "服务启动完成"
rm -f system_ip.txt
rm -f ip.txt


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

echo ""
echo -e "配置文件路径/etc/socks5service/config.toml，修改此文件可改变端口帐号密码等信息，修改完成后重启服务systemctl restart socks5service"
echo -e "登陆服务器后，输入ss -nat 可查看当前服务器所有连接。或者ss -nat | grep 端口号"
    echo -e "============================================================="
    echo -e "              ${Red_font_prefix}仅供学习使用，切勿用于非法用途。${Font_color_suffix}             "
    echo -e "============================================================="

echo ""
if [ -e /etc/motd ] ; then
	if grep -q "Huawei" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入 vmess.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif grep -q "Alibaba" /etc/motd ; then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入 vmess.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	elif [ "$(dmidecode -s system-Manufacturer | awk '{print $1}')" == "Tencent" ] ;then
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入 vmess.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:42962068 获取最新信息！${Font_color_suffix}"
	else
		echo -e "${Green_font_prefix}搭建成功,ip信息已放入 vmess.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
        fi
else
	echo -e "${Green_font_prefix}搭建成功,ip信息已放入 vmess.txt，在下方文件夹点鼠标右键刷新可下载，欢迎加入qq群:93770899 获取最新信息！${Font_color_suffix}"
fi
echo "------------------------------------------------------------------------------------"
echo " 主机IP   /   端口   /   UUID"         
echo " vmess导入链接"
echo "------------------------------------------------------------------------------------"
cat vmess.txt
if [ "$ads" != "" ]; then
    echo "------------------------------------------------------------------------------------"
    echo -e "${Green_font_prefix}$ads${Font_color_suffix}"
fi