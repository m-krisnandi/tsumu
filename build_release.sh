#!/bin/bash
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: //' | sed 's/+.*//')
echo "Building Tsumu v$VERSION..."
flutter build apk --release
if [ $? -eq 0 ]; then
  mv build/app/outputs/flutter-apk/app-release.apk "build/app/outputs/flutter-apk/Tsumu-v${VERSION}.apk"
  echo "✓ Output: build/app/outputs/flutter-apk/Tsumu-v${VERSION}.apk"
fi
