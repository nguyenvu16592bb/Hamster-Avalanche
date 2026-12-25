#!/bin/bash
# Dong goi APK tu hamster-tuyet-1file.html.
#   ANDROID_JAR=.../android-35/android.jar AAPT2=aapt2 DEX="d8 --min-api 24" APKSIGNER=apksigner ./build-apk.sh
# Khoa ky: hamster-tuyet.jks (mat khau trong bien KEY_PASS). Giu file nay de cap nhat ung dung ve sau.
set -e
cd "$(dirname "$0")"; W=$(mktemp -d); OUT=${OUT:-hamster-tuyet.apk}
mkdir -p $W/assets $W/cls $W/dex; cp ../hamster-tuyet-1file.html $W/assets/index.html
$AAPT2 compile --dir res -o $W/res.zip
$AAPT2 link -I "$ANDROID_JAR" --manifest AndroidManifest.xml -A $W/assets -o $W/app.apk $W/res.zip
javac -nowarn -source 8 -target 8 -cp "$ANDROID_JAR" -d $W/cls $(find java -name '*.java')
if [ -n "$DX_JAR" ]; then java -cp "$DX_JAR" com.android.dx.command.Main --dex --min-sdk-version=24 --output=$W/dex/classes.dex $W/cls
else $DEX --lib "$ANDROID_JAR" --output $W/dex $(find $W/cls -name '*.class'); fi
(cd $W/dex && zip -q ../app.apk classes.dex)
$APKSIGNER sign --ks hamster-tuyet.jks --ks-pass env:KEY_PASS --out "$OUT" $W/app.apk
rm -rf $W "$OUT.idsig"; ls -la "$OUT"
