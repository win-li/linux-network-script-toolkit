#!/bin/bash

		rm -rf /root/socks5.sh
		rm -rf /root/pptp.sh
		rm -rf /root/l2tp.sh
		rm -rf /root/usocks5.sh
		rm -rf /root/http.sh
		rm -rf /root/vmess.sh

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

		echo -e "免费一键脚本，支持socks5/l2tp/pptp/http自适配虚拟子网，适配耗时约3分钟"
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

    read -e -p "选择你需要搭建的服务(请选择序号，默认:1):" nip
    [[ -z "${nip}" ]] && nip=1
	rm -f $0
    case $nip in
    1)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/socks5.sh&&chmod +x socks5.sh&&./socks5.sh
        ;;
    2)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/usocks5.sh&&chmod +x usocks5.sh&&./usocks5.sh
        ;;
    3)
	curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/l2tp.sh&&chmod +x l2tp.sh&&./l2tp.sh
        ;;
    4)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/pptp.sh&&chmod +x pptp.sh&&./pptp.sh
        ;;
    5)
        curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/scripts/autoqzd/http.sh&&chmod +x http.sh&&./http.sh
        ;;
    99)
        exit 0
        ;;
    *)
	echo -e "${RedBG}请输入正确的数字${Font}"
        ;;
    esac

