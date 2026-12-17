# test_clouldflare_ai_frontend

A new Flutter project.

## Firebase init command

create a Firebase project in the Firebase console, then run the following commands to initialize Firebase in your Flutter project:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=test-cloudflare-ai
flutter pub add firebase_core firebase_auth
```

> ⚠️ `flutterfire configure` re-pins the Google Services plugin to `4.3.15` in
> `android/settings.gradle.kts`. This project uses AGP 9, so keep it at `4.6.0`
> (see [Troubleshooting](#troubleshooting)).

---

## Project reference

| Item | Value |
|---|---|
| Firebase project | `test-cloudflare-ai` |
| Android package name | `com.example.test_clouldflare_ai_frontend` |
| Android app ID | `1:446057557706:android:66814423bca689e1840e33` |
| Web app ID | `1:446057557706:web:05ae22490d656f9a840e33` |
| AGP / Flutter | 9.3.1 / 3.50.1 |
| google-services plugin | `4.6.0` (must be >= 4.4.4 for AGP 9) |
| google_sign_in | 7.2.0 (Credential Manager based) |
| Debug keystore | `~/.android/debug.keystore` (alias `androiddebugkey`, password `android`) |

Registered debug fingerprints (valid for every debug run on this machine):

```
SHA1:   6F:EA:E2:E4:A9:4D:25:41:47:C0:6C:F9:EC:9E:3E:85:B9:67:25:7C
SHA256: 2A:DF:8D:3E:C6:E8:C6:05:36:58:5D:AC:30:2F:9B:53:1A:39:70:03:EF:0D:0B:2C:D9:7D:B2:6B:63:2E:66:20
```

---

## 1. Get the fingerprints

The fingerprint comes from the **signing certificate**, so it is stable across
rebuilds, `flutter run` sessions and `flutter clean`. It only changes when the
keystore changes (new machine, deleted keystore, or a new release/upload key).

`keytool` ships with Android Studio (macOS/Linux: `keytool` is on your PATH):

```bash
# macOS / Linux
keytool -list -v -alias androiddebugkey -keystore ~/.android/debug.keystore -storepass android
```

```powershell
# Windows — Android Studio JBR
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
& $keytool -list -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android
```

If `keytool -list -v` crashes with `IllegalFormatConversionException` (a JDK bug
on some builds), compute the hashes directly from the certificate:

```powershell
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
$args = @("-exportcert", "-rfc", "-alias", "androiddebugkey",
          "-keystore", "$env:USERPROFILE\.android\debug.keystore", "-storepass", "android")
$pem  = & $keytool @args 2>&1
$s    = ($pem | Select-String "BEGIN CERTIFICATE").LineNumber
$e    = ($pem | Select-String "END CERTIFICATE").LineNumber
$b64  = (($pem[$s..$e] -join "") -replace "-----BEGIN CERTIFICATE-----","" -replace "-----END CERTIFICATE-----","" -replace "\s","")
$der  = [Convert]::FromBase64String($b64)
"SHA1:   " + (([System.Security.Cryptography.SHA1]::Create().ComputeHash($der)   | ForEach-Object { $_.ToString("x2") }) -join ":")
"SHA256: " + (([System.Security.Cryptography.SHA256]::Create().ComputeHash($der) | ForEach-Object { $_.ToString("x2") }) -join ":")
```

Register **both** SHA-1 and SHA-256 - SHA-1 alone leaves you with the
`[16] Account reauth failed.` sign-in error, and SHA-256 alone is not accepted
by the console for new apps.

---

## 2. Upload the fingerprints to Firebase

### Console (the only way to add a fingerprint)

1. Open <https://console.firebase.google.com/project/test-cloudflare-ai/settings/general/?platform=android>
2. Under **Your apps** select `com.example.test_clouldflare_ai_frontend`
3. Click **Add fingerprint** and paste SHA-1, then add SHA-256 in a second row
4. Repeat for the release/upload key (section 4)

### Verify with the CLI

```bash
firebase apps:android:sha:list "1:446057557706:android:66814423bca689e1840e33" --project test-cloudflare-ai
```

### Sync the local config

Either download the config directly:

```bash
# write to a temp file first (the CLI refuses to overwrite an existing file), then copy
firebase apps:sdkconfig ANDROID "1:446057557706:android:66814423bca689e1840e33" --project test-cloudflare-ai -o /tmp/gs.json
cp /tmp/gs.json android/app/google-services.json
```

or regenerate everything with FlutterFire:

```bash
flutterfire configure --project=test-cloudflare-ai
```

Afterwards, `android/app/google-services.json` must contain an Android OAuth
client - otherwise sign-in will keep failing:

```powershell
# Expected: client_type=1 with your certificate_hash, plus the type=3 web client
(Get-Content android/app/google-services.json -Raw | ConvertFrom-Json).client.oauth_client |
  ForEach-Object { "client_type=$($_.client_type) cert=$($_.android_info.certificate_hash)" }
