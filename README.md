# Linux Network Script Toolkit

用于整理和后续重构的一组 Linux 网络配置脚本。

## 当前脚本

- `scripts/ip.sh`：虚拟子网参数与地址配置
- `scripts/install.sh`：安装入口菜单
- `scripts/fz.sh`：VLAN 配置选择和生成
- `scripts/ss.sh`：Xray/Shadowsocks 与多 IP 网络配置
- `scripts/fzcz.sh`：根据 VLAN 配置创建网络接口

## 安全说明

这些文件是从已有二进制封装中恢复的明文版本，仅供审查、重构和授权环境使用。脚本可能修改 DNS、软件源、路由、VLAN、systemd 服务及其他系统配置，也可能下载并执行更多远程文件。

在完成代码审查、替换第三方下载地址、加入备份与回滚机制前，请勿直接在生产服务器运行。

