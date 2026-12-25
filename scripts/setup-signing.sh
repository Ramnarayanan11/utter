#!/bin/bash
# Creates the certificate that release.sh signs Utter with. Run once.
#
# macOS remembers Accessibility access by an app's signature. Signing every release with the
# same certificate lets people keep that access after an update. This is NOT an Apple
# certificate: macOS still warns the first time someone opens a downloaded copy.
#
# Everything stays in ~/.config/utter-signing, readable only by you. Back that folder up and
# never share it. If it's lost, people have to allow Accessibility again after the next update.

set -euo pipefail
umask 077

DIR="$HOME/.config/utter-signing"
NAME="Utter Release Signing"
KEYCHAIN="$DIR/utter.keychain-db"

if [ -e "$DIR" ]; then
    echo "$DIR already exists. Nothing changed."
    exit 0
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$DIR"
PASSWORD=$(/usr/bin/openssl rand -hex 24)
printf '%s' "$PASSWORD" > "$DIR/password"

cat > "$WORK/cert.cnf" <<CNF
[req]
distinguished_name = dn
x509_extensions = v3
prompt = no
[dn]
CN = $NAME
[v3]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$WORK/cert.cnf" \
    -keyout "$WORK/key.pem" -out "$WORK/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$WORK/key.pem" -in "$WORK/cert.pem" \
    -out "$WORK/identity.p12" -passout "pass:$PASSWORD"

# A separate keychain, so your login keychain is never touched
security create-keychain -p "$PASSWORD" "$KEYCHAIN"
security import "$WORK/identity.p12" -k "$KEYCHAIN" -P "$PASSWORD" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$PASSWORD" "$KEYCHAIN" >/dev/null 2>&1
echo "Created \"$NAME\" in $DIR. Back that folder up."
