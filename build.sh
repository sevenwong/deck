#!/bin/bash
# 编译并打包 Deck.app（不需要完整 Xcode，只需要 Command Line Tools）
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Deck.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

export MACOSX_DEPLOYMENT_TARGET=12.0
swiftc -O -swift-version 5 \
    Sources/*.swift \
    -o "$APP/Contents/MacOS/Deck"

cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/StatusIcon.pdf "$APP/Contents/Resources/StatusIcon.pdf"

# 签名策略（普通贡献者不用管，直接 ad-hoc 即可构建运行）：
#   1. 设了环境变量 DECK_SIGN_IDENTITY → 用指定证书签名
#   2. 否则检测本机的自签证书（新名 "Deck Local Signer"，兼容旧名 "QuickSwitch Local Signer"）
#      → 用它，授权可跨重建保持
#   3. 都没有 → ad-hoc 签名，能用，但每次重新构建后需重新授权辅助功能/输入监控
# 想让授权跨重建保持，跑一次 ./signing/setup-signing.sh 生成本地证书。

idents=$(security find-identity -v -p codesigning 2>/dev/null || true)
IDENTITY=""
if [ -n "${DECK_SIGN_IDENTITY:-}" ]; then
    IDENTITY="$DECK_SIGN_IDENTITY"
elif echo "$idents" | grep -q "Deck Local Signer"; then
    IDENTITY="Deck Local Signer"
elif echo "$idents" | grep -q "QuickSwitch Local Signer"; then
    IDENTITY="QuickSwitch Local Signer"
fi

if [ -n "$IDENTITY" ]; then
    codesign --force --sign "$IDENTITY" --identifier com.local.deck "$APP"
    echo "签名方式: 固定证书 ($IDENTITY)"
else
    codesign --force --sign - --identifier com.local.deck "$APP"
    echo "签名方式: ad-hoc（未找到自签证书）"
    echo "         ad-hoc 下每次重新构建后，需到 系统设置 → 隐私与安全性 重新勾选授权。"
    echo "         想让授权跨重建保持: ./signing/setup-signing.sh"
fi

echo "构建完成: $APP"
echo "安装: ditto \"$APP\" /Applications/Deck.app && open /Applications/Deck.app"
