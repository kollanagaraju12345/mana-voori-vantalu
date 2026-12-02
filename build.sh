#!/usr/bin/env bash
set -euo pipefail

# AGP 8.2.2 needs Gradle 8.x (8.5 is safe). Runner's default Gradle is 9.x -> processReleaseResources error
GRADLE_VERSION="8.5"
GRADLE_HOME_DIR="/tmp/gradle-dist/gradle-$GRADLE_VERSION"
if [ ! -x "$GRADLE_HOME_DIR/bin/gradle" ]; then
  mkdir -p /tmp/gradle-dist
  curl -fsSL "https://services.gradle.org/distributions/gradle-$GRADLE_VERSION-bin.zip" -o /tmp/gradle-dist/gradle.zip
  unzip -q -o /tmp/gradle-dist/gradle.zip -d /tmp/gradle-dist
fi
GRADLE_BIN="$GRADLE_HOME_DIR/bin/gradle"
"$GRADLE_BIN" --version

OUT_DIR="/tmp/mvv-apks"
AAB_DIR="/tmp/mvv-aabs"
rm -rf "$OUT_DIR" "$AAB_DIR"
mkdir -p "$OUT_DIR" "$AAB_DIR"

BASE_URL="https://kollanagaraju12345.github.io/mana-voori-vantalu"
GS_JSON="$(pwd)/google-services.json"

