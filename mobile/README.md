# mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Android release build

The Android application ID is `com.sleeplessstudio.crazyreal`. Before building
or publishing under this ID, register it as a new Android app in the existing
Firebase project `crazyreal`, then replace `android/app/google-services.json`
with the downloaded file and regenerate `lib/firebase_options.dart` with
FlutterFire. Do not edit the Firebase app ID by hand.

### Upload keystore and signing

An upload keystore and local `android/key.properties` have already been created
for this checkout; both are ignored by Git. Back up the keystore and save the
passwords from `android/key.properties` in a secure password manager or
encrypted offline storage. Never commit or lose them. For a fresh checkout,
create a new upload key locally from the `mobile` directory (the command
prompts for passwords; keep them private):

```sh
keytool -genkeypair -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Copy `android/key.properties.example` to `android/key.properties`, then set the
keystore password and key password used above. The ignored `key.properties` is
read by Gradle only for release signing. The current upload certificate's SHA-1
is `7A:B9:E7:90:72:B0:E1:62:3B:C6:48:B3:62:67:51:6F:A9:16:76:8E`.

For Google Sign-In, add an Android OAuth client in Google Cloud/Firebase for
`com.sleeplessstudio.crazyreal` and register the SHA-1 fingerprints for both
the debug certificate and this upload key. After enabling Play App Signing,
also register the Play app-signing certificate SHA-1. Keep the existing Web
OAuth client ID in `GOOGLE_SERVER_CLIENT_ID` in `mobile/.env`; that is the
server/audience client ID and is not replaced by the Android client. If the
Web client ID changes, update the backend's accepted audience as well.

### Build and Play App Signing

From `mobile`, run `flutter build appbundle --release`. The signed bundle is
written to `build/app/outputs/bundle/release/app-release.aab`. Verify the
signature with `jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab`.

In Play Console, create the app and upload this AAB to an internal testing
track. Enroll in Play App Signing when prompted and let Google Play manage the
app-signing key; the local keystore configured above is the upload key, not the
Play app-signing key. After enrollment, download/register the Play app-signing
certificate fingerprints for Google Sign-In.
