# NewPipe (GPL-3.0, https://newpipe.net) - lightweight YouTube client, no Google services needed.
# Installed as an updatable user-style app (original signature kept, data in /data).
LOCAL_PATH := $(call my-dir)

ifneq ($(wildcard $(LOCAL_PATH)/NewPipe.apk),)
include $(CLEAR_VARS)
LOCAL_MODULE := NewPipe
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_SRC_FILES := NewPipe.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_DEX_PREOPT := false
# system apps don't get native libs extracted at install time -> let the build do it
LOCAL_PREBUILT_JNI_LIBS := \
    @lib/armeabi-v7a/libsqliteJni.so \
    @lib/armeabi-v7a/libandroidx.graphics.path.so
include $(BUILD_PREBUILT)
endif
