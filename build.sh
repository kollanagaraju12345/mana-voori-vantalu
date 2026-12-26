#!/usr/bin/env bash
set -euo pipefail
trap 'rm -f /tmp/mvv-release.jks' EXIT

GRADLE_VERSION="8.5"
GRADLE_HOME_DIR="/tmp/gradle-dist/gradle-$GRADLE_VERSION"
if [ ! -x "$GRADLE_HOME_DIR/bin/gradle" ]; then
  mkdir -p /tmp/gradle-dist
  curl -fsSL "https://services.gradle.org/distributions/gradle-$GRADLE_VERSION-bin.zip" -o /tmp/gradle-dist/gradle.zip
  curl -fsSL "https://services.gradle.org/distributions/gradle-$GRADLE_VERSION-bin.zip.sha256" -o /tmp/gradle-dist/gradle.zip.sha256
  echo "$(cat /tmp/gradle-dist/gradle.zip.sha256)  /tmp/gradle-dist/gradle.zip" | sha256sum -c -
  unzip -q -o /tmp/gradle-dist/gradle.zip -d /tmp/gradle-dist
fi
GRADLE_BIN="$GRADLE_HOME_DIR/bin/gradle"

OUT_DIR="/tmp/mvv-apks"
AAB_DIR="/tmp/mvv-aabs"
rm -rf "$OUT_DIR" "$AAB_DIR"
mkdir -p "$OUT_DIR" "$AAB_DIR"

BUILD_NUM="${GITHUB_RUN_NUMBER:-1}"
APP_VER_CODE=$((200 + BUILD_NUM))
APP_VER_NAME="2.7.$BUILD_NUM"

KEYSTORE_PATH="/tmp/mvv-release.jks"
if [ -f "$(pwd)/mvv-release.jks" ]; then
  cp "$(pwd)/mvv-release.jks" "$KEYSTORE_PATH"
elif [ -n "${MVV_KEYSTORE_B64:-}" ]; then
  printf '%s' "$MVV_KEYSTORE_B64" | tr -d '\r\n ' | base64 -d > "$KEYSTORE_PATH"
else
  cat <<'EOF_KEYSTORE' | base64 -d > "$KEYSTORE_PATH"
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
EOF_KEYSTORE
fi

BASE_URL="${MVV_BASE_URL:-https://kollanagaraju12345.github.io/mana-voori-vantalu}"
GS_JSON="$(pwd)/google-services.json"
REPO_DIR="$(pwd)"

echo "Files in repo root:"
ls -la "$REPO_DIR"

python3 -c "import PIL" 2>/dev/null || pip install -q pillow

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
  mkdir -p "$WORK/app/src/main/java/${PKG_NAME//./\/}" "$WORK/app/src/main/res/values" "$WORK/app/src/main/res/xml" "$WORK/app/src/main/res/drawable" "$WORK/app/src/main/res/drawable" "$WORK/app/src/main/res/mipmap-anydpi-v26"

  cp "$GS_JSON" "$WORK/app/google-services.json"

  local ICON_ATTRS=""
  local FOUND_LOGO
  FOUND_LOGO=$(REPO_DIR="$REPO_DIR" APP_KEY="$APP_KEY" python3 - <<'PYEOF'
import os

repo = os.environ["REPO_DIR"]
key = os.environ["APP_KEY"].lower()
valid_exts = (".png", ".jpg", ".jpeg", ".webp")

all_images = []
for root, dirs, files in os.walk(repo):
    dirs[:] = [d for d in dirs if not d.startswith(".")]
    for f in sorted(files):
        if f.lower().endswith(valid_exts):
            full = os.path.join(root, f)
            rel = os.path.relpath(full, repo).replace("\\", "/").lower()
            all_images.append((rel, f.lower(), full))

# Priority 1: root file starting with logo_<key> (supports logo_hotel.png, logo_hotel.png.png, etc.)
for rel, fl, full in all_images:
    if "/" not in rel and fl.startswith(f"logo_{key}"):
        print(full)
        raise SystemExit(0)

# Priority 2: any file anywhere containing both "logo" and <key>
for rel, fl, full in all_images:
    if "logo" in rel and key in rel:
        print(full)
        raise SystemExit(0)

# Priority 3: any image matching <key>
for rel, fl, full in all_images:
    if key in rel:
        print(full)
        raise SystemExit(0)

# Priority 4: fallback to any logo* image in repo
for rel, fl, full in all_images:
    if "logo" in fl:
        print(full)
        raise SystemExit(0)
PYEOF
)

  if [ -n "$FOUND_LOGO" ] && [ -f "$FOUND_LOGO" ]; then
    echo "Using logo for $APP_KEY: $FOUND_LOGO"
    ICON_ATTRS='android:icon="@mipmap/ic_launcher"
    android:roundIcon="@mipmap/ic_launcher_round"'
    WORK_DIR="$WORK" LOGO_FILE="$FOUND_LOGO" python3 - <<'PYEOF'
