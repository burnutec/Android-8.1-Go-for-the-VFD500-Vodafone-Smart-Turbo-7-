# VFD 500 kernel patches

These apply on top of the pristine **Nokia 1 (FRT)** kernel source
(TAG V1.43E, https://www.nokia.com/en_int/phones/opensource), which is the
VFD500 kernel base. They are `git format-patch` exports of every VFD500
commit after the Nokia import.

## Apply

    git clone <nokia-1-kernel>  android_kernel_vodafone_vfd500
    cd android_kernel_vodafone_vfd500
    git am device/vodafone/vfd500/patches/kernel/*.patch
    # build with VFD500_defconfig (added by 0001)

## Series

0001  board support (dts, VFD500_defconfig, LCM panels, s5k5e8 sensor, flashlight)
0002  no early-mount vendor node (vendor lives in /system)
0003  MD1 reserved memory 48MB  (superseded by 0012 - kept for honest history)
0004  flashlight: don't select missing pinctrl states (camera-open oops)
0005  flashlight: skip missing pinctrl states (the built copy)
0006  camera: ov5670 MIPI settle 0x41, add gc0310 front sensor
0007  touch (cap_touch_bak) + PMIC charger fixes
0008  battery: no ID resistor -> profile 0 (unblocks charging)
0009  README
0010  camera: keep SUB (front) slot unpowered
0011  flash pins GPIO97 (enable/torch) + GPIO98 (flash), from the stock TCL kernel
0012  modem: enable eMMC OTP (/dev/otp) + MD1 region back to stock 56MB+64KB

0003 then 0012 touch the same MD1 size line; applied in order the net result is
the correct 0x3810000. Squash them if you prefer a clean tree.
