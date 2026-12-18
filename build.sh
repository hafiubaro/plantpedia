#!/bin/bash
set -e

echo "Mengunduh Flutter SDK..."

curl -fsSL \
  https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json \
  -o /tmp/releases.json

FLUTTER_URL=$(python3 -c "
import json
data = json.load(open('/tmp/releases.json'))
release = next(
    r for r in data['releases']
    if r['channel'] == 'stable' and r['archive'].endswith('.tar.xz')
)
print('https://storage.googleapis.com/flutter_infra_release/releases/' + release['archive'])
")

curl -fsSL "$FLUTTER_URL" -o /tmp/flutter.tar.xz

tar -xf /tmp/flutter.tar.xz -C /tmp

git config --global --add safe.directory /tmp/flutter

export PATH="/tmp/flutter/bin:$PATH"

flutter config --enable-web

echo "Menginstal dependencies..."
flutter pub get

echo "Build PlantPedia..."
flutter build web --release

echo "Build selesai!"