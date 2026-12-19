#!/bin/bash
# flutter create এর পরে Android ফাইল ঠিক করে (ইন্টারনেট, ম্যাপ কী, বাংলা নাম, minSdk)
set -e
M=android/app/src/main/AndroidManifest.xml
sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent><intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent></queries>\n    <application#' $M
sed -i "s#</application>#    <meta-data android:name=\"com.google.android.geo.API_KEY\" android:value=\"${MAPS_API_KEY:-MISSING_KEY}\"/>\n    </application>#" $M
sed -i 's#android:label="[^"]*"#android:label="শাহজাদপুর আড়ৎ খুঁজুন"#' $M
for g in android/app/build.gradle android/app/build.gradle.kts; do
  [ -f $g ] && sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 23/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' $g
done
echo "patched"
