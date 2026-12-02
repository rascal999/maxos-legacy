#!/usr/bin/env bash
set -u

export DISPLAY="${DISPLAY:-:0}"

connected() {
  xrandr --query 2>/dev/null | awk '/ connected/ { print $1 }'
}

size_of() {
  xrandr --query 2>/dev/null | awk -v out="$1" '
    $1 == out && / connected/ {
      for (i = 1; i <= NF; i++) {
        if ($i ~ /^[0-9]+x[0-9]+\+/) { print $i; exit }
      }
    }
  '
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

mode_of() {
  xrandr --query 2>/dev/null |
    awk -v out="$1" '
      $1 == out && / connected/ { inblock = 1; next }
      inblock && /^[^ ]/ { inblock = 0 }
      inblock && $1 ~ /^[0-9]+x[0-9]+$/ { print $1; exit }
    '
}

rate_of() {
  xrandr --query 2>/dev/null |
    awk -v out="$1" -v m="$2" -v target="${3:-144}" '
      $1 == out && / connected/ { inblock = 1; next }
      inblock && /^[^ ]/ { inblock = 0 }
      inblock && $1 == m {
        for (i = 2; i <= NF; i++) {
          v = $i; gsub(/[*+]/, "", v)
          val = v + 0
          if (val <= 0) continue
          diff = val - target; if (diff < 0) diff = -diff
          if (diff < 0.5 && chosen == "") chosen = sprintf("%.2f", val)
          if (val > best) best = val
        }
      }
      END {
        if (chosen != "") print chosen
        else if (best > 0) printf "%.2f", best
      }
    '
}

max_rate() {
  xrandr --query 2>/dev/null |
    awk -v out="$1" '
      $1 == out && / connected/ { inblock = 1; next }
      inblock && /^[^ ]/ { inblock = 0 }
      inblock && $1 ~ /^[0-9]+x[0-9]+$/ {
        for (i = 2; i <= NF; i++) {
          v = $i; gsub(/[*+]/, "", v)
          if ((v + 0) > best) best = v + 0
        }
      }
      END { if (best > 0) printf "%.2f", best }
    '
}

apply_output() {
  local out="$1" pos="$2" target="$3" extra="${4:-}" mode rate
  mode="$(mode_of "$out")"
  rate="$(rate_of "$out" "$mode" "$target")"
  [ -n "$rate" ] || rate="$(max_rate "$out")"
  if [ -n "$mode" ] && [ -n "$rate" ]; then
    xrandr --output "$out" $extra --mode "$mode" --rate "$rate" --pos "$pos"
  else
    xrandr --output "$out" $extra --auto --pos "$pos"
  fi
}

mapfile -t outs < <(connected)
if [ "${#outs[@]}" -eq 0 ]; then
  echo "rig-monitors: no connected outputs" >&2
  exit 1
fi

primary=""
for o in "${outs[@]}"; do
  if has_mode "$o" "3440x1440"; then
    primary="$o"
    break
  fi
done
[ -n "$primary" ] || primary="${outs[0]}"

apply_output "$primary" 0x0 144 --primary || exit 1

xpos="$(size_of "$primary" | sed 's/+.*//; s/x.*//')"
[ -n "$xpos" ] || xpos=0

for o in "${outs[@]}"; do
  [ "$o" = "$primary" ] && continue
  apply_output "$o" "${xpos}x0" 120 || continue
  w="$(size_of "$o" | sed 's/+.*//; s/x.*//')"
  [ -n "$w" ] && xpos=$((xpos + w))
done

xrandr --output "$primary" --primary >/dev/null 2>&1 || true