import os
from PIL import Image

img = Image.open(os.environ["LOGO_FILE"]).convert("RGBA")
w, h = img.size
if w != h:
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    img = img.crop((left, top, left + side, top + side))

densities = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
work = os.environ["WORK_DIR"]
for folder, size in densities.items():
    out_dir = os.path.join(work, "app", "src", "main", "res", folder)
    os.makedirs(out_dir, exist_ok=True)
    resized = img.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(os.path.join(out_dir, "ic_launcher.png"), "PNG")
    resized.save(os.path.join(out_dir, "ic_launcher_round.png"), "PNG")

    fg_size = int(size * 108 / 48)
    inner_size = int(fg_size * 0.72)
    fg_canvas = Image.new("RGBA", (fg_size, fg_size), (0, 0, 0, 0))
    inner = img.resize((inner_size, inner_size), Image.Resampling.LANCZOS)
    offset = (fg_size - inner_size) // 2
    fg_canvas.paste(inner, (offset, offset), inner)
    fg_canvas.save(os.path.join(out_dir, "ic_launcher_foreground.png"), "PNG")

# Dedicated plain PNG for notification large icon (avoids adaptive-icon XML decode issues)
nodpi_dir = os.path.join(work, "app", "src", "main", "res", "drawable")
os.makedirs(nodpi_dir, exist_ok=True)
img.resize((256, 256), Image.Resampling.LANCZOS).save(
    os.path.join(nodpi_dir, "notif_logo.png"), "PNG"
)
PYEOF

    cat > "$WORK/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/mvv_accent" />
  <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
EOF

    cat > "$WORK/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/mvv_accent" />
  <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
