#
# LineageOS 15.1 Go - Vodafone Smart Turbo 7 (VFD 500)
#
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
# Android Go (low RAM) defaults: ro.config.low_ram, lmk tuning, dex/heap limits
$(call inherit-product, $(SRC_TARGET_DIR)/product/go_defaults.mk)

$(call inherit-product, device/vodafone/vfd500/device.mk)

# Lineage: minimal app set + telephony (lighter than common_full_phone for 1 GB)
$(call inherit-product, vendor/lineage/config/common_mini_phone.mk)

PRODUCT_DEVICE := vfd500
PRODUCT_NAME := lineage_vfd500
PRODUCT_BRAND := Vodafone
PRODUCT_MODEL := VFD 500
PRODUCT_MANUFACTURER := TCL
PRODUCT_RELEASE_NAME := Smart Turbo 7

PRODUCT_BUILD_PROP_OVERRIDES += \
    TARGET_DEVICE=VFD500 \
    PRODUCT_NAME=VFD500

TARGET_VENDOR_PRODUCT_NAME := VFD500
TARGET_VENDOR_DEVICE_NAME := VFD500
