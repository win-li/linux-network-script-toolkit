#!/bin/bash

Green_font_prefix="\033[32m" && Red_font_prefix="\033[31m" && Green_background_prefix="\033[42;37m" && Red_background_prefix="\033[41;37m" && Font_color_suffix="\033[0m"

# 获取ABC段的IP地址
Aduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $1}' | head -1)
Bduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $2}' | head -1)
Cduan=$(ip addr show | grep inet | grep -v inet6 | awk '{print $2}' | awk -F'.' '$1 != "127" {print $3}' | head -1)

# 生成连续的IP地址并写入文件
		echo -e "服务器适配虚拟子网设置"
   		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}1.多IP服务器 有虚拟子网配置${Font_color_suffix} "
    		echo -e "-----------------------------------------------------------------------------"
    		echo -e "${Green_font_prefix}2.单IP服务器 无需子网配置${Font_color_suffix}"
    		echo -e "-----------------------------------------------------------------------------"

       		read -e -p "根据你的情况进行选择(请输入1或2，默认:1):" nip
       		[[ -z "${nip}" ]] && nip=1

        	if [[ ${nip} == "1" ]]; then
        		# 生成连续的IP地址并写入文件
				read -e -p "请输入云后台添加的子网 开始地址(取值范围在1-255之间，例如11):" begin1
				if [[ -z "${begin1}" ]] ; then
				echo "开始地址不能为空请重新输入。"
				read -e -p "请输入云后台添加的子网 开始地址(取值范围在1-255之间，例如11):" begin1
				fi
				read -e -p "请输入云后台添加的子网 结束地址(取值范围在1-255之间，例如19):" begin2
				if [[ -z "${begin2}" ]] ; then
				echo "结束地址不能为空请重新输入。"
				read -e -p "请输入云后台添加的子网 结束地址(取值范围在1-255之间，例如19):" begin2
				fi
        	else
                	begin1=300
                	begin2=300
      		fi

rm -f  /root/ip.txt

if  [[ ${begin1} == "300" ]]; then
	 # 写入第一个IP地址
	 touch ip.txt
else
	 # 写入第一个IP地址
	 touch ip.txt
         # 生成连续的IP地址并写入文件
		for ((i=begin1;i<=begin2;i++));
        	do
        	echo "${Aduan}.${Bduan}.${Cduan}.${i}" >> ip.txt
        	done
        	echo "已生成从${Aduan}.${Bduan}.${Cduan}.${begin1}到${Aduan}.${Bduan}.${Cduan}.${begin2}的连续IP地址。" 
        	mask=255.255.255.0
            echo -e "${Green_font_prefix}确认你云后台添加的子网是否包含在下面的列表里,若缺少请按回车键继续添加。${Font_color_suffix} "
		    cat ip.txt

		while true ; do 
			read -e -p "按回车键继续输入,如需停止输入字符q:" input2
    				if [ "$input2" = "q" ]; then
                	echo -e "${Green_font_prefix}你当前添加的虚拟子网如下所示，确保与你的云后台子网保持一致，然后再运行一键搭建脚本即可匹配。${Font_color_suffix} "
					cat ip.txt
    				break
    				fi
			read -e -p "请输入云后台添加的子网 开始地址(取值范围在1-255之间):" begin1
				if [[ -z "${begin1}" ]] ; then
				echo "开始地址不能为空请重新输入。"
				read -e -p "请输入云后台添加的子网 开始地址(取值范围在1-255之间):" begin1
				fi
			read -e -p "请输入云后台添加的子网 结束地址(取值范围在1-255之间):" begin2
				if [[ -z "${begin2}" ]] ; then
				echo "结束地址不能为空请重新输入。"
				read -e -p "请输入云后台添加的子网 结束地址(取值范围在1-255之间):" begin2
				fi
     		    # 生成连续的IP地址并写入文件
			for ((i=begin1;i<=begin2;i++));
        		do
        		echo "${Aduan}.${Bduan}.${Cduan}.${i}" >> ip.txt
        		done
        		echo "已生成从${Aduan}.${Bduan}.${Cduan}.${begin1}到${Aduan}.${Bduan}.${Cduan}.${begin2}的连续IP地址。" 
        		mask=255.255.255.0
                        echo -e "${Green_font_prefix}确认你的云后台添加的子网是否包含在下面的列表里,若缺少请按回车键继续添加。${Font_color_suffix} "
		        cat ip.txt
		  done
fi
rm -f $0
