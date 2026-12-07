#!/usr/bin/env bash
# Make the demo GIFs play faster and smoother.
#
# - Static holds are shortened (mpdecimate keeps every other identical frame).
# - Everything is sped up by SPEED.
# - Motion is blended up to FPS (framerate filter); hard cuts are not blended.
#
# Usage: scripts/smooth-gifs.sh <input-dir> <output-dir>
# The originals live in git history (commit a0644c0), so run it on those:
#   git worktree add /tmp/vmax-orig a0644c0 && scripts/smooth-gifs.sh /tmp/vmax-orig/gifs gifs
set -euo pipefail

in_dir=${1:?input dir}
out_dir=${2:?output dir}
FPS=${FPS:-30}
SPEED=${SPEED:-1.4}
HOLD_KEEP=${HOLD_KEEP:-1}   # mpdecimate max: 1 = holds become ~2x shorter

mkdir -p "$out_dir"
for f in "$in_dir"/*.gif; do
  name=$(basename "$f")
  src_fps=$(ffprobe -v error -show_entries stream=avg_frame_rate -of csv=p=0 "$f")
  ffmpeg -v error -y -i "$f" -filter_complex "
    mpdecimate=hi=200:lo=50:frac=0.05:max=${HOLD_KEEP},
    setpts=N/((${src_fps})*${SPEED})/TB,
    framerate=fps=${FPS}:interp_start=0:interp_end=255:scene=8,
    split[a][b];[a]palettegen=stats_mode=diff[p];
    [b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle" \
    "$out_dir/$name.tmp.gif"
  mv "$out_dir/$name.tmp.gif" "$out_dir/$name"
  echo "$name: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")s -> $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out_dir/$name")s"
done
