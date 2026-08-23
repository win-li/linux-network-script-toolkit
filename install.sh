#!/bin/bash

		rm -rf /root/socks5.sh
		rm -rf /root/pptp.sh
		rm -rf /root/l2tp.sh
		rm -rf /root/usocks5.sh
		rm -rf /root/http.sh
		rm -rf /root/vmess.sh
		rm -rf /root/shadowsocks.sh

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

		echo -e "免费一键脚本严禁止于非法用途，支持socks5/l2tp/pptp/http"
   		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}1. Socks5 一键脚本                        适用于比特指纹浏览器/模拟器${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}2. Socks5 一键脚本_自定义参数             适用于比特指纹浏览器/模拟器${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}3. L2TP 一键脚本                          适用于系统自带的拨号${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}4. PPTP 一键脚本                          适用于系统自带的拨号${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}5. HTTP 一键脚本${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}6. Vmess 一键脚本${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}7. 关闭已安装的脚本服务${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "8. 虚拟子网自定义_匹配任意子网"
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}9. 虚拟子网自匹配一键安装(单台耗时约3分钟)${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"

    read -e -p "选择你需要搭建的服务(请选择序号，默认:1):" nip
    [[ -z "${nip}" ]] && nip=1
	rm -f $0
    case $nip in
    1)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/socks5.sh&&chmod +x socks5.sh&&./socks5.sh
        ;;
    2)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/usocks5.sh&&chmod +x usocks5.sh&&./usocks5.sh
        ;;
    3)
	curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/l2tp.sh&&chmod +x l2tp.sh&&./l2tp.sh
        ;;
    4)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/pptp.sh&&chmod +x pptp.sh&&./pptp.sh
        ;;
    5)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/http.sh&&chmod +x http.sh&&./http.sh
        ;;
    6)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/vmess.sh&&chmod +x vmess.sh&&./vmess.sh
        ;;
    7)
	if [ -e /usr/local/bin/socks5service ];then
	systemctl stop socks5service
	systemctl disable socks5service
	echo -e "${Red_font_prefix}Socks5 已停止${Font_color_suffix}"
	fi
	if [ -e /usr/sbin/xl2tpd ];then
	systemctl stop xl2tpd
	systemctl disable xl2tpd
	echo -e "${Red_font_prefix}L2TP 已停止${Font_color_suffix}"
	fi
	if [ -e /usr/sbin/pptpd ];then
	systemctl stop pptpd
	systemctl disable pptpd
	echo -e "${Red_font_prefix}PPTP 已停止${Font_color_suffix}"
	fi
	if [ -e /usr/sbin/squid ];then
	systemctl stop squid
	systemctl disable squid
	echo -e "${Red_font_prefix}HTTP 已停止${Font_color_suffix}"
	fi
        ;;
    8)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/f1/ip.sh&&chmod +x ip.sh&&./ip.sh
        ;;
    9)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/install.sh&&chmod +x install.sh&&./install.sh
        ;;
    t)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/f1/fz.sh&&chmod +x fz.sh&&./fz.sh
        ;;
    s)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/auto/ss.sh&&chmod +x ss.sh&&./ss.sh
        ;;
    0)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/f1/fzcz.sh&&chmod +x fzcz.sh&&./fzcz.sh
        ;;
    99)
        exit 0
        ;;
    *)
	echo -e "${RedBG}请输入正确的数字${Font}"
        ;;
    esac

