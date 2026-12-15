#!/bin/bash
# Prepares the generated Capacitor iOS project: icon, Info.plist texts, entitlements.
set -euo pipefail
APP=ios/App/App
PB=/usr/libexec/PlistBuddy
PLIST="$APP/Info.plist"

# App icon: 1024px, no alpha channel (App Store rejects icons with alpha).
sips -s format jpeg resources/icon.png --out /tmp/icon.jpg >/dev/null
for f in "$APP"/Assets.xcassets/AppIcon.appiconset/*.png; do
  sips -s format png -z 1024 1024 /tmp/icon.jpg --out "$f" >/dev/null
done

setk() { $PB -c "Delete :$1" "$PLIST" 2>/dev/null || true; $PB -c "Add :$1 $2 $3" "$PLIST"; }
setk CFBundleDisplayName string "Jarnama"
setk ITSAppUsesNonExemptEncryption bool false
setk NSCameraUsageDescription string "Камера нужна, чтобы сфотографировать или снять видео для объявления."
setk NSPhotoLibraryUsageDescription string "Доступ к фото нужен, чтобы добавить снимки в объявление."
setk NSPhotoLibraryAddUsageDescription string "Разрешите сохранять фото из объявлений."
setk NSMicrophoneUsageDescription string "Микрофон нужен для записи видео к объявлению."
setk NSLocationWhenInUseUsageDescription string "Местоположение нужно, чтобы показать объявления рядом с вами."

cat > "$APP/App.entitlements" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.developer.applesignin</key>
  <array><string>Default</string></array>
  <key>aps-environment</key>
  <string>production</string>
</dict>
</plist>
EOF

cat > ios/App/ExportOptions.plist <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>GSX6QM35M8</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF
echo "iOS project prepared"
