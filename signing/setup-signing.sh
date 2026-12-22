#!/bin/bash
# 生成并安装本地自签名代码签名证书（只需执行一次）。
# 作用：让 Deck 每次重新构建后，macOS 的「辅助功能 / 输入监控」授权依然有效。
# 说明：这是本地自签，不是 Apple 开发者证书，仅用于本机开发，无法用于 App Store 或公证。
set -euo pipefail
cd "$(dirname "$0")"

IDENTITY="Deck Local Signer"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
P12_PASS="deck-local-signer"

if security find-identity -v -p codesigning 2>/dev/null | grep -q "$IDENTITY"; then
    echo "证书已存在: $IDENTITY"
    exit 0
fi

cat > qs-cert.cnf <<'EOF'
[req]
distinguished_name = dn
prompt = no
x509_extensions = v3_sign
[dn]
CN = Deck Local Signer
[v3_sign]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF

openssl req -x509 -newkey rsa:2048 -nodes \
    -keyout qs-key.pem -out qs-cert.pem -days 3650 -config qs-cert.cnf

openssl pkcs12 -export -out qs.p12 \
    -inkey qs-key.pem -in qs-cert.pem \
    -passout "pass:$P12_PASS" -name "$IDENTITY"

security import qs.p12 -k "$KEYCHAIN" -P "$P12_PASS" -T /usr/bin/codesign
security add-trusted-cert -r trustRoot -p codeSign -k "$KEYCHAIN" qs-cert.pem

echo "完成。可用身份:"
security find-identity -v -p codesigning
echo "注意: qs-key.pem / qs.p12 是本地私钥，已在 .gitignore 中排除，切勿提交到公开仓库。"
