#!/usr/bin/env bash
# One-command touchscreen + auto-rotate setup for the Lenovo IdeaPad Duet 5i on Debian (X11, e.g. XFCE).
#
# Install:    curl -fsSL https://raw.githubusercontent.com/vvaldo1/duet5i-linux/main/install.sh | bash
# Uninstall:  curl -fsSL https://raw.githubusercontent.com/vvaldo1/duet5i-linux/main/install.sh | bash -s -- --uninstall

set -euo pipefail

BIN="$HOME/.local/bin/auto-rotate.sh"
AUTOSTART="$HOME/.config/autostart/duet5i-auto-rotate.desktop"

say() { printf '\033[1;34m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mError: %s\033[0m\n' "$*" >&2; exit 1; }

stop_running() {
  pkill -f "$BIN" 2>/dev/null || true
  pkill monitor-sensor 2>/dev/null || true
}

if [ "${1:-}" = "--uninstall" ]; then
  say "Removing auto-rotate"
  stop_running
  rm -f "$BIN" "$AUTOSTART" "$HOME/.config/autostart/touchscreen.desktop" "$HOME/.config/rotation-locked"
  say "Done. Restart to go back to Debian's defaults."
  exit 0
fi

# ---- checks
command -v apt-get >/dev/null || die "This needs Debian or Ubuntu."
if [ "${XDG_SESSION_TYPE:-x11}" = "wayland" ]; then
  die "You're on Wayland. This works on X11 desktops like XFCE. Log out, pick an X11 session, and run it again."
fi

# ---- 1. tools
say "Installing the tools (you may be asked for your password)"
sudo apt-get install -y iio-sensor-proxy x11-xserver-utils xinput >/dev/null

# ---- 2. the script
say "Writing the auto-rotate script"
mkdir -p "$(dirname "$BIN")"
cat > "$BIN" <<'EOF'
#!/usr/bin/env bash
# Turns the screen and the touch input together when the tablet is tilted.
# Pause:  touch ~/.config/rotation-locked     Resume:  rm ~/.config/rotation-locked
touch_ids() { xinput list | grep -i 'HIMX' | grep -i 'pointer' | sed -n 's/.*id=\([0-9]*\).*/\1/p'; }
OUTPUT="$(xrandr --query | awk '/ connected/ {print $1; exit}')"
apply() {
  case "$1" in
    normal)    rot=normal;   m="1 0 0 0 1 0 0 0 1" ;;
    left-up)   rot=left;     m="0 -1 1 1 0 0 0 0 1" ;;
    bottom-up) rot=inverted; m="-1 0 1 0 -1 1 0 0 1" ;;
    right-up)  rot=right;    m="0 1 0 -1 0 1 0 0 1" ;;
    *) return ;;
  esac
  xrandr --output "$OUTPUT" --rotate "$rot"
  for id in $(touch_ids); do xinput set-prop "$id" "Coordinate Transformation Matrix" $m 2>/dev/null; done
}
sleep 3
apply right-up   # start in landscape (the panel is natively portrait, so landscape is "right")
stdbuf -oL monitor-sensor | while read -r line; do
  [ -e "$HOME/.config/rotation-locked" ] && continue
  case "$line" in
    *"orientation changed:"*) apply "${line##*: }" ;;
    *"Has accelerometer (orientation: "*) o="${line#*orientation: }"; apply "${o%%[,)]*}" ;;
  esac
done
EOF
chmod +x "$BIN"

# ---- 3. start at login
say "Setting it to start when you log in"
mkdir -p "$(dirname "$AUTOSTART")"
rm -f "$HOME/.config/autostart/touchscreen.desktop"   # older manual setup, replaced by this
printf '[Desktop Entry]\nType=Application\nName=Duet 5i auto-rotate\nExec=%s\n' "$BIN" > "$AUTOSTART"

# ---- 4. start now
stop_running
(nohup "$BIN" >/dev/null 2>&1 &)

say "All set. Give it 3 seconds, then tilt the tablet."
echo "    Pause rotation:  touch ~/.config/rotation-locked"
echo "    Resume:          rm ~/.config/rotation-locked"
