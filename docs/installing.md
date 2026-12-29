# Installing

Each [release](https://github.com/iainchesworthlabs/countdownsolver/releases) has packages for Windows, macOS, Linux and
Android. The **Install** section of the release page has the links. For the types of package, see
[Building & packaging](building.md#packaging).

## Android

1. Open the **Install** section of the release, or its **Assets** list.
2. Download `CountdownSolver-<version>-android-arm64-v8a.apk`.
3. Open the file.
4. If Android shows a message, let your browser or file app install unknown apps.
5. Open the `.apk` file again and accept the installation.

Android does not install an app from other sources than Google Play before you give this permission. You can also give it in
**Settings → Apps → Special app access → Install unknown apps**.

[CI & dependencies](ci.md#signed-android-release-packaging) tells you how the project builds and signs the APK.

## iPhone and iPad

[Get the app from the App Store](https://apps.apple.com/app/id6828324666). It is free. The releases do not include an iOS build.

## Check a download

Each release has checksums of its files, a GPG signature and build provenance attestations.
[Security](SECURITY.md#verifying-a-release) tells you how to check a download.
