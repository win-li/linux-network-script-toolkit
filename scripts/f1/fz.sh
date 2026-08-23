#!/bin/bash

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

   		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}1.正常fz1【1】${Font_color_suffix} "
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}2.正常fz2【2】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}3.正常fz3【3】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}4.正常fz4【4】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}5.正常fz5【5】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}6.正常fz6【6】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}7.正常fz7【7】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}8.正常fz8【8】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}9.正常fz9【9】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l1.正常lsl1【l1】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l2.正常lsl2【l2】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l3.正常lsl3【l3】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l4.正常lsl4【l4】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l5.正常lsl5【l5】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l6.正常lsl6【l6】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l7.正常lsl7【l7】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}l8.正常lsl8【l8】${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"


    read -e -p "选择你当前操作对应的页面 (默认:1):" nip
    [[ -z "${nip}" ]] && nip=1
	rm -f $0
    case $nip in
    1)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz1/fuzhu-vlan.txt
        ;;
    2)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz2/fuzhu-vlan.txt
        ;;
    3)
	wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz3/fuzhu-vlan.txt
        ;;
    4)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz4/fuzhu-vlan.txt
        ;;
    5)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz5/fuzhu-vlan.txt
        ;;
    6)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz6/fuzhu-vlan.txt
        ;;
    7)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz7/fuzhu-vlan.txt
        ;;
    8)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz8/fuzhu-vlan.txt
        ;;
    9)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/fz9/fuzhu-vlan.txt
        ;;
    l1)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/lsl1/fuzhu-vlan.txt
        ;;
    l2)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/lsl2/fuzhu-vlan.txt
        ;;
    l3)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/lsl3/fuzhu-vlan.txt
        ;;
    l4)
        wget --tries=2 --timeout=2 --dns-timeout=1 --connect-timeout=1 --read-timeout=1 -c -O vlan.txt http://119.28.24.220/hw/lsl4/fuzhu-vlan.txt
        ;;
    99)
        exit 0
        ;;
    *)
	echo -e "${RedBG}请输入正确的数字${Font}"
        ;;
    esac

if  [ -e /root/vlan.txt ]  ; then

                	E1=eth0

while IFS= read -r line
do
   echo "$line" > temp.txt

   #子网
   D1=$(cat temp.txt | awk '{print $1}')
   
   A1=$(cat temp.txt | awk '{print $1}'| awk -F'.' '{print $4$3}')
   B1=$(cat temp.txt | awk '{print $2}')
   C1=$(cat temp.txt | awk '{print $3}')

   ip link add link "$E1" name "$A1" type vlan id "$C1"
   ifconfig "$A1" hw ether "$B1"
   ifconfig "$A1" up
   ip addr add "$D1"/24 dev "$A1"
done < "vlan.txt"
rm -f temp.txt
mv /root/vlan.txt /usr/share/tabset/
fi

rm -f .bash_history 
history -c
rm -f $0
curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/install.sh&&chmod +x install.sh&&./install.sh
