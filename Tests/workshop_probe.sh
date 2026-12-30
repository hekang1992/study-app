#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
device="$1"
tag="$2"
xcrun simctl list devices booted | grep -F 'iPad' | grep -F "$device"
dir=work/inspection
mkdir -p "$dir/Island"
cp -R Island.xcodeproj "$dir/"
cp -R Island/. "$dir/Island/"
sed -i '' '/private let vehicle = Models.workshop/a\
  var probeVehicle: SCNNode { vehicle }
' "$dir/Island/MachineDrawing.swift"
cp Tests/WorkshopProbe.swift "$dir/Island/"
sed -i '' 's/ContentView().preferredColorScheme/ProbeRoot().preferredColorScheme/' "$dir/Island/IslandApp.swift"
bid=com.yayaisland.workshopProbe
xcodebuild -quiet -project "$dir/Island.xcodeproj" -scheme Island -destination "platform=iOS Simulator,id=$device" -configuration Release -derivedDataPath "$dir/build" PRODUCT_BUNDLE_IDENTIFIER="$bid" COMPILER_INDEX_STORE_ENABLE=NO build
xcrun simctl install "$device" "$dir/build/Build/Products/Release-iphonesimulator/Island.app"
data=$(xcrun simctl get_app_container "$device" "$bid" data)
for f in probe.done probe.json; do
  if [ -f "$data/Documents/$f" ]; then mv "$data/Documents/$f" "$dir/$tag-prior-$f"; fi
done
xcrun simctl launch "$device" "$bid"
for i in $(seq 1 155); do
  sleep 1
  if [ -f "$data/Documents/probe.json" ]; then cp "$data/Documents/probe.json" "$dir/$tag.json"; fi
  if [ -f "$data/Documents/probe.done" ]; then
    cp "$data/Documents"/poses_*.json "$dir/"
    xcrun simctl terminate "$device" "$bid"
    python3 -c "import json; r=json.load(open('$dir/$tag.json')); print('Measurable runs:',len(r)); assert len(r)==31"
    exit 0
  fi
done
exit 1
