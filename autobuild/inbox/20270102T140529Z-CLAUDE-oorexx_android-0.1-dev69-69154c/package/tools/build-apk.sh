#!/bin/bash
# Build the ooRexx Android app without Gradle: aapt2, javac, d8, zipalign,
# apksigner.  usage: build-apk.sh OUT.apk
# tools/makeapp.rex calls it for an app of its own, with APPDIR: a folder that holds
# AndroidManifest.xml, app.rxa and res/ (the icon); UNSIGNED=1 leaves the signing to its owner.
# Needs: ANDROID build-tools (BT), android.jar (PLATFORM), the NDK, and an
# ooRexx Android build per ABI (ORX_x86_64, ORX_arm64_v8a) with tools/build-native.sh run.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
OUTAPK=${1:-$HERE/oorexx-android.apk}
BT=${BT:-/home/claude/android/sdk/android-16}
PLATFORM=${PLATFORM:-/home/claude/android/sdk/android-36/android.jar}
NDK=${NDK:-/home/claude/android/android-ndk-r29}
ORX_x86_64=${ORX_x86_64:-/home/claude/android/x64}
ORX_arm64_v8a=${ORX_arm64_v8a:-/home/claude/android/a64}
HOSTOUT=${HOSTOUT:-/home/claude/android/out}
W=$(mktemp -d); trap 'rm -rf $W' EXIT
echo "== resources and manifest"
if [ -n "$APPDIR" ]; then
  $BT/aapt2 compile --dir $APPDIR/res -o $W/res.zip
  $BT/aapt2 link -o $W/base.apk --manifest $APPDIR/AndroidManifest.xml -I $PLATFORM $W/res.zip
else
  $BT/aapt2 link -o $W/base.apk --manifest $HERE/AndroidManifest.xml -I $PLATFORM
fi
echo "== java"
mkdir -p $W/classes
javac -nowarn -source 8 -target 8 -bootclasspath $PLATFORM -d $W/classes $(find $HERE/java $HERE/zxing -name '*.java') 2>&1 | grep -v "^Picked up\|bootstrap class path\|warning: \[options\]\|^[0-9]* warning" || true
$BT/d8 --release --min-api 28 --lib $PLATFORM --output $W $(find $W/classes -name '*.class') 2>&1 | grep -v "^Picked up" || true
test -f $W/classes.dex
echo "== payload"
cd $W
for abi in x86_64 arm64-v8a; do
  case $abi in x86_64) T=x86_64-linux-android; O=$ORX_x86_64;; arm64-v8a) T=aarch64-linux-android; O=$ORX_arm64_v8a;; esac
  mkdir -p lib/$abi assets/rexx assets/licences
  for l in rexx rexxapi rxmath rxsock rxregexp rxchecksum rxunixsys hostemu oosockets; do cp $O/lib/lib$l.so lib/$abi/; done
  cp $NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/$T/libc++_shared.so lib/$abi/
  cp $HOSTOUT/$abi/liborxhost.so $HOSTOUT/$abi/librxcryptonative.so lib/$abi/
  # the image builder, under a name Android unpacks and lets the app run
  cp $O/bin/rexximage lib/$abi/librexximage.so
  $NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip --strip-unneeded lib/$abi/*.so
done
cp $ORX_x86_64/bin/*.cls $ORX_x86_64/bin/*.orx assets/rexx/
# the Rexx Parser's own folder: parser.cls requires files from it
cp -r $ORX_x86_64/bin/parser assets/rexx/
cp $HERE/assets/rexx/* assets/rexx/
# the ooDialog layer (as it came from ooDialog/WASM), the samples, and the page
cp $HERE/oodialog/*.cls $HERE/oodialog/oodKdeIcons.txt assets/rexx/
bash $HERE/tools/capitals.sh assets/rexx
# crypto.cls in a folder of its own, last in the search: a program's own copy goes before it
mkdir -p assets/rexx/crypto; cp $HERE/crypto/src/crypto.cls assets/rexx/crypto/
cp $HERE/crypto/src/CryptoNative.cls $HERE/crypto/src/RuntimeImplementationReference.cls assets/rexx/
cp $HERE/crypto/OpenSSL-LICENSE.txt assets/licences/
cp $HERE/zxing/LICENSE assets/licences/ZXing-LICENSE.txt; cp $HERE/zxing/NOTICE assets/licences/ZXing-NOTICE.txt
if [ -n "$APPDIR" ]; then              # (no samples and no web page in an app of its own)
  mkdir -p assets/app
  cp $APPDIR/app.rxa assets/app/app.rxa
else
  cp $HERE/samples/*.rex assets/rexx/
  mkdir -p assets/web
  cp $HERE/assets/web/* assets/web/
fi
# native libraries stored uncompressed (-0) so they can be page aligned
zip -q -r base.apk classes.dex assets
zip -q -r -0 base.apk lib
echo "== align (16 KB) and sign"
$BT/zipalign -P 16 -f 4 base.apk aligned.apk
if [ -n "$UNSIGNED" ]; then cp aligned.apk $OUTAPK; echo "not signed: $OUTAPK"; ls -la $OUTAPK; sha256sum $OUTAPK; exit 0; fi
if [ ! -f $HERE/debug.keystore ]; then
  keytool -genkeypair -keystore $HERE/debug.keystore -storepass android -keypass android -alias androiddebugkey \
    -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000 2>&1 | grep -v "^Picked up" || true
fi
$BT/apksigner sign --ks $HERE/debug.keystore --ks-pass pass:android --key-pass pass:android --out $OUTAPK aligned.apk 2>&1 | grep -v "^Picked up" || true
$BT/apksigner verify --verbose $OUTAPK 2>&1 | grep -E "Verifies|Verified using v[23]" 
$BT/zipalign -c -P 16 4 $OUTAPK && echo "zipalign check: OK"
ls -la $OUTAPK; sha256sum $OUTAPK
