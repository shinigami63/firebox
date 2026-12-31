# Plays a test inside the packed game, so a file that is in the project but not on the phone is noticed.
# tools/packtest.sh test_player [seconds]     PART, SEED, SECS and WAY are passed on. KEEP=1 uses the pack made last time
set -e; cd "$(dirname "$0")/.."; R=$PWD; W=${WORK:-/tmp/firebox_pack}; mkdir -p $W/empty
if [ -z "$KEEP" ] || [ ! -f $W/fb.zip ]; then
	cp export_presets.cfg $W/presets.bak; trap 'cp $W/presets.bak $R/export_presets.cfg' EXIT      # the tests go into this pack only
	sed -i 's/exclude_filter="test_\*,/exclude_filter="/' export_presets.cfg; godot --headless --path . --export-pack Android $W/fb.zip > $W/export.log 2>&1 || { tail $W/export.log; exit 1; }
	cp $W/presets.bak export_presets.cfg; trap - EXIT
fi
python3 tools/packed.py $W/fb.zip || true; cd $W/empty; timeout ${2:-500} godot --headless --fixed-fps 30 --main-pack $W/fb.zip --audio-driver Dummy res://$1.tscn > $W/$1.log 2>&1 || true
grep -A3 -E "SCRIPT ERROR|^ERROR|Parse Error|SILENT|STUCK|CANT|EMPTY|BAD " $W/$1.log | sort | uniq -c | sort -rn | head -40; tail -3 $W/$1.log
