#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
device="$1"
xcrun simctl list devices booted | grep -F 'iPad' | grep -F "$device"
dir=work/meadow
mkdir -p "$dir/Island"
cp -R Island.xcodeproj "$dir/"
cp -R Island/. "$dir/Island/"
cp Tests/AtlasProbe.swift "$dir/Island/"
sed -i '' 's/ContentView().preferredColorScheme/MeasuredIsland().preferredColorScheme/' "$dir/Island/IslandApp.swift"
sed -i '' '/let scene = ToyView()/a\
    scene.delegate = MeasuredIsland.meter
' "$dir/Island/IslandAtlas.swift"
bid=com.yayaisland.meadowProbe
sed -i '' '/meadow.advance(by: delta)/a\
    MeasuredIsland.meter.wings(meadow.dragon.spread > 0.1 && meadow.dragon.power > 0.2)
' "$dir/Island/AtlasAnimator.swift"
xcodebuild -quiet -project "$dir/Island.xcodeproj" -scheme Island -destination "platform=iOS Simulator,id=$device" -configuration Release -derivedDataPath "$dir/Build" PRODUCT_BUNDLE_IDENTIFIER="$bid" COMPILER_INDEX_STORE_ENABLE=NO build
xcrun simctl install "$device" "$dir/Build/Build/Products/Release-iphonesimulator/Island.app"
data=$(xcrun simctl get_app_container "$device" "$bid" data)
for f in empty full; do
  if [ -f "$data/Documents/$f.json" ]; then mv "$data/Documents/$f.json" "$dir/old-$f.json"; fi
done
xcrun simctl launch "$device" "$bid"
for i in $(seq 1 75); do
 sleep 1
 if [ -f "$data/Documents/full.json" ]; then
    cp "$data/Documents"/{empty,full}.json "$dir/"
    cat "$dir"/{empty,full}.json
    exit 0
 fi
done
exit 1
