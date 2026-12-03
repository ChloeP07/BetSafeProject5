#!/bin/zsh -l
# Records the BetSafe demo on the iPhone simulator, with a voiceover made by
# macOS text to speech. Run from the repository root on a Mac:
#   zsh scripts/record-demo.sh
# Writes demo-video/: raw.mov (the screen), voice-<n>.wav (one line per
# scene), test.log (scene timings) and record-start.txt. Those are then cut
# into the finished video.
set -u
cd "$(dirname "$0")/.."
OUT=demo-video
# Start each recording from an empty folder.
rm -rf $OUT
mkdir -p $OUT

# One short line per scene in integration_test/demo_walkthrough_test.dart,
# written as a one-minute commercial.
NARRATION=(
  "Game day just got a whole lot more fun. Meet BetSafe."
  "Every matchup. Every league. All in one place."
  "Pick your team. Set your stake. Always virtual coins, always within your limit."
  "Watch it play out, live."
  "And when you win? Coins rain down."
  "Tap, tap, tap. Unbox a card. Starter, Rare, Epic, even Legendary."
  "Build your collection."
  "Trade with your friends."
  "Deal done."
  "BetSafe. All the thrill of game day. None of the risk."
)

# The most natural voice installed, falling back to Samantha.
VOICE=Samantha
for candidate in "Ava (Premium)" "Zoe (Premium)" "Evan (Premium)" "Ava (Enhanced)" "Zoe (Enhanced)" "Evan (Enhanced)"; do
  if say -v '?' | grep -q "^$candidate "; then VOICE=$candidate; break; fi
done
echo "Voice: $VOICE" | tee $OUT/voice.txt

HOLDS=()
for i in {1..${#NARRATION[@]}}; do
  say -v "$VOICE" -r 182 -o $OUT/voice-$i.aiff "${NARRATION[$i]}"
  afconvert -f WAVE -d LEI16@44100 $OUT/voice-$i.aiff $OUT/voice-$i.wav
  rm $OUT/voice-$i.aiff
  seconds=$(afinfo $OUT/voice-$i.wav | awk '/estimated duration/ {print $3}')
  HOLDS+=$(python3 -c "print(int($seconds * 1000) + 450)")
done
echo "Scene lengths (ms): ${(j:,:)HOLDS}"

# A fresh server with Chloe and her cards to trade for.
pkill -f "src/index.js" 2>/dev/null
pkill -f "flutter_tools.snapshot" 2>/dev/null
(cd server && npm start) > $OUT/server.log 2>&1 &
SERVER=$!
until curl -s http://127.0.0.1:3000/health > /dev/null; do sleep 0.5; done
node scripts/seed-demo-trader.mjs | tee $OUT/seed.log

# A running iPhone simulator, started if needed.
DEVICE=$(xcrun simctl list devices booted | grep -Eo '[0-9A-F]{8}-[0-9A-F-]{27}' | head -1)
if [ -z "$DEVICE" ]; then
  DEVICE=$(xcrun simctl list devices available | grep -m1 'iPhone' | grep -Eo '[0-9A-F]{8}-[0-9A-F-]{27}')
  xcrun simctl boot "$DEVICE"
  xcrun simctl bootstatus "$DEVICE" -b > /dev/null
fi
open -a Simulator
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 2>/dev/null

# Record the screen while the walkthrough runs. The simulator's own recorder
# is tried first; it fails while the window is still appearing, and on some
# Macs it never starts, so macOS screen recording of the window is the
# fallback (Terminal needs permission to record the screen).
sleep 5
MODE=screen
for attempt in {1..4}; do
  xcrun simctl io "$DEVICE" recordVideo --codec=h264 --force $OUT/raw.mov 2> $OUT/record.log &
  RECORDER=$!
  for _ in {1..30}; do
    if grep -q "Recording started" $OUT/record.log 2>/dev/null; then MODE=simulator; break 2; fi
    kill -0 $RECORDER 2>/dev/null || break
    sleep 0.2
  done
  kill -INT $RECORDER 2>/dev/null
  sleep 2
done
echo "Recording with: $MODE" | tee $OUT/mode.txt
if [[ $MODE == simulator ]]; then
  python3 -c 'import time; print(int(time.time() * 1000))' > $OUT/record-start.txt
fi

flutter test integration_test/demo_walkthrough_test.dart -d "$DEVICE" \
  --dart-define=DEMO_HOLDS=${(j:,:)HOLDS} > $OUT/test.log 2>&1 &
WALKTHROUGH=$!
echo "Building and running the walkthrough (the app plays itself; hands off)..."

if [[ $MODE == screen ]]; then
  until grep -q "DEMO_START" $OUT/test.log 2>/dev/null; do
    kill -0 $WALKTHROUGH 2>/dev/null || break
    sleep 0.2
  done
  open -a Simulator
  # Where the Simulator window is, and the screen size, in points.
  swift - > $OUT/sim-window.txt 2>/dev/null <<'SWIFT'
import CoreGraphics
let screen = CGDisplayBounds(CGMainDisplayID())
print("screen", Int(screen.width), Int(screen.height))
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
for window in windows where (window["kCGWindowOwnerName"] as? String) == "Simulator"
    && (window["kCGWindowLayer"] as? Int) == 0 {
  let b = window["kCGWindowBounds"] as? [String: Any] ?? [:]
  print("window", b["X"] ?? 0, b["Y"] ?? 0, b["Width"] ?? 0, b["Height"] ?? 0)
  break
}
SWIFT
  TOTAL=$(python3 -c "print(int(sum([${(j:,:)HOLDS}]) / 1000) + 75)")
  python3 -c 'import time; print(int(time.time() * 1000))' > $OUT/record-start.txt
  screencapture -v -V $TOTAL -x $OUT/raw.mov &
  RECORDER=$!
fi

wait $WALKTHROUGH
grep -E "DEMO_|All tests passed|Some tests failed|Timed out|EXCEPTION" $OUT/test.log
sleep 1
if [[ $MODE == simulator ]]; then
  kill -INT $RECORDER
fi
wait $RECORDER 2>/dev/null
xcrun simctl status_bar "$DEVICE" clear 2>/dev/null
kill $SERVER 2>/dev/null
echo
echo "Recorded demo-video/raw.mov. Tell Claude it's done."
