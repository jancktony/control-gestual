#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
sdk=${ANDROID_HOME:?}
bt=${BT:-$sdk/build-tools/35.0.0}
platform=${PLATFORM:-$sdk/platforms/android-35/android.jar}
out=$(mktemp -d)
mkdir -p "$out/classes" "$out/lib"
for name in tensorflow-lite tensorflow-lite-api; do
  curl -fsSL "https://repo.maven.apache.org/maven2/org/tensorflow/$name/2.16.1/$name-2.16.1.aar" -o "$out/$name.aar"
  unzip -qo "$out/$name.aar" -d "$out/$name"
done
cp -r "$out/tensorflow-lite/jni/"* "$out/lib/"
"$bt/aapt2" compile --dir res -o "$out/res.zip"
"$bt/aapt2" link -I "$platform" --manifest AndroidManifest.xml -A assets -o "$out/base.apk" --java "$out" "$out/res.zip"
java com.sun.tools.javac.Main -source 8 -target 8 -bootclasspath "$platform:$bt/core-lambda-stubs.jar" -cp "$out/tensorflow-lite/classes.jar:$out/tensorflow-lite-api/classes.jar" -d "$out/classes" src/*.java "$out/co/brisa/manos/R.java"
(cd "$out/classes" && zip -qr ../app.jar .)
"$bt/d8" --min-api 26 --lib "$platform" --output "$out" "$out/app.jar" "$out"/tensorflow*/classes.jar
(cd "$out" && zip -qr base.apk classes*.dex lib)
"$bt/zipalign" -f -p 4 "$out/base.apk" "$out/aligned.apk"
key=${KEYSTORE:-$out/test.jks}
if [ ! -f "$key" ]; then keytool -genkeypair -keystore "$key" -alias brisa -keyalg RSA -validity 3650 -storepass android -dname CN=Brisa; fi
"$bt/apksigner" sign --ks "$key" --ks-pass pass:android --out Brisa.apk "$out/aligned.apk"
"$bt/apksigner" verify --verbose Brisa.apk
