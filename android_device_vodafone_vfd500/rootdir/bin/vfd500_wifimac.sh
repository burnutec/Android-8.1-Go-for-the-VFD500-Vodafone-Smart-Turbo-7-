#!/system/bin/sh
# VFD 500: make sure NVRAM holds a valid Wi-Fi MAC.
# The Nokia nvram daemon recreates APRDEB/WIFI with an all-zero MAC when it can't use
# the Alcatel-era file; the Wi-Fi driver then has no usable address.
# MAC source: /vendor/nvdata/vfd500_wifimac (12 hex digits; put the label MAC here),
# else Bluetooth address + 1, else a random locally administered address (saved).
NV=/vendor/nvdata/APCFG/APRDEB
WIFI=$NV/WIFI
SAVE=/vendor/nvdata/vfd500_wifimac
[ -s $WIFI ] || exit 0

mac=$(tr -d ': \n' < $SAVE 2>/dev/null | tr A-F a-f)
[ ${#mac} -eq 12 ] || mac=""
cur=$(xxd -s 4 -l 6 -p $WIFI)
if [ -z "$mac" ]; then
    case "$cur" in
        000000000000|ffffffffffff|000822*) ;;
        *) echo $cur > $SAVE; exit 0 ;;     # already valid: remember it
    esac
    bt=$(xxd -l 6 -p $NV/BT_Addr 2>/dev/null)
    case "$bt" in
        ""|000000000000|ffffffffffff) mac=02$(xxd -l 5 -p /dev/urandom) ;;
        *) mac=${bt:0:10}$(printf %02x $(( (0x${bt:10:2} + 1) & 255 ))) ;;
    esac
    echo $mac > $SAVE
fi
[ "$cur" = "$mac" ] && exit 0

# MAC at offset 4
o=""; i=0
while [ $i -lt 12 ]; do o="$o\\$(printf %03o 0x${mac:$i:2})"; i=$((i+2)); done
printf "$o" | dd of=$WIFI bs=1 seek=4 conv=notrunc 2>/dev/null

# trailer: 0xAA + 8-bit checksum (even bytes added, odd bytes xored)
n=$(( $(stat -c %s $WIFI) - 2 )); c=0; i=0
for b in $(xxd -p -c 1 -l $n $WIFI); do
    if [ $((i & 1)) -eq 1 ]; then c=$((c ^ 0x$b)); else c=$(((c + 0x$b) & 255)); fi
    i=$((i + 1))
done
printf "\\252\\$(printf %03o $c)" | dd of=$WIFI bs=1 seek=$n conv=notrunc 2>/dev/null
sync
log -t vfd500_wifimac "Wi-Fi MAC set to $mac"
