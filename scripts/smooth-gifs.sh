#!/usr/bin/env bash
# Turn the original demo GIFs into faster, smoother H.264 MP4s (+ poster JPGs).
#
# - Static holds are shortened (mpdecimate keeps every other identical frame).
# - Everything is sped up by SPEED.
# - Motion is blended up to FPS (framerate filter); hard cuts are not blended.
#
# MP4 instead of GIF: the smoothed 30 fps GIFs were ~6 MB / 440 frames each and
# rendered black on the user's phone. Video plays everywhere and is far smaller.
#
# Usage: scripts/smooth-gifs.sh <input-gif-dir> <output-dir>
# The original GIFs live in git history (commit a0644c0):
#   git worktree add /tmp/vmax-orig a0644c0 && scripts/smooth-gifs.sh /tmp/vmax-orig/gifs media
set -euo pipefail

in_dir=${1:?input dir}
out_dir=${2:?output dir}
FPS=${FPS:-30}
SPEED=${SPEED:-1.4}
HOLD_KEEP=${HOLD_KEEP:-1}   # mpdecimate max: 1 = holds become ~2x shorter
CRF=${CRF:-20}

mkdir -p "$out_dir"
for f in "$in_dir"/*.gif; do
  name=$(basename "$f" .gif)
  src_fps=$(ffprobe -v error -show_entries stream=avg_frame_rate -of csv=p=0 "$f")
  ffmpeg -v error -y -i "$f" -vf "
    mpdecimate=hi=200:lo=50:frac=0.05:max=${HOLD_KEEP},
    setpts=N/((${src_fps})*${SPEED})/TB,
    framerate=fps=${FPS}:interp_start=0:interp_end=255:scene=8,
    crop=trunc(iw/2)*2:trunc(ih/2)*2:0:0,format=yuv420p" \
    -an -c:v libx264 -preset veryslow -crf "$CRF" -profile:v high -tune animation \
    -movflags +faststart "$out_dir/$name.mp4"
  ffmpeg -v error -y -i "$out_dir/$name.mp4" -frames:v 1 -q:v 3 "$out_dir/$name.jpg"
  echo "$name: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f")s -> $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out_dir/$name.mp4")s, $(du -h "$out_dir/$name.mp4" | cut -f1)"
done
