name: Build APK
on:
  workflow_dispatch:
  push:
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - run: |
          flutter create --platforms=android demo
          cp app_src/main.dart demo/lib/main.dart
          sed -i 's/android:label="[^"]*"/android:label="H2"/' demo/android/app/src/main/AndroidManifest.xml

          # ★ 透明图标：系统启动窗口里的图标换成它，就看不见了
          mkdir -p demo/android/app/src/main/res/drawable
          cat > demo/android/app/src/main/res/drawable/splash_empty.xml <<'EOF'
          <?xml version="1.0" encoding="utf-8"?>
          <shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
              <solid android:color="#00000000" />
              <size android:width="1dp" android:height="1dp" />
          </shape>
          EOF

          # ★ 安卓 12+ 的启动窗口：背景色 + 透明图标
          mkdir -p demo/android/app/src/main/res/values-v31
          cat > demo/android/app/src/main/res/values-v31/styles.xml <<'EOF'
          <?xml version="1.0" encoding="utf-8"?>
          <resources>
              <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
                  <item name="android:windowSplashScreenBackground">#00BCD4</item>
                  <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_empty</item>
              </style>
          </resources>
          EOF

          cd demo && flutter build apk --debug
      - uses: actions/upload-artifact@v4
        with:
          name: app-apk
          path: demo/build/app/outputs/flutter-apk/app-debug.apk