```

---

## 3. Debug build against the emulator

```bash
flutter devices                      # find the device id, e.g. emulator-5554
flutter run -d emulator-5554         # F5 in VS Code does the same (see .vscode/launch.json)
```

The emulator must have a Google account signed in (Settings > Accounts) and
Google Play Services installed.

---

## 4. Future use / release build

### 4.1 Create an upload key

```powershell
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
& $keytool -genkeypair -v -keystore "$env:USERPROFILE\upload-keystore.jks" `
    -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Get its fingerprints with the same `-list -alias upload -keystore ...\upload-keystore.jks`
command as in section 1 (it prompts for the keystore password), then
**register those fingerprints in Firebase (section 2)** and re-sync
`android/app/google-services.json`.

### 4.2 Wire the key into Gradle

`android/key.properties` (never commit it):

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=upload
storeFile=C:/Users/<you>/upload-keystore.jks
```

`android/app/build.gradle.kts` - replace the current placeholder that signs
release builds with the debug key:

```kotlin
import java.util.Properties

android {
    // ... existing config ...
    signingConfigs {
        create("release") {
            val props = Properties().apply {
                file("../key.properties").inputStream().use { load(it) }
            }
            storeFile = file(props.getProperty("storeFile"))
            storePassword = props.getProperty("storePassword")
            keyAlias = props.getProperty("keyAlias")
            keyPassword = props.getProperty("keyPassword")
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
```

Add `key.properties` and `*.jks` / `*.keystore` to `.gitignore`.

### 4.3 Build

```bash
flutter build apk --release          # APK for side-loading / testing
flutter build appbundle --release    # AAB for Google Play
```

### 4.4 Google Play App Signing (production)

Play **re-signs your app** with the "app signing key", so the fingerprints that
reach users are different from your upload key:

1. Play Console > your app > **Test and release > Setup > App signing**
2. Copy the **App signing key certificate** SHA-1 and SHA-256
3. Add them in Firebase Console **in addition to** your upload key fingerprints
4. Re-sync `android/app/google-services.json` (section 2)

| Build | Signed by | Fingerprint to register |
|---|---|---|
| Debug (`flutter run`) | `~/.android/debug.keystore` | debug SHA-1 + SHA-256 (already registered) |
| Release APK before Play | your upload key | upload key SHA-1 + SHA-256 |
| Release on Google Play | Play App Signing key | Play app signing SHA-1 + SHA-256 |

Firebase accepts multiple fingerprints per app, so nothing needs to be removed
when you add new ones.

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Failed to apply plugin 'com.google.gms.google-services' ... Could not get unknown property 'applicationVariants'` | google-services < 4.4.4 is incompatible with AGP 9 | In `android/settings.gradle.kts` use `id("com.google.gms.google-services") version("4.6.0")` |
| `GoogleSignInException(code GoogleSignInExceptionCode.canceled, [16] Account reauth failed.)` | The signing certificate fingerprint isn't registered in the Firebase project (no `client_type: 1` entry in `google-services.json`) | Register SHA-1 **and** SHA-256 (section 2), then re-sync the config and rebuild |
| Sign-in breaks after moving to a new PC | New machine > new debug keystore | Repeat sections 1-2 for the new machine |
| Sign-in breaks after `flutterfire configure` | CLI re-pins google-services to 4.3.15 | Bump it back to `4.6.0` and rebuild |
| Emulator shows a black / blank Flutter screen | Display powered off (screen state `OFF`) | `adb shell input keyevent KEYCODE_WAKEUP` then `adb shell wm dismiss-keyguard` |

Useful commands:

```bash
flutter devices                      # list devices
flutter emulators --launch Pixel_10  # start the AVD
adb shell input keyevent KEYCODE_WAKEUP
adb shell dumpsys account            # confirm a Google account is present
flutter run -d emulator-5554         # run + hot reload
```