#!/system/bin/sh
# VFD500 charger-mode backlight fix (port of the Jelly Pro charger_bl.sh, toybox).
# The static AOSP charger only blanks fb0; the MTK lcd-backlight stays on -> white panel.
# On the charger's blank: unblank, backlight 0, blank (Android's order).
L=/sys/class/leds/lcd-backlight/brightness
FB=/sys/class/graphics/fb0/blank
ON=120
# white notification LED: on while charging, off when full
LED=/sys/class/leds/red/brightness
CAP=/sys/class/power_supply/battery/capacity
echo none > /sys/class/leds/red/trigger
n=0
last=""
while true; do
  if [ $n -eq 0 ]; then
    c=$(cat $CAP 2>/dev/null)
    if [ "$c" = "100" ]; then echo 0 > $LED; else echo 255 > $LED; fi
  fi
  n=$(( (n + 1) % 50 ))
  s=$(dmesg | grep -o 'LCD O[NF]F* Notify' | tail -n 1)
  if [ "$s" != "$last" ]; then
    case "$s" in
      "LCD OFF Notify")
        echo 0 > $FB; sleep 0.05
        echo 0 > $L;  sleep 0.05
        echo 4 > $FB ;;
      "LCD ON Notify")
        echo $ON > $L ;;
    esac
    last=$(dmesg | grep -o 'LCD O[NF]F* Notify' | tail -n 1)
  fi
  sleep 0.2
done
