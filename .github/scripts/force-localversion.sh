#!/usr/bin/env bash
# 把内核 UTS_RELEASE 钉成与设备现存模块 vermagic 完全一致的字符串。
# 目标: 6.1.138-android14-11-g0c3d559bcd85-ab14529422
#   6.1.138                    <- Makefile VERSION/PATCHLEVEL/SUBLEVEL
#   -android14-11              <- CONFIG_LOCALVERSION（写入 gki_defconfig 片段）
#   -g0c3d559bcd85-ab14529422  <- scripts/setlocalversion 固定输出
#
# 注意：绝不修改 build.config.*（kleaf 会当 shell 解析，写入 CONFIG_* 会直接崩）
set -euo pipefail

LOCALVER="-android14-11"
SCMTAIL="-g0c3d559bcd85-ab14529422"
KROOT="${1:-kernel/common}"

cd "$KROOT"

# 1. 清掉树内 localversion-* 文件
rm -f localversion-* 2>/dev/null || true

# 2. 写 Kleaf defconfig 片段（gki_defconfig 与已存在的 .config）
add_cfg() {
  local f="$1"
  [ -f "$f" ] || return 0
  if grep -q '^CONFIG_LOCALVERSION=' "$f" 2>/dev/null; then
    sed -i "s|^CONFIG_LOCALVERSION=.*|CONFIG_LOCALVERSION=\"$LOCALVER\"|" "$f"
  else
    printf 'CONFIG_LOCALVERSION="%s"\n' "$LOCALVER" >> "$f"
  fi
  echo "  patched $f"
}
add_cfg arch/arm64/configs/gki_defconfig
add_cfg .config

# 3. setlocalversion 只输出固定尾段
cat > scripts/setlocalversion <<'EOS'
#!/bin/sh
# pinned by CI: force-localversion.sh -- emit fixed scm tail only
printf '%s' '-g0c3d559bcd85-ab14529422'
EOS
chmod +x scripts/setlocalversion

# 4. .scmversion 置空，防止 scm_version 再次追加重叠
: > .scmversion 2>/dev/null || true

echo "[force-localversion] CONFIG_LOCALVERSION=$LOCALVER"
echo "[force-localversion] scm tail=$SCMTAIL"
echo "[force-localversion] expect UTS_RELEASE=6.1.138$LOCALVER$SCMTAIL"
echo "[force-localversion] self-test:"
sh scripts/setlocalversion || true
echo ""