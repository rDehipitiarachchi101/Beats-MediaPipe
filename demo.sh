#!/bin/bash
# One-command demo: serve the Lean Tracker from this Mac and open it in Chrome on a USB-connected Android phone.
# Usage: ./demo.sh        (Ctrl+C stops the server when you're done)
set -u
cd "$(dirname "$0")"
PORT=8000

# 1. Phone connected and authorized?
STATE=$(adb get-state 2>/dev/null)
if [ "$STATE" != "device" ]; then
  echo "✗ No phone ready. Plug in the Pixel, unlock it, and tap Allow on the USB debugging prompt. Then run again."
  adb devices
  exit 1
fi
echo "✓ Phone connected: $(adb shell getprop ro.product.model | tr -d '\r')"

# 2. MediaPipe files are served from vendor/, so neither device needs internet. Fetch them once if missing.
if [ ! -f vendor/pose_landmarker_lite.task ] || [ ! -f vendor/wasm/vision_wasm_internal.wasm ]; then
  echo "… MediaPipe files missing; downloading once (needs internet on this Mac)"
  ./fetch-mediapipe.sh || { echo "✗ Download failed. Connect the Mac to the internet once and run again."; exit 1; }
fi
echo "✓ MediaPipe files present (works offline)"

# 3. Start the web server unless something is already serving the port.
if lsof -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; then
  echo "✓ Server already running on port $PORT"
  SERVER_PID=""
else
  python3 -m http.server $PORT >/dev/null 2>&1 &
  SERVER_PID=$!
  sleep 1
  echo "✓ Started server on port $PORT"
fi

# 4. Make localhost:PORT on the phone point at this Mac (camera access requires localhost or https).
adb reverse tcp:$PORT tcp:$PORT >/dev/null && echo "✓ Port forwarded over USB"

# 5. Open in Chrome. The application_id extra makes Chrome reuse the same tab instead of opening a new one each run.
adb shell am start -a android.intent.action.VIEW -d "http://localhost:$PORT" \
  -e com.android.browser.application_id leantracker com.android.chrome >/dev/null
echo "✓ Opened Lean Tracker on the phone. Tap Start camera, then Record."

if [ -n "$SERVER_PID" ]; then
  echo
  echo "Server running. Keep this window open during the demo; press Ctrl+C to stop."
  trap 'kill $SERVER_PID 2>/dev/null; echo; echo "Server stopped."' EXIT
  wait $SERVER_PID
fi
