#!/bin/bash
# Downloads the MediaPipe library, WASM engine and pose model into vendor/ so the app runs with no internet.
# Run once (needs internet). demo.sh runs it automatically if vendor/ is missing.
set -euo pipefail
cd "$(dirname "$0")"
VER=0.10.14
CDN="https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@$VER"
MODEL_URL="https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task"

mkdir -p vendor/wasm
fetch() { echo "  $2"; curl -fsSL "$1" -o "$2.part" && mv "$2.part" "$2"; }

echo "Downloading MediaPipe tasks-vision $VER…"
fetch "$CDN/vision_bundle.mjs"                     vendor/vision_bundle.mjs
for f in vision_wasm_internal.js vision_wasm_internal.wasm vision_wasm_nosimd_internal.js vision_wasm_nosimd_internal.wasm; do
  fetch "$CDN/wasm/$f" "vendor/wasm/$f"
done
fetch "$MODEL_URL" vendor/pose_landmarker_lite.task
echo "Done: $(du -sh vendor | cut -f1) in vendor/"
