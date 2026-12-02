#!/usr/bin/env bash
set -u

export DISPLAY="${DISPLAY:-:0}"

connected() {
  xrandr --query 2>/dev/null | awk '/ connected/ { print $1 }'
}

has_mode() {
  xrandr --query 2>/dev/null |
    awk -v out="$1" -v m="$2" '
      $1 == out && / connected/ { inblock = 1; next }
      inblock && /^[^ ]/ { inblock = 0 }
      inblock && $1 == m { found = 1 }
      END { exit(found ? 0 : 1) }
    '
}

mapfile -t outs < <(connected)
[ "${#outs[@]}" -eq 0 ] && exit 0

primary=""
for o in "${outs[@]}"; do
  if has_mode "$o" "3440x1440"; then
    primary="$o"
    break
  fi
done
[ -n "$primary" ] || primary="${outs[0]}"

secondary=""
for o in "${outs[@]}"; do
  [ "$o" = "$primary" ] || secondary="$o"
done

for ws in "1: web" "3: pcode" "4: term" "5: burp" "6: goose" "8: logseq" "9: pw"; do
  i3-msg "workspace \"$ws\" output $primary" >/dev/null 2>&1
done

[ -n "$secondary" ] || exit 0

for ws in "0: workspace" "2: code"; do
  i3-msg "workspace \"$ws\" output $secondary" >/dev/null 2>&1
done
