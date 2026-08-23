# Linux Network Script Toolkit

从原始 SHC 封装恢复并整理的 Linux 网络配置脚本。仓库根目录的
`install.sh` 保留原始 1–9、`t`、`s`、`0` 菜单链路，内部脚本下载地址已
切换到本仓库的 GitHub Raw 地址。

## 当前脚本

- `install.sh`：完整根入口菜单
- `scripts/auto/`：Socks5、L2TP、PPTP、HTTP、Vmess、Shadowsocks 脚本
- `scripts/autoqzd/`：自动适配虚拟子网的入口及服务脚本
- `scripts/f1/`：虚拟子网、VLAN 和辅助配置脚本

## 使用

```bash
curl -O https://raw.githubusercontent.com/win-li/linux-network-script-toolkit/main/install.sh
chmod +x install.sh
./install.sh
```

## 安全说明

这些文件是从已有二进制封装中恢复的明文版本，仅供审查、重构和授权环境使用。脚本可能修改 DNS、软件源、路由、VLAN、systemd 服务及其他系统配置，也可能下载并执行更多远程文件。

在完成代码审查、替换第三方下载地址、加入备份与回滚机制前，请勿直接在生产服务器运行。
