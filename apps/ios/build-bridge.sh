#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
here="$PWD"
rev=2ad2227afb82fe3b0a5b260a0d1ec48c3c86fc4b
repo=https://github.com/peixl/sideinstaller.git
command -v cargo >/dev/null || { echo 'Install Rust with rustup first.'; exit 1; }
rustup target list --installed | grep -qx aarch64-apple-ios || rustup target add aarch64-apple-ios
mkdir -p .build
tmp=$(mktemp -d "$here/.build/source.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp"
git -C "$tmp" fetch --depth=1 "${DRIFT_BRIDGE_REPO:-$repo}" "$rev"
git -C "$tmp" checkout -q --detach "$rev"
cd "$tmp/rust-core/vendor"
(cd "$tmp" && git apply --directory=rust-core/vendor "$here/bridge/drift.patch")
cd idevice-ffi
export CARGO_TARGET_DIR="$here/.build/target" CARGO_PROFILE_RELEASE_OPT_LEVEL=2
cargo build --target aarch64-apple-ios --release --locked
cp "$CARGO_TARGET_DIR/aarch64-apple-ios/release/libidevice_ffi.a" idevice.h "$here/Vendor/ios27/"
echo 'Bridge ready. Open Drift.xcodeproj in Xcode.'
