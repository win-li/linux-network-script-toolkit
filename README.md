# Linux Network Service Toolkit

一套独立实现的 Linux 网络服务部署工具。当前入口不依赖原站序列号、广告接口、远程开关或来源不明的二进制文件。

核心模式为一台服务器最多绑定 10 个 IPv4 地址，并按实际检测到的独立公网出口生成对应数量的账号或连接配置。检测到几个有效独立出口就配置几组，不会因为不足 10 个而停止；无法验证或重复使用同一公网出口的本地地址会被跳过。

## 服务与开源组件

- Socks5：Dante
- HTTP 代理：Squid
- L2TP/IPsec：strongSwan + xl2tpd
- PPTP：pptpd（只用于旧设备兼容，不建议用于敏感通信）
- VMess：Xray-core 官方安装源
- Shadowsocks：Xray-core
- 虚拟子网：自定义地址、同网段候选地址自动配置、保存后重新应用
- VLAN：Linux 802.1Q 运行时配置

## 使用

```bash
curl -O https://win-li-linux-network-scripts-hk-20260823.oss-cn-hongkong.aliyuncs.com/install.sh
chmod +x install.sh
./install.sh
```

安装程序要求 root 权限，会安装系统软件包、写入服务配置、启动 systemd 服务，并可能调整防火墙、IP 转发和 NAT。建议先在测试服务器验证。

## 支持范围

- Socks5、HTTP：Ubuntu/Debian；RHEL 系在发行版提供相应软件包时可用。
- L2TP/IPsec、PPTP：当前独立实现支持 Ubuntu/Debian。
- VMess：使用 XTLS/Xray-install 官方脚本。

历史恢复脚本仍保存在 `scripts/auto`、`scripts/autoqzd` 和 `scripts/f1` 中，仅供审计，不再由根入口调用。新的运行链路位于 `scripts/clean`。
