#!/bin/zsh
# Formats the Swift code with the formatter that comes with Xcode.
# With --check it changes nothing and fails if something is not formatted.
set -euo pipefail
cd "${0:A:h}/.."

folders=(App Widget Shared Tests scripts)
if [[ "${1:-}" == "--check" ]]; then
  xcrun swift-format lint --strict --recursive --parallel $folders
else
  xcrun swift-format format --in-place --recursive --parallel $folders
fi