build_app() {
  local APP_KEY="$1"
  local APP_NAME="$2"
  local PKG_NAME="$3"
  local TARGET_URL="$4"
  local ROLE_UPPER="$5"

  echo "=========================================="
  echo "Building $APP_NAME ($PKG_NAME)..."
  echo "=========================================="

  local WORK="/tmp/build-$APP_KEY"
  rm -rf "$WORK"
  mkdir -p "$WORK/app/src/main/java/${PKG_NAME//./\/}" "$WORK/app/src/main/res/values"

  cp "$GS_JSON" "$WORK/app/google-services.json"

  cat > "$WORK/gradle.properties" <<EOF
android.useAndroidX=true
org.gradle.jvmargs=-Xmx2g -Dfile.encoding=UTF-8
EOF

  cat > "$WORK/settings.gradle" <<EOF
pluginManagement {
  repositories {
    google()
    mavenCentral()
    gradlePluginPortal()
  }
}
dependencyResolutionManagement {
  repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
  repositories {
    google()
    mavenCentral()
  }
}
rootProject.name = "$APP_KEY"
include ':app'
EOF

  cat > "$WORK/build.gradle" <<EOF
plugins {
  id 'com.android.application' version '8.2.2' apply false
  id 'org.jetbrains.kotlin.android' version '1.9.22' apply false
  id 'com.google.gms.google-services' version '4.4.1' apply false
}
EOF

  cat > "$WORK/app/build.gradle" <<EOF
plugins {
  id 'com.android.application'
  id 'org.jetbrains.kotlin.android'
  id 'com.google.gms.google-services'
}

android {
  namespace "$PKG_NAME"
  compileSdk 34

  defaultConfig {
    applicationId "$PKG_NAME"
    minSdk 24
    targetSdk 34
    versionCode 3
    versionName "2.0.1"
  }

  buildTypes {
    release {
      minifyEnabled false
      signingConfig signingConfigs.debug
    }
  }
  compileOptions {
    sourceCompatibility JavaVersion.VERSION_17
    targetCompatibility JavaVersion.VERSION_17
  }
  kotlinOptions {
    jvmTarget = '17'
  }
}

dependencies {
  implementation 'androidx.core:core-ktx:1.12.0'
  implementation 'androidx.appcompat:appcompat:1.6.1'
  implementation platform('com.google.firebase:firebase-bom:32.7.4')
  implementation 'com.google.firebase:firebase-messaging-ktx'
}
EOF

  cat > "$WORK/app/src/main/res/values/strings.xml" <<EOF
<resources>
  <string name="app_name">$APP_NAME</string>
</resources>
EOF

  cat > "$WORK/app/src/main/AndroidManifest.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
  <uses-permission android:name="android.permission.VIBRATE" />

  <application
    android:allowBackup="true"
    android:label="@string/app_name"
    android:supportsRtl="true"
    android:theme="@style/Theme.AppCompat.Light.NoActionBar"
    android:usesCleartextTraffic="true">

    <meta-data
      android:name="com.google.firebase.messaging.default_notification_channel_id"
      android:value="mvv_orders_channel" />

    <activity
      android:name=".MainActivity"
      android:exported="true"
      android:configChanges="orientation|screenSize|keyboardHidden">
      <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
      </intent-filter>
    </activity>

    <service
      android:name=".MyFirebaseMessagingService"
      android:exported="false">
      <intent-filter>
        <action android:name="com.google.firebase.MESSAGING_EVENT" />
      </intent-filter>
    </service>
  </application>
</manifest>
EOF

  local JAVA_DIR="$WORK/app/src/main/java/${PKG_NAME//./\/}"

  cat > "$JAVA_DIR/MyFirebaseMessagingService.kt" <<EOF
package $PKG_NAME

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

class MyFirebaseMessagingService : FirebaseMessagingService() {

  override fun onNewToken(token: String) {
    super.onNewToken(token)
    getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE)
      .edit()
      .putString("fcm_token", token)
      .apply()
  }

  override fun onMessageReceived(remoteMessage: RemoteMessage) {
    super.onMessageReceived(remoteMessage)
    val title = remoteMessage.notification?.title ?: remoteMessage.data["title"] ?: "$APP_NAME"
    val body = remoteMessage.notification?.body ?: remoteMessage.data["body"] ?: "New update received!"
    showNotification(title, body)
  }

  private fun showNotification(title: String, body: String) {
    val channelId = "mvv_orders_channel"
    val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(
        channelId,
        "Order Alerts",
        NotificationManager.IMPORTANCE_HIGH
      ).apply {
        description = "Instant food order and delivery alerts"
        enableVibration(true)
      }
      manager.createNotificationChannel(channel)
    }

    val intent = Intent(this, MainActivity::class.java).apply {
      flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
    }
    val pendingIntent = PendingIntent.getActivity(
      this, 0, intent,
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    val notification = NotificationCompat.Builder(this, channelId)
      .setSmallIcon(android.R.drawable.ic_dialog_info)
      .setContentTitle(title)
      .setContentText(body)
      .setAutoCancel(true)
      .setSound(soundUri)
      .setPriority(NotificationCompat.PRIORITY_HIGH)
      .setContentIntent(pendingIntent)
      .build()

    manager.notify(System.currentTimeMillis().toInt(), notification)
  }
}
EOF

  cat > "$JAVA_DIR/MainActivity.kt" <<EOF
package $PKG_NAME

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.webkit.*
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.firebase.messaging.FirebaseMessaging

class MainActivity : AppCompatActivity() {
  private lateinit var webView: WebView

