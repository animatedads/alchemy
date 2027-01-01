#!/bin/bash
# sign.sh: sign an app with your own key, on your own machine.  The first run makes the key.
#   bash sign.sh APP-unsigned.apk APP.apk
# Needs Java (keytool) and apksigner.jar beside this file, or APKSIGNER=its place
# (it is in Google's Android build-tools, lib/apksigner.jar).
# KEY  the key file; else rasenfalcon-apps.p12 in your own folder (~)
# WHO  the name in the certificate, which anybody can read; else CN=Rasen Falcon
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -e
IN=$1; OUT=$2
[ -f "$IN" ] && [ -n "$OUT" ] || { echo "usage: bash sign.sh APP-unsigned.apk APP.apk"; exit 1; }
KEY=${KEY:-$HOME/rasenfalcon-apps.p12}; WHO=${WHO:-CN=Rasen Falcon}
JAR=${APKSIGNER:-$(cd "$(dirname "$0")" && pwd)/apksigner.jar}
command -v keytool >/dev/null && command -v java >/dev/null || { echo "STOPPED: Java is not installed"; exit 1; }
[ -f "$JAR" ] || { echo "STOPPED: there is no $JAR"; exit 1; }
if [ ! -f "$KEY" ]; then
  echo "There is no key yet.  One is made now: $KEY"
  read -rsp "New password, 6 characters or more: " KEYPASS; echo
  read -rsp "The same again: " AGAIN; echo
  [ "$KEYPASS" = "$AGAIN" ] || { echo "STOPPED: they differ, nothing was made"; exit 1; }
  [ ${#KEYPASS} -ge 6 ] || { echo "STOPPED: too short, nothing was made"; exit 1; }
  export KEYPASS
  (umask 077; keytool -genkeypair -storetype PKCS12 -keystore "$KEY" -storepass:env KEYPASS -alias apps -dname "$WHO" -keyalg RSA -keysize 4096 -validity 10950)
  echo "Made.  Keep a copy of the key file and its password somewhere else:"
  echo "without both, nobody can ever update an app that was signed with it."
else
  read -rsp "Password of $KEY: " KEYPASS; echo
  export KEYPASS
fi
java -jar "$JAR" sign --ks "$KEY" --ks-key-alias apps --ks-pass env:KEYPASS --out "$OUT" "$IN"
java -jar "$JAR" verify --print-certs "$OUT" | grep -i "SHA-256 digest" | head -1
echo "signed: $OUT"
