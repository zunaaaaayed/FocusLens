#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
xcrun swift-format format --configuration .swift-format --in-place Dashboard/*.swift
xcrun swift-format lint --configuration .swift-format Dashboard/*.swift