  @SuppressLint("SetJavaScriptEnabled")
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val ch = NotificationChannel("mvv_orders_channel", "Order Alerts", NotificationManager.IMPORTANCE_HIGH).apply {
        enableVibration(true)
      }
      (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(ch)
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 101)
      }
    }

    FirebaseMessaging.getInstance().token.addOnSuccessListener { token ->
      getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE).edit().putString("fcm_token", token).apply()
      runOnUiThread {
        if (::webView.isInitialized) {
          webView.evaluateJavascript("window.MVV_FCM_TOKEN = '\$token';", null)
        }
      }
    }

    webView = WebView(this)
    setContentView(webView)

    webView.settings.apply {
      javaScriptEnabled = true
      domStorageEnabled = true
      databaseEnabled = true
      setGeolocationEnabled(true)
      mediaPlaybackRequiresUserGesture = false
      cacheMode = WebSettings.LOAD_DEFAULT
    }

    webView.addJavascriptInterface(object {
      @JavascriptInterface
      fun getFcmToken(): String {
        return getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE).getString("fcm_token", "") ?: ""
      }
    }, "AndroidFcm")

    webView.webChromeClient = object : WebChromeClient() {
      override fun onGeolocationPermissionsShowPrompt(origin: String?, callback: GeolocationPermissions.Callback?) {
        callback?.invoke(origin, true, false)
      }
    }

    webView.webViewClient = object : WebViewClient() {
      override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
        val url = request?.url?.toString() ?: return false
        if (url.startsWith("tel:") || url.startsWith("whatsapp:") || url.startsWith("upi:") || url.contains("wa.me") || url.contains("maps.google")) {
          try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (_: Exception) {}
          return true
        }
        return false
      }

      override fun onPageFinished(view: WebView?, url: String?) {
        super.onPageFinished(view, url)
        val injectJs = """
          (function(){
            function getClient() {
              if (typeof db !== 'undefined' && db && db.rpc) return db;
              if (typeof sb !== 'undefined' && sb && sb.rpc) return sb;
              if (typeof supabaseClient !== 'undefined' && supabaseClient && supabaseClient.rpc) return supabaseClient;
              if (typeof supabase !== 'undefined' && supabase && supabase.rpc) return supabase;
              for (var k in window) {
                try {
                  if (window[k] && typeof window[k] === 'object' && typeof window[k].rpc === 'function' && typeof window[k].from === 'function') {
                    return window[k];
                  }
                } catch (e) {}
              }
              return null;
            }
            function sendTok() {
              var tok = window.MVV_FCM_TOKEN || (window.AndroidFcm ? window.AndroidFcm.getFcmToken() : '');
              if (!tok) return;
              window.MVV_FCM_TOKEN = tok;
              var client = getClient();
              if (!client) return;
              var role = '$ROLE_UPPER';
              var eid = '';
              if (role === 'CUSTOMER') { var c = JSON.parse(localStorage.getItem('kfd_customer') || 'null'); eid = c && (c.id || c.phone) ? (c.id || c.phone) : ''; }
              if (role === 'HOTEL') { var h = JSON.parse(localStorage.getItem('mvv_hotel_session') || 'null'); eid = h && (h.id || h.hotel_id) ? (h.id || h.hotel_id) : ''; }
              if (role === 'RIDER') { var r = JSON.parse(localStorage.getItem('mvv_rider_session') || 'null'); eid = r && (r.id || r.rider_id) ? (r.id || r.rider_id) : ''; }
              if (role === 'ADMIN') { eid = 'ADMIN_MASTER'; }
              if (eid) {
                client.rpc('save_fcm_token', { p_role: role, p_entity_id: String(eid), p_fcm_token: tok });
              }
            }
            sendTok();
            setInterval(sendTok, 5000);
          })();
        """.trimIndent()
        view?.evaluateJavascript(injectJs, null)
      }
    }

    webView.loadUrl("$TARGET_URL")

    onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
      override fun handleOnBackPressed() {
        if (webView.canGoBack()) webView.goBack() else finish()
      }
    })
  }
}
EOF

  (cd "$WORK" && "$GRADLE_BIN" assembleRelease bundleRelease --no-daemon)
  cp "$WORK/app/build/outputs/apk/release/app-release.apk" "$OUT_DIR/ManaVooriVantalu-${APP_KEY}.apk"
  cp "$WORK/app/build/outputs/bundle/release/app-release.aab" "$AAB_DIR/ManaVooriVantalu-${APP_KEY}.aab"
}

build_app "customer" "Mana Voori Vantalu" "com.manavoorivantalu.customer" "$BASE_URL/customer/" "CUSTOMER"
build_app "hotel" "MVV Hotel Partner" "com.manavoorivantalu.hotel" "$BASE_URL/hotel/" "HOTEL"
build_app "rider" "MVV Delivery Partner" "com.manavoorivantalu.rider" "$BASE_URL/rider/" "RIDER"
build_app "admin" "MVV Admin Master" "com.manavoorivantalu.admin" "$BASE_URL/admin/" "ADMIN"

echo "All 4 APKs and 4 Play Store AABs built successfully!"
