#!/usr/bin/env bash
# Redmi AX6(stock layout)专用调整：在 Roc-script.sh 之后、编译之前运行(由 AX6-LibWrt.yml 调用)。
# 目的：用这个镜像"保留设置"升级后，现有配置和自定义文件保持不变。
set -Eeuo pipefail

WORKSPACE="${GITHUB_WORKSPACE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
[ -f include/kernel.mk ] || { echo "Error: run this script from the OpenWrt source root" >&2; exit 1; }

# 1) 去掉"新固件首次开机时改写已有配置"的脚本。
#    "保留设置"只是把旧配置恢复到新系统上，而新镜像自带的 /etc/uci-defaults/*.sh 仍会在首次开机全部执行。
#    991_set-network.sh 只要看到 ULA 前缀就无条件执行：
#      dhcp.lan.ra 改为 hybrid、删除 dhcpv6/ra_slaac、ra_flags 设为 none、改 RA 生命期、新增 dhcp.wan6，
#      network.wan6 的 reqaddress/reqprefix、network.lan 的 ip6assign/ip6ifaceid、删除 ULA 前缀。
#    999_auto-restart.sh 是它的收尾(重启 network/odhcpd/rpcd)。
for f in 991_set-network.sh 999_auto-restart.sh; do
  rm -f "target/linux/qualcommax/base-files/etc/uci-defaults/$f"
done
remaining="$(ls target/linux/qualcommax/base-files/etc/uci-defaults/ 2>/dev/null | grep -E '^(991_|999_)' || true)"
[ -z "$remaining" ] || { echo "::error::first-boot scripts still present: $remaining" >&2; exit 1; }
echo "removed first-boot scripts that rewrite existing network/DHCPv6 settings"

# 2) 把 files-ax6/ 打进镜像。镜像组装时它在所有软件包安装/删除之后复制，会覆盖同名文件，
#    所以 files-ax6/etc/sysupgrade.conf 会成为镜像自带的"升级保留清单"。
if [ -d "$WORKSPACE/files-ax6" ]; then
  mkdir -p files
  cp -a "$WORKSPACE/files-ax6/." files/
  echo "overlay files from files-ax6/:"
  (cd files && find . -type f | sort | sed 's/^/  /')
fi
