#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project FocusLens.xcodeproj -scheme FocusLens -configuration Debug -destination 'platform=macOS' -derivedDataPath "$PWD/Dashboard/.derived" build
APP="Dashboard/.derived/Build/Products/Debug/FocusLens.app"
codesign --verify --deep --strict "$APP"
echo "Built $APP. Quit the old app before replacing the workspace bundle."
