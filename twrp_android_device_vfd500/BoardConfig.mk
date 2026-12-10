#
# TWRP for Vodafone Smart Turbo 7 (VFD 500) = Alcatel Pixi 4 (5) 4G 5045
# (MT6735M, arm32, 32-bit binder, A-only, non-SAR, no vendor partition)
# omni twrp-7.1 minimal manifest (Android 7.1 base). Layout follows the working XS15 tree.
# Values from the phone: /proc/partitions, by-name links, scatter, stock boot/recovery headers,
# fb0 sysfs (480x854, 32 bpp, stride 1920).
#

# The build looks for device/<vendor>/<PRODUCT_DEVICE>, so in the TWRP source
# this folder must be copied to device/vodafone/vfd500 (not twrp7_vfd500).
DEVICE_PATH := device/vodafone/vfd500

# Arch
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a7

TARGET_BOARD_PLATFORM := mt6735m
TARGET_BOOTLOADER_BOARD_NAME := mt6735
TARGET_NO_BOOTLOADER := true

# Kernel
# The TCL lk loads the device tree from the BOOT partition, also when it starts
# recovery, so the recovery kernel must match the kernel in boot:
#   prebuilt/zImage-dtb                = stock TCL 3.18.19 (same as CRB 6.6) -> use while stock/LOS 14.1 is in boot
#   prebuilt/zImage-dtb.vfd500-nokiak  = Nokia-1-based 3.18.79 VFD500 kernel  -> copy over zImage-dtb once the Oreo ROM is in boot
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/zImage-dtb
# Keep SHORT: the TCL lk truncates the boot image cmdline at ~100 characters.
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,32N2 androidboot.selinux=permissive
# 7.1 base: 32-bit binder is the default here, nothing to set
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x04000000
BOARD_KERNEL_TAGS_OFFSET := 0x0e000000
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)

# Partitions (/proc/partitions + scatter): boot/recovery 16 MiB, system 2320 MiB, cache 512 MiB
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 16777216
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 16777216
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2432696320
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_SYSTEMIMAGE_PARTITION_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_USE_EXT4 := true
# no vendor partition: vendor lives in /system/vendor
TARGET_COPY_OUT_VENDOR := system/vendor

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/etc/recovery.fstab
# mtkfb 32 bpp; if red/blue come out swapped, change to BGRA_8888
TARGET_RECOVERY_PIXEL_FORMAT := RGBA_8888
BOARD_HAS_NO_SELECT_BUTTON := true
BOARD_SUPPRESS_SECURE_ERASE := true

# ---------------------------------------------------------------- TWRP
# Panel: 480x854 FWVGA DSI (ILI9806E / JD9161BA / ST7701), framebuffer is exactly 480x854
TW_THEME := portrait_hdpi
TARGET_SCREEN_WIDTH := 480
TARGET_SCREEN_HEIGHT := 854
TW_DEVICE_VERSION := vfd500
TW_EXTRA_LANGUAGES := false
TW_SCREEN_BLANK_ON_BOOT := true
TW_MAX_BRIGHTNESS := 255
TW_DEFAULT_BRIGHTNESS := 160
TW_BRIGHTNESS_PATH := "/sys/class/leds/lcd-backlight/brightness"
TW_USE_TOOLBOX := true
TW_INCLUDE_NTFS_3G := false
TW_INCLUDE_FB2PNG := true
RECOVERY_SDCARD_ON_DATA := true
TW_INTERNAL_STORAGE_PATH := "/data/media/0"
TW_INTERNAL_STORAGE_MOUNT_POINT := "data"
TW_EXTERNAL_STORAGE_PATH := "/external_sd"
TW_EXTERNAL_STORAGE_MOUNT_POINT := "external_sd"
TW_HAS_MTP := true
TW_MTP_DEVICE := /dev/mtp_usb

# /data on the current LOS 14.1 is FDE-encrypted (footer in metadata, p19). Nothing is
# stored there, so use Wipe -> Format Data instead of decrypting.
# TW_INCLUDE_CRYPTO := true
