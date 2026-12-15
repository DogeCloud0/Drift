#!/bin/bash
set -eu
cd "$(dirname "$0")"
export PATH="$JAVA_HOME/bin:$BT:$PATH"
out=$(mktemp -d)
mkdir "$out/classes"
aapt2 compile --dir res -o "$out/res.zip"
aapt2 link -I "$ANDROID_JAR" --manifest AndroidManifest.xml -A assets -o "$out/app.apk" "$out/res.zip"
javac -encoding UTF-8 -source 8 -target 8 -classpath "$ANDROID_JAR" -d "$out/classes" src/*.java
d8 --min-api 26 --lib "$ANDROID_JAR" --output "$out" "$out"/classes/app/drift/mockgps/*.class
(cd "$out"; zip -q app.apk classes.dex)
zipalign -f 4 "$out/app.apk" "$out/aligned.apk"
apksigner sign --ks "$KEYSTORE" --ks-pass file:"$PASSFILE" --out Drift-Android.apk "$out/aligned.apk"
apksigner verify --verbose Drift-Android.apk
