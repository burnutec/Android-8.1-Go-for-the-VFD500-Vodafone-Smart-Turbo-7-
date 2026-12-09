#
# LineageOS 15.1 (Android 8.1 Go) - Vodafone Smart Turbo 7 (VFD 500) = Alcatel Pixi 4 (5) 4G 5045
# MediaTek MT6735M, 1 GB RAM, 8 GB eMMC, 480x854, 32-bit kernel + userspace, single SIM
# Non-Treble: no vendor partition, vendor files live in /system/vendor.
#
DEVICE_PATH := device/vodafone/vfd500
VENDOR_PATH := vendor/vodafone/vfd500

# ---------------------------------------------------------------- Platform
TARGET_BOARD_PLATFORM := mt6737m
TARGET_BOOTLOADER_BOARD_NAME := mt6735
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true
BOARD_USES_MTK_HARDWARE := true
MTK_HARDWARE := true

TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a7
TARGET_CPU_SMP := true

# ---------------------------------------------------------------- Kernel
# Nokia-1-based 3.18.79 VFD500 kernel (VFD500_defconfig): VFD500 LCM/touch/camera
# drivers, PMIC linear charger, binder+hwbinder+vndbinder. The same kernel must also
# be in recovery: the TCL lk loads the device tree from BOOT for every boot mode.
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel
BOARD_KERNEL_IMAGE_NAME := zImage-dtb
# Keep SHORT: the TCL lk truncates the boot image cmdline at ~100 characters.
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,32N2 androidboot.selinux=permissive
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x04000000
BOARD_KERNEL_TAGS_OFFSET := 0x0e000000
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_KERNEL_TAGS_OFFSET) \
    --board VFD500

# ---------------------------------------------------------------- Partitions (/proc/partitions)
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 16777216
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 16777216
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2432696320
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_USERDATAIMAGE_PARTITION_SIZE := 4584865792
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_COPY_OUT_VENDOR := system/vendor

# ---------------------------------------------------------------- Non-Treble 8.1
# (no BOARD_VNDK_VERSION, no PRODUCT_FULL_TREBLE) -> no linker namespaces, so the
# Nokia 1 vendor blobs can load whatever system libs they need.
# HAL manifest: the Nokia vendor manifest.xml is used as /vendor/manifest.xml

# ---------------------------------------------------------------- Display / graphics (Mali-T720 r18p0)
TARGET_SCREEN_WIDTH := 480
TARGET_SCREEN_HEIGHT := 854
USE_OPENGL_RENDERER := true
NUM_FRAMEBUFFER_SURFACE_BUFFERS := 3
TARGET_USES_HWC2 := true
MAX_VIRTUAL_DISPLAY_DIMENSION := 1

# ---------------------------------------------------------------- Low RAM (Go)
MALLOC_SVELTE := true
TARGET_HAS_LOW_RAM := true
WITH_DEXPREOPT := true
DONT_DEXPREOPT_PREBUILTS := true

# ---------------------------------------------------------------- Wi-Fi (MT6627 combo via WMT)
# BOARD_WLAN_DEVICE: not set - Wi-Fi HAL comes prebuilt from the Nokia vendor
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
WIFI_DRIVER_FW_PATH_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_FW_PATH_STA := STA
WIFI_DRIVER_FW_PATH_AP := AP
WIFI_DRIVER_FW_PATH_P2P := P2P
WIFI_DRIVER_STATE_CTRL_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_STATE_ON := 1
WIFI_DRIVER_STATE_OFF := 0

# ---------------------------------------------------------------- Bluetooth / GPS / FM
BOARD_HAVE_BLUETOOTH := true
BOARD_BLUETOOTH_BDROID_BUILDCFG_INCLUDE_DIR := $(DEVICE_PATH)/bluetooth
BOARD_GPS_LIBRARIES := true
BOARD_CONNECTIVITY_MODULE := conn_soc
MTK_FM_SUPPORT := true

# ---------------------------------------------------------------- Audio / media / camera
USE_XML_AUDIO_POLICY_CONF := 1
BOARD_USES_MTK_AUDIO := true
USE_CAMERA_STUB := true
TARGET_USES_MEDIA_EXTENSIONS := true
TARGET_HAS_LEGACY_CAMERA_HAL1 := true
TARGET_CAMERA_NEEDS_CLIENT_INFO := true

# ---------------------------------------------------------------- Lights / charger
TARGET_PROVIDES_LIBLIGHT := true
BOARD_CHARGER_ENABLE_SUSPEND := true
BACKLIGHT_PATH := /sys/class/leds/lcd-backlight/brightness

# ---------------------------------------------------------------- Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.mt6735
TARGET_RECOVERY_PIXEL_FORMAT := "RGBA_8888"
BOARD_HAS_NO_SELECT_BUTTON := true

# ---------------------------------------------------------------- SELinux
# Permissive for bring-up via the kernel cmdline (userdebug/eng only).
# Device policy (sepolicy/) will be added once the services run.

# ---------------------------------------------------------------- OTA zip
# Accept any recovery naming of this phone (our TWRP builds, CRB, stock)
TARGET_OTA_ASSERT_DEVICE := vfd500,VFD500

# ---------------------------------------------------------------- Misc
BOARD_USES_PREBUILT_KERNEL := true
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_LD_SHIM_LIBS :=

-include $(VENDOR_PATH)/BoardConfigVendor.mk
