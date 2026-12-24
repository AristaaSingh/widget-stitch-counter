#!/bin/sh
# Builds "build/Stitch Counter.app" from the Xcode project. Run from anywhere.
set -e
cd "$(dirname "$0")"

xcodebuild -project StitchCounter.xcodeproj -target "Stitch Counter" -configuration Release \
    SYMROOT="$PWD/build/xcode" CONFIGURATION_BUILD_DIR="$PWD/build" -quiet build
echo "Built build/Stitch Counter.app"
