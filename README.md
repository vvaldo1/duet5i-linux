# Duet 5i Linux

Touchscreen and auto-rotate fix for the Lenovo IdeaPad Duet 5i on Debian Linux.

Install with one command:

curl -fsSL https://raw.githubusercontent.com/vvaldo1/duet5i-linux/main/install.sh | bash

To remove it:

curl -fsSL https://raw.githubusercontent.com/vvaldo1/duet5i-linux/main/install.sh | bash -s -- --uninstall

## Optional: open icons with one tap

Double-tapping is hard on a touchscreen. Run the line for your desktop. Not sure which one you have? Run: echo $XDG_CURRENT_DESKTOP

XFCE (tested on a Duet 5i):
xfconf-query -c xfce4-desktop -p /desktop-icons/single-click -n -t bool -s true; xfconf-query -c thunar -p /misc-single-click -n -t bool -s true

KDE Plasma (checked, not tried on a tablet):
kwriteconfig6 --file kdeglobals --group KDE --key SingleClick true

GNOME (checked, not tried on a tablet; file manager only, since GNOME has no desktop icons by default):
gsettings set org.gnome.nautilus.preferences click-policy 'single'
