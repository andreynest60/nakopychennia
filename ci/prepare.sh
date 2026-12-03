#!/usr/bin/env bash
# Готує проєкт до збирання на GitHub: створює папки платформ і вмикає потрібні дозволи.
# Використання: bash ci/prepare.sh android|macos
set -euo pipefail
PLATFORM="$1"

flutter create --platforms="$PLATFORM" --org ua.nakopychennia --project-name nakopychennia .
rm -rf test

if [ "$PLATFORM" = "android" ]; then
  MANIFEST=android/app/src/main/AndroidManifest.xml
  # Доступ до інтернету для синхронізації і курсів НБУ.
  if ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
    perl -0pi -e 's#(<manifest[^>]*>)#$1\n    <uses-permission android:name="android.permission.INTERNET"/>#' "$MANIFEST"
  fi
  # Назва під іконкою.
  perl -pi -e 's#android:label="[^"]*"#android:label="Накопичення"#' "$MANIFEST"
  # Постійний ключ підпису, щоб нові версії ставилися поверх старих.
  mkdir -p "$HOME/.android"
  cp ci/debug.keystore "$HOME/.android/debug.keystore"
fi

if [ "$PLATFORM" = "macos" ]; then
  for f in macos/Runner/DebugProfile.entitlements macos/Runner/Release.entitlements; do
    if ! grep -q 'com.apple.security.network.client' "$f"; then
      perl -0pi -e 's#</dict>\s*</plist>#\t<key>com.apple.security.network.client</key>\n\t<true/>\n</dict>\n</plist>#' "$f"
    fi
  done
  # Мінімальна версія macOS для бібліотек синхронізації.
  perl -pi -e "s/^#?\s*platform :osx, '[0-9.]+'/platform :osx, '10.15'/" macos/Podfile || true
  perl -pi -e 's/MACOSX_DEPLOYMENT_TARGET = 10\.1[0-4];/MACOSX_DEPLOYMENT_TARGET = 10.15;/g' macos/Runner.xcodeproj/project.pbxproj
  # Назва програми у вікні й Доку.
  perl -pi -e 's/^PRODUCT_NAME = .*/PRODUCT_NAME = Nakopychennia/' macos/Runner/Configs/AppInfo.xcconfig
fi

flutter pub get