EOF
  else
    echo "WARNING: No logo image found for $APP_KEY in $REPO_DIR"
  fi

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
    versionCode $APP_VER_CODE
    versionName "$APP_VER_NAME"
  }

  signingConfigs {
    release {
      storeFile file("$KEYSTORE_PATH")
      storePassword(System.getenv("MVV_KEYSTORE_PASS") ?: "mvv2026release")
      keyAlias(System.getenv("MVV_KEY_ALIAS") ?: "mvvkey")
      keyPassword(System.getenv("MVV_KEY_PASS") ?: "mvv2026release")
    }
  }

  buildTypes {
    release {
      minifyEnabled false
      shrinkResources false
      signingConfig signingConfigs.release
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

  cat > "$WORK/app/src/main/res/values/colors.xml" <<EOF
<resources>
  <color name="mvv_accent">#EA580C</color>
</resources>
EOF

  cat > "$WORK/app/src/main/res/drawable/ic_stat_notify.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
  <path
      android:fillColor="#FFFFFF"
      android:pathData="M12,3C7.58,3 4,6.58 4,11v1h16v-1C20,6.58 16.42,3 12,3zM3,14c0,3.87 3.13,7 7,7h4c3.87,0 7,-3.13 7,-7H3z"/>
</vector>
EOF

  cat > "$WORK/app/src/main/res/xml/file_paths.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<paths>
  <cache-path name="cache" path="." />
  <external-files-path name="ext_files" path="." />
</paths>
EOF

  cat > "$WORK/app/src/main/AndroidManifest.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
  <uses-permission android:name="android.permission.CAMERA" />
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
  <uses-permission android:name="android.permission.VIBRATE" />
  <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28" />

  <application
    android:allowBackup="false"
    $ICON_ATTRS
    android:label="@string/app_name"
    android:supportsRtl="true"
    android:theme="@style/Theme.AppCompat.Light.NoActionBar"
    android:usesCleartextTraffic="false">

    <meta-data
      android:name="com.google.firebase.messaging.default_notification_channel_id"
      android:value="mvv_orders_channel" />
    <meta-data
      android:name="com.google.firebase.messaging.default_notification_icon"
      android:resource="@drawable/ic_stat_notify" />
    <meta-data
      android:name="com.google.firebase.messaging.default_notification_color"
      android:resource="@color/mvv_accent" />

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

    <provider
      android:name="androidx.core.content.FileProvider"
      android:authorities="$PKG_NAME.fileprovider"
      android:exported="false"
      android:grantUriPermissions="true">
      <meta-data
        android:name="android.support.FILE_PROVIDER_PATHS"
        android:resource="@xml/file_paths" />
    </provider>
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
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import java.net.HttpURLConnection
import java.net.URL

class MyFirebaseMessagingService : FirebaseMessagingService() {

  override fun onNewToken(token: String) {
    super.onNewToken(token)
    val prefs = getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE)
    prefs.edit().putString("fcm_token", token).apply()
    val role = "$ROLE_UPPER"
    val eid = if (role == "ADMIN") "ADMIN_MASTER" else (prefs.getString("last_entity_id", "") ?: "")
    if (eid.isNotBlank()) {
      Thread {
        try {
          val conn = (URL("https://hhnayyaiilzbhmkzrcio.supabase.co/rest/v1/rpc/save_fcm_token").openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            setRequestProperty("apikey", "sb_publishable_LeNLU-slAmaXxSHgh6dc-Q_Rasfq4Yh")
            setRequestProperty("Authorization", "Bearer sb_publishable_LeNLU-slAmaXxSHgh6dc-Q_Rasfq4Yh")
            setRequestProperty("Content-Type", "application/json")
            doOutput = true
          }
          val body = "{\"p_role\":\"" + role + "\",\"p_entity_id\":\"" + eid + "\",\"p_fcm_token\":\"" + token + "\"}"
          conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
          conn.responseCode
          conn.disconnect()
        } catch (_: Exception) {}
      }.start()
    }
  }

  override fun handleIntent(intent: Intent) {
    try {
      val action = intent.action ?: ""
      val extras = intent.extras
      val isMessage = action == "com.google.firebase.messaging.RECEIVE" || action == "com.google.android.c2dm.intent.RECEIVE"
      if (isMessage && extras != null) {
        val nTitle = extras.getString("gcm.notification.title")
        val nBody = extras.getString("gcm.notification.body")
        if (!nTitle.isNullOrBlank() || !nBody.isNullOrBlank()) {
          showNotification(nTitle ?: "$APP_NAME", nBody ?: "New update received!")
          return
        }
      }
    } catch (_: Exception) {}
    super.handleIntent(intent)
  }

  override fun onMessageReceived(remoteMessage: RemoteMessage) {
    super.onMessageReceived(remoteMessage)
    val title = remoteMessage.notification?.title ?: remoteMessage.data["title"] ?: "$APP_NAME"
    val body = remoteMessage.notification?.body ?: remoteMessage.data["body"] ?: "New update received!"
    showNotification(title, body)
  }

  private fun loadLargeLogo(): Bitmap? {
    return try {
      val id = resources.getIdentifier("notif_logo", "drawable", packageName)
      if (id != 0) BitmapFactory.decodeResource(resources, id) else null
    } catch (_: Exception) {
      null
    }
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
    val largeLogo = loadLargeLogo()

    val builder = NotificationCompat.Builder(this, channelId)
      .setSmallIcon(R.drawable.ic_stat_notify)
      .setColor(0xFFEA580C.toInt())
      .setContentTitle(title)
      .setContentText(body)
      .setStyle(NotificationCompat.BigTextStyle().bigText(body))
      .setAutoCancel(true)
      .setSound(soundUri)
      .setPriority(NotificationCompat.PRIORITY_HIGH)
      .setContentIntent(pendingIntent)

    if (largeLogo != null) {
      builder.setLargeIcon(largeLogo)
    }
    val notification = builder.build()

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
import android.content.ContentValues
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.print.PrintAttributes
import android.print.PrintManager
import android.provider.MediaStore
import android.util.Base64
import android.webkit.*
import android.widget.Toast
import java.io.FileOutputStream
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import java.io.File
import androidx.appcompat.app.AppCompatActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.firebase.messaging.FirebaseMessaging
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : AppCompatActivity() {
  private lateinit var webView: WebView
  private var lastSyncedKey = ""
  private var filePathCallback: ValueCallback<Array<Uri>>? = null
  private var cameraPhotoUri: Uri? = null

  private val fileChooserLauncher = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
    val cb = filePathCallback ?: return@registerForActivityResult
    filePathCallback = null
    if (result.resultCode == RESULT_OK) {
      val dataUri = result.data?.data
      if (dataUri != null) {
        cb.onReceiveValue(arrayOf(dataUri))
      } else if (cameraPhotoUri != null) {
        cb.onReceiveValue(arrayOf(cameraPhotoUri!!))
      } else {
        cb.onReceiveValue(null)
      }
    } else {
      cb.onReceiveValue(null)
    }
  }

  private fun pushTokenDirect(entityId: String) {
    val prefs = getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE)
    if (entityId.isNotBlank()) {
      prefs.edit().putString("last_entity_id", entityId).apply()
    }
    val token = prefs.getString("fcm_token", "") ?: ""
    if (entityId.isBlank() || token.isBlank()) return
    val syncKey = entityId + "|" + token
    if (syncKey == lastSyncedKey) return
    lastSyncedKey = syncKey

    Thread {
      try {
        val conn = (URL("https://hhnayyaiilzbhmkzrcio.supabase.co/rest/v1/rpc/save_fcm_token").openConnection() as HttpURLConnection).apply {
          requestMethod = "POST"
          setRequestProperty("apikey", "sb_publishable_LeNLU-slAmaXxSHgh6dc-Q_Rasfq4Yh")
          setRequestProperty("Authorization", "Bearer sb_publishable_LeNLU-slAmaXxSHgh6dc-Q_Rasfq4Yh")
          setRequestProperty("Content-Type", "application/json")
          doOutput = true
          connectTimeout = 10000
          readTimeout = 10000
        }
        val safeRole = "$ROLE_UPPER".replace("\"", "")
        val safeId = entityId.replace("\"", "")
        val safeTok = token.replace("\"", "")
        val body = "{\"p_role\":\"" + safeRole + "\",\"p_entity_id\":\"" + safeId + "\",\"p_fcm_token\":\"" + safeTok + "\"}"
        conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
        val code = conn.responseCode
        conn.disconnect()
        if (code !in 200..299) {
          lastSyncedKey = ""
        }
      } catch (_: Exception) {
        lastSyncedKey = ""
      }
    }.start()
  }

  private fun saveBase64ToDownloads(base64Data: String, fileName: String, mimeType: String) {
    try {
      val cleanB64 = if (base64Data.contains(",")) base64Data.substringAfter(",") else base64Data
      val bytes = Base64.decode(cleanB64, Base64.DEFAULT)
      val safeName = fileName.ifBlank { "MVV_File_" + System.currentTimeMillis() }
      val safeMime = mimeType.ifBlank { "application/octet-stream" }

      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val values = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, safeName)
          put(MediaStore.Downloads.MIME_TYPE, safeMime)
          put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          contentResolver.openOutputStream(uri)?.use { out -> out.write(bytes) }
        }
      } else {
        val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!dir.exists()) dir.mkdirs()
        val outFile = File(dir, safeName)
        FileOutputStream(outFile).use { it.write(bytes) }
      }

      runOnUiThread {
        Toast.makeText(this@MainActivity, "Saved to Downloads: " + safeName, Toast.LENGTH_LONG).show()
      }
    } catch (e: Exception) {
      runOnUiThread {
        Toast.makeText(this@MainActivity, "Save failed: " + (e.message ?: "Error"), Toast.LENGTH_LONG).show()
      }
    }
  }

  @SuppressLint("SetJavaScriptEnabled")
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val ch = NotificationChannel("mvv_orders_channel", "Order Alerts", NotificationManager.IMPORTANCE_HIGH).apply {
        enableVibration(true)
      }
      (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).createNotificationChannel(ch)
    }

    val neededPerms = mutableListOf<String>()
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
        neededPerms.add(Manifest.permission.POST_NOTIFICATIONS)
      }
    }
    if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
      neededPerms.add(Manifest.permission.ACCESS_FINE_LOCATION)
    }
    if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
      neededPerms.add(Manifest.permission.CAMERA)
    }
    if (neededPerms.isNotEmpty()) {
      ActivityCompat.requestPermissions(this, neededPerms.toTypedArray(), 101)
    }

    val prefs = getSharedPreferences("mvv_fcm", Context.MODE_PRIVATE)
    if ("$ROLE_UPPER" == "ADMIN") {
      prefs.edit().putString("last_entity_id", "ADMIN_MASTER").apply()
    }

    val fcm = FirebaseMessaging.getInstance()
    fcm.subscribeToTopic("all_users")
    when ("$ROLE_UPPER") {
      "CUSTOMER" -> fcm.subscribeToTopic("all_customers")
      "RIDER" -> fcm.subscribeToTopic("all_riders")
      "HOTEL" -> fcm.subscribeToTopic("all_hotels")
    }

    fcm.token.addOnSuccessListener { token ->
      prefs.edit().putString("fcm_token", token).apply()
      val eid = if ("$ROLE_UPPER" == "ADMIN") "ADMIN_MASTER" else (prefs.getString("last_entity_id", "") ?: "")
      if (eid.isNotBlank()) pushTokenDirect(eid)
    }

    webView = WebView(this)
    setContentView(webView)

    webView.settings.apply {
      javaScriptEnabled = true
      domStorageEnabled = true
      databaseEnabled = true
      setGeolocationEnabled(true)
      mediaPlaybackRequiresUserGesture = false
      cacheMode = WebSettings.LOAD_NO_CACHE
    }

    webView.addJavascriptInterface(object {
      @JavascriptInterface
      fun syncEntityId(eid: String) {
        pushTokenDirect(eid)
      }
    }, "AndroidFcm")

    webView.addJavascriptInterface(object {
      @JavascriptInterface
      fun saveBase64File(base64Data: String, fileName: String, mimeType: String) {
        saveBase64ToDownloads(base64Data, fileName, mimeType)
      }

      @JavascriptInterface
      fun printPage(jobName: String) {
        runOnUiThread {
          try {
            val printManager = getSystemService(Context.PRINT_SERVICE) as PrintManager
            val safeJob = jobName.ifBlank { "MVV_Invoice" }
            val adapter = webView.createPrintDocumentAdapter(safeJob)
            printManager.print(safeJob, adapter, PrintAttributes.Builder().build())
          } catch (e: Exception) {
            Toast.makeText(this@MainActivity, "Print error: " + (e.message ?: "Error"), Toast.LENGTH_LONG).show()
          }
        }
      }
    }, "AndroidDownloader")

    webView.setDownloadListener { url, _, contentDisposition, mimeType, _ ->
      if (url != null && url.startsWith("data:") && url.contains(";base64,")) {
        val guessedName = URLUtil.guessFileName(url, contentDisposition, mimeType)
        saveBase64ToDownloads(url, guessedName, mimeType ?: "application/octet-stream")
      }
    }

    webView.webChromeClient = object : WebChromeClient() {
      override fun onGeolocationPermissionsShowPrompt(origin: String?, callback: GeolocationPermissions.Callback?) {
        callback?.invoke(origin, true, false)
      }

      override fun onShowFileChooser(
        webView: WebView?,
        filePathCallback: ValueCallback<Array<Uri>>?,
        fileChooserParams: FileChooserParams?
      ): Boolean {
        this@MainActivity.filePathCallback?.onReceiveValue(null)
        this@MainActivity.filePathCallback = filePathCallback

        val contentIntent = Intent(Intent.ACTION_GET_CONTENT).apply {
          addCategory(Intent.CATEGORY_OPENABLE)
          type = "image/*"
        }

        val camIntent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        val photoFile = try {
          File.createTempFile("mvv_cam_", ".jpg", cacheDir)
        } catch (_: Exception) { null }

        val chooser = Intent(Intent.ACTION_CHOOSER).apply {
          putExtra(Intent.EXTRA_INTENT, contentIntent)
          putExtra(Intent.EXTRA_TITLE, "Select Photo or Camera")
        }

        if (photoFile != null) {
          val uri = FileProvider.getUriForFile(this@MainActivity, "$PKG_NAME.fileprovider", photoFile)
          cameraPhotoUri = uri
          camIntent.putExtra(MediaStore.EXTRA_OUTPUT, uri)
          chooser.putExtra(Intent.EXTRA_INITIAL_INTENTS, arrayOf(camIntent))
        }

        try {
          fileChooserLauncher.launch(chooser)
        } catch (_: Exception) {
          this@MainActivity.filePathCallback = null
          return false
        }
        return true
      }
    }

    webView.webViewClient = object : WebViewClient() {
      override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
        val url = request?.url?.toString() ?: return false
        if (url.startsWith("intent://")) {
          try {
            val intent = Intent.parseUri(url, Intent.URI_INTENT_SCHEME)
            startActivity(intent)
          } catch (_: Exception) {}
          return true
        }
        if (url.startsWith("tel:") || url.startsWith("whatsapp:") || url.startsWith("upi:") || url.startsWith("geo:") ||
            url.contains("wa.me") || url.contains("maps.google") || url.contains("google.com/maps") || url.contains("maps.app.goo.gl")) {
          try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (_: Exception) {}
          return true
        }
        return false
      }

      override fun onPageFinished(view: WebView?, url: String?) {
        super.onPageFinished(view, url)
        val injectJs = """
          (function(){
            function checkSession() {
              if (!window.AndroidFcm) return;
              var role = '$ROLE_UPPER';
              var eid = '';
              if (role === 'CUSTOMER') { var c = JSON.parse(localStorage.getItem('kfd_customer') || 'null'); eid = c && (c.id || c.phone) ? (c.id || c.phone) : ''; }
              if (role === 'HOTEL') { var h = JSON.parse(localStorage.getItem('mvv_hotel_session') || 'null'); eid = h && h.id ? h.id : ''; }
              if (role === 'RIDER') { var r = JSON.parse(localStorage.getItem('mvv_rider_session') || 'null'); eid = r && r.id ? r.id : ''; }
              if (role === 'ADMIN') { eid = 'ADMIN_MASTER'; }
              if (eid) { window.AndroidFcm.syncEntityId(String(eid)); }
            }
            checkSession();
            setInterval(checkSession, 4000);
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

echo "All 4 APKs and 4 Play Store AABs built!"
