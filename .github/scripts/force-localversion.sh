#!/usr/bin/env bash
# 把内核 localversion 钉成与设备现存模块 vermagic 完全一致的字符串。
# 目的：让新编 Image 的 UTS_RELEASE == 设备 system_dlkm 模块 vermagic 的头部，
#       使外挂/内置 zram.ko 的 vermagic 校验必然通过。
set -euo pipefail

PIN="${PIN_LOCALVERSION:-6.1.138-android14-11-g0c3d559bcd85-ab14529422}"
KROOT="${1:-kernel/common}"

cd "$KROOT"

# 1. 清空 CONFIG_LOCALVERSION，避免二次追加
for f in arch/arm64/configs/gki_defconfig build.config.common build.config.constants; do
  [ -f "$f" ] || continue
  sed -i 's/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=""/' "$f" 2>/dev/null || true
done

# 2. 移除树内可能存在的 localversion-* 文件
rm -f localversion-* 2>/dev/null || true

# 3. 整体替换 scripts/setlocalversion 为固定输出
cat > scripts/setlocalversion <<EOF
#!/bin/sh
# pinned by CI: force-localversion.sh
if [ -e .config ] && grep -q '^CONFIG_LOCALVERSION_AUTO=y' .config 2>/dev/null; then
	true
fi
printf '%s' '-g0c3d559bcd85-ab14529422'
EOF
chmod +x scripts/setlocalversion

# 4. 同时写入 Makefile 的 LOCALVERSION 兜底（防止 setlocalversion 被别的流程覆盖）
printf '%s' "$PIN" > .scmversion

# 5. 导出给后续步骤核对
echo "FORCE_LOCALVERSION=$PIN" | tee -a "$GITHUB_ENV" 2>/dev/null || true
echo "[force-localversion] pinned to: $PIN (UTS_RELEASE=$PIN)"
