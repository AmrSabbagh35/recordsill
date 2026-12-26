#!/bin/zsh
# Redraws the pictures in docs/images with invented music. Needs Xcode with its
# Metal toolchain (xcodebuild -downloadComponent MetalToolchain).
set -euo pipefail
cd "${0:A:h}/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sources=(Widget/**/*.swift Shared/**/*.swift scripts/preview/*.swift App/Artwork/PaletteExtraction.swift
  App/Player/{PlayerHero,InkTransition,RecordView,LivingBackground}.swift)
sources=(${sources:#Widget/WidgetBundle.swift}) # It has its own @main.
xcrun metal -c -o "$work/effects.air" App/Player/Effects.metal
xcrun metallib -o "$work/default.metallib" "$work/effects.air"
swiftc -swift-version 5 -enable-bare-slash-regex -target "$(uname -m)-apple-macos26.0" -suppress-warnings -o "$work/preview" $sources
mkdir -p docs/images
"$work/preview" docs/images
