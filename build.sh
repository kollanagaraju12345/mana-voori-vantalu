#!/usr/bin/env bash
set -e

mkdir -p /tmp/mvv /tmp/mvv-apks
cd /tmp/mvv

wget -q https://services.gradle.org/distributions/gradle-8.7-bin.zip
unzip -q gradle-8.7-bin.zip
export PATH="$PWD/gradle-8.7/bin:$PATH"

keytool -genkey -v -keystore release.keystore -alias mvvkey \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass mvvpass123 -keypass mvvpass123 \
  -dname "CN=MVV, OU=App, O=MVV, L=Bobbili, S=AP, C=IN"

build_app() {
  LIVE_URL=$1
  PKG=$2
  APP_NAME=$3
  OUT_APK=$4

  echo "=== Building $APP_NAME ($LIVE_URL) ==="
  rm -rf proj
  mkdir -p proj/app/src/main/java/com/mvv/app
  mkdir -p proj/app/src/main/res/values
  mkdir -p proj/app/src/main/res/drawable

  cat << 'EOF' > proj/settings.gradle
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = 'MVV'
include ':app'
EOF

  cat << 'EOF' > proj/build.gradle
plugins { id 'com.android.application' version '8.3.2' apply false }
EOF

  cat << 'EOF' > proj/gradle.properties
org.gradle.jvmargs=-Xmx2048m
android.useAndroidX=true
EOF

  cat << EOF > proj/app/build.gradle
plugins { id 'com.android.application' }
android {
  namespace 'com.mvv.app'
  compileSdk 34
  defaultConfig {
    applicationId "$PKG"
    minSdk 23
    targetSdk 34
    versionCode 2
    versionName "2.0.0"
  }
  signingConfigs {
    release {
      storeFile file("/tmp/mvv/release.keystore")
      storePassword "mvvpass123"
      keyAlias "mvvkey"
      keyPassword "mvvpass123"
    }
  }
  buildTypes {
    release {
      minifyEnabled false
      signingConfig signingConfigs.release
    }
  }
  compileOptions {
    sourceCompatibility JavaVersion.VERSION_17
    targetCompatibility JavaVersion.VERSION_17
  }
}
dependencies {
  implementation 'androidx.appcompat:appcompat:1.6.1'
}
EOF

  printf "<resources><string name=\"app_name\">%s</string></resources>\n" "$APP_NAME" > proj/app/src/main/res/values/strings.xml

  cat << 'EOF' > proj/app/src/main/res/drawable/ic_launcher.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
  <path android:fillColor="#EA580C" android:pathData="M0,0h108v108h-108z"/>
  <path android:fillColor="#FFFFFF" android:pathData="M24,54c0,16.57 13.43,30 30,30s30,-13.43 30,-30H24z"/>
  <path android:fillColor="#FED7AA" android:pathData="M34,46h40v4h-40z"/>
</vector>
EOF

  cat << 'EOF' > proj/app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
  <queries>
    <package android:name="com.whatsapp" />
    <package android:name="com.whatsapp.w4b" />
    <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>
    <intent><action android:name="android.intent.action.DIAL" /><data android:scheme="tel" /></intent>
  </queries>
  <application android:allowBackup="true" android:icon="@drawable/ic_launcher" android:label="@string/app_name" android:usesCleartextTraffic="true" android:theme="@style/Theme.AppCompat.Light.NoActionBar">
    <activity android:name=".MainActivity" android:exported="true" android:configChanges="orientation|screenSize|keyboardHidden">
      <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
      </intent-filter>
    </activity>
  </application>
</manifest>
EOF

  cat << EOF > proj/app/src/main/java/com/mvv/app/MainActivity.java
package com.mvv.app;

import android.Manifest;
import android.annotation.SuppressLint;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.GeolocationPermissions;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.activity.OnBackPressedCallback;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

public class MainActivity extends AppCompatActivity {
  private WebView webView;
  private static final String HOME_URL = "$LIVE_URL";

  @SuppressLint("SetJavaScriptEnabled")
  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    getWindow().setStatusBarColor(Color.parseColor("#EA580C"));
    webView = new WebView(this);
    setContentView(webView);

    WebSettings s = webView.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setDatabaseEnabled(true);
    s.setGeolocationEnabled(true);
    s.setCacheMode(WebSettings.LOAD_NO_CACHE);

    if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
      ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION}, 101);
    }

    webView.setWebChromeClient(new WebChromeClient() {
      @Override
      public void onGeolocationPermissionsShowPrompt(String origin, GeolocationPermissions.Callback cb) {
        cb.invoke(origin, true, false);
      }
    });

    webView.setWebViewClient(new WebViewClient() {
      @Override
      public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest req) {
        Uri uri = req.getUrl();
        String url = uri.toString();
        if (url.startsWith("https://kollanagaraju12345.github.io/mana-voori-vantalu/")) {
          return false;
        }
        try { startActivity(new Intent(Intent.ACTION_VIEW, uri)); } catch (Exception ignored) {}
        return true;
      }
    });

    getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
      @Override
      public void handleOnBackPressed() {
        if (webView.canGoBack()) webView.goBack(); else finish();
      }
    });

    webView.loadUrl(HOME_URL);
  }
}
EOF

  cd proj
  gradle assembleRelease --no-daemon
  cp app/build/outputs/apk/release/app-release.apk "/tmp/mvv-apks/$OUT_APK"
  cd /tmp/mvv
}

build_app "https://kollanagaraju12345.github.io/mana-voori-vantalu/customer/" "com.manavoorivantalu.customer" "Mana Voori Vantalu" "1-ManaVooriVantalu-Customer.apk"
build_app "https://kollanagaraju12345.github.io/mana-voori-vantalu/admin/"    "com.manavoorivantalu.admin"    "MVV Admin"          "2-MVV-Admin.apk"
build_app "https://kollanagaraju12345.github.io/mana-voori-vantalu/hotel/"    "com.manavoorivantalu.hotel"    "MVV Hotel"          "3-MVV-Hotel.apk"
build_app "https://kollanagaraju12345.github.io/mana-voori-vantalu/rider/"    "com.manavoorivantalu.rider"    "MVV Rider"          "4-MVV-Rider.apk"

ls -lh /tmp/mvv-apks/
