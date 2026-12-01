#!/usr/bin/env bash
# 把内核 UTS_RELEASE 钉成与设备现存模块 vermagic 完全一致的字符串。
# 目标: 6.1.157-android14-11-g14047afecd8b-ab16012876
#   6.1.157                              <- 源码 Makefile SUBLEVEL
#   -android14-11-g14047afecd8b-ab16012876  <- scripts/setlocalversion 固定输出
#
# 说明：CONFIG_LOCALVERSION 在本流水线里会被 kleaf/olddefconfig 覆盖，
# 所以版本尾段全部由 setlocalversion 固定产出，不依赖 .config。
set -euo pipefail

LOCALVER=""
SCMTAIL="-android14-11-g14047afecd8b-ab16012876"
KROOT="${1:-kernel/common}"

cd "$KROOT"

rm -f localversion-* 2>/dev/null || true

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

cat > scripts/setlocalversion <<EOS2
#!/bin/sh
# pinned by CI: force-localversion.sh -- emit fixed scm tail only
printf '%s' '$SCMTAIL'
EOS2
chmod +x scripts/setlocalversion

: > .scmversion 2>/dev/null || true

echo "[force-localversion] CONFIG_LOCALVERSION=$LOCALVER"
echo "[force-localversion] scm tail=$SCMTAIL"
echo "[force-localversion] expect UTS_RELEASE=6.1.157$SCMTAIL"
echo "[force-localversion] self-test:"
sh scripts/setlocalversion || true
echo ""
