#!/usr/bin/env bash
# 把内核 UTS_RELEASE 钉成与设备现存模块 vermagic 完全一致的字符串。
# 目标: 6.1.138-android14-11-g0c3d559bcd85-ab14529422
#   6.1.138                 <- Makefile VERSION/PATCHLEVEL/SUBLEVEL
#   -android14-11           <- CONFIG_LOCALVERSION
#   -g0c3d559bcd85-ab14529422 <- scripts/setlocalversion 固定输出
set -euo pipefail

LOCALVER="-android14-11"
SCMTAIL="-g0c3d559bcd85-ab14529422"
KROOT="${1:-kernel/common}"

cd "$KROOT"

# 1. CONFIG_LOCALVERSION 设为 -android14-11
for f in arch/arm64/configs/gki_defconfig build.config.common build.config.constants; do
  [ -f "$f" ] || continue
  if grep -q '^CONFIG_LOCALVERSION=' "$f" 2>/dev/null; then
    sed -i "s|^CONFIG_LOCALVERSION=.*|CONFIG_LOCALVERSION=\"$LOCALVER\"|" "$f"
  fi
done
if [ -f .config ]; then
  sed -i "s|^CONFIG_LOCALVERSION=.*|CONFIG_LOCALVERSION=\"$LOCALVER\"|" .config
fi
# Kleaf 使用 KMI 生成机制, 同步在 build.config.constants 里落一个显式值
if [ -f build.config.constants ] && ! grep -q '^CONFIG_LOCALVERSION=' build.config.constants; then
  printf 'CONFIG_LOCALVERSION="%s"\n' "$LOCALVER" >> build.config.constants
fi

# 2. 清掉树内 localversion-* 文件, 避免叠加
rm -f localversion-* 2>/dev/null || true

# 3. setlocalversion 只输出固定尾段
cat > scripts/setlocalversion <<'EOS'
#!/bin/sh
# pinned by CI: force-localversion.sh -- emit fixed scm tail only
printf '%s' '-g0c3d559bcd85-ab14529422'
EOS
chmod +x scripts/setlocalversion

# 4. .scmversion 置空, 防止 scm_version 再次追加
: > .scmversion

echo "[force-localversion] CONFIG_LOCALVERSION=$LOCALVER"
echo "[force-localversion] scm tail=$SCMTAIL"
echo "[force-localversion] expect UTS_RELEASE=6.1.138$LOCALVER$SCMTAIL"
