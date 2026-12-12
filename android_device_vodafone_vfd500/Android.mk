#
# VFD 500 (Vodafone Smart Turbo 7)
#
LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),vfd500)

include $(call all-makefiles-under,$(LOCAL_PATH))
# all-makefiles-under only finds <dir>/*/Android.mk (one level); the prebuilt apps are deeper
include $(wildcard $(LOCAL_PATH)/prebuilt/apps/*/Android.mk)

# Prebuilt kernel: LineageOS 15.1 only defines INSTALLED_KERNEL_HEADERS when it
# builds the kernel from source, but some modules (libtinycompress, ...) depend on
# it. Provide the target with an (empty) KERNEL_OBJ/usr; those modules then use
# the bionic uapi kernel headers.
ifneq ($(TARGET_PREBUILT_KERNEL),)
.PHONY: INSTALLED_KERNEL_HEADERS
INSTALLED_KERNEL_HEADERS:
	@mkdir -p $(TARGET_OUT_INTERMEDIATES)/KERNEL_OBJ/usr/include
endif

endif
