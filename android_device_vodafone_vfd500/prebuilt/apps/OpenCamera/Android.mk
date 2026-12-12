# Open Camera (GPL-3.0, https://opencamera.org.uk / F-Droid net.sourceforge.opencamera).
# Replaces Camera2: with this phone's untuned ov5670, Open Camera gives normal colours.
# Put the F-Droid APK here as OpenCamera.apk.
LOCAL_PATH := $(call my-dir)

ifneq ($(wildcard $(LOCAL_PATH)/OpenCamera.apk),)
include $(CLEAR_VARS)
LOCAL_MODULE := OpenCamera
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_SRC_FILES := OpenCamera.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_OVERRIDES_PACKAGES := Camera2 Snap
LOCAL_DEX_PREOPT := false
include $(BUILD_PREBUILT)
endif
