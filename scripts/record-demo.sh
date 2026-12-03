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

# One line per scene in integration_test/demo_walkthrough_test.dart.
NARRATION=(
  "This is BetSafe, a sports picks app where every coin is virtual. Getting started takes one step: enter your name. No passwords, and no real money."
  "The Games screen lists today's matchups across football, basketball, hockey and baseball, with search, filters and favorite teams close at hand."
  "To make a pick, choose a team and a stake. BetSafe shows exactly what you could win, and a daily limit keeps play balanced."
  "Demo games play out as a live simulation, so the full experience is ready any time."
  "When a pick wins, coins rain down, the payout counts up, and you earn a card pack."
  "Three taps open the pack and reveal a team card. Cards come in four rarities: Starter, Rare, Epic and Legendary."
  "Every card lands in your Collection, grouped by rarity, with duplicates marked as tradeable."
  "Trading lets players swap cards. Choose a player, pick a card to give and one to get, then send the offer."
  "The other player sees the offer waiting, and with one tap, the cards change hands."
  "BetSafe. All the fun of game day, with none of the real money risk."
)

# The most natural voice installed, falling back to Samantha.
VOICE=Samantha
for candidate in "Ava (Premium)" "Zoe (Premium)" "Evan (Premium)" "Ava (Enhanced)" "Zoe (Enhanced)" "Evan (Enhanced)"; do
  if say -v '?' | grep -q "^$candidate "; then VOICE=$candidate; break; fi
done
echo "Voice: $VOICE" | tee $OUT/voice.txt

HOLDS=()
for i in {1..${#NARRATION[@]}}; do
  say -v "$VOICE" -r 172 -o $OUT/voice-$i.aiff "${NARRATION[$i]}"
  afconvert -f WAVE -d LEI16@44100 $OUT/voice-$i.aiff $OUT/voice-$i.wav
  rm $OUT/voice-$i.aiff
  seconds=$(afinfo $OUT/voice-$i.wav | awk '/estimated duration/ {print $3}')
  HOLDS+=$(python3 -c "print(int($seconds * 1000) + 900)")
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

# Record the screen while the walkthrough runs. The recorder fails while the
# simulator window is still appearing, so give it time and a few tries.
sleep 5
RECORDER=
for attempt in {1..8}; do
  # After four tries, fall back to the simulator's default video format.
  if (( attempt <= 4 )); then codec=(--codec=h264); else codec=(); fi
  xcrun simctl io "$DEVICE" recordVideo $codec --force $OUT/raw.mov 2> $OUT/record.log &
  RECORDER=$!
  for _ in {1..30}; do
    grep -q "Recording started" $OUT/record.log 2>/dev/null && break 2
    kill -0 $RECORDER 2>/dev/null || break
    sleep 0.2
  done
  kill -INT $RECORDER 2>/dev/null
  echo "Recorder not ready yet (try $attempt of 8)..."
  sleep 3
done
if ! grep -q "Recording started" $OUT/record.log 2>/dev/null; then
  echo "The simulator would not record:"
  cat $OUT/record.log
  kill $SERVER 2>/dev/null
  exit 1
fi
python3 -c 'import time; print(int(time.time() * 1000))' > $OUT/record-start.txt
flutter test integration_test/demo_walkthrough_test.dart -d "$DEVICE" \
  --dart-define=DEMO_HOLDS=${(j:,:)HOLDS} 2>&1 | tee $OUT/test.log
sleep 1
kill -INT $RECORDER
wait $RECORDER 2>/dev/null
xcrun simctl status_bar "$DEVICE" clear 2>/dev/null
kill $SERVER 2>/dev/null
echo
echo "Recorded demo-video/raw.mov. Tell Claude it's done."
