LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)

LOCAL_MODULE := power.agsw09
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_TAGS := optional
LOCAL_SRC_FILES := power_agsw09.c
LOCAL_SHARED_LIBRARIES := liblog libcutils libhardware
# system_server 为 64 位；同时编 32 位供潜在 32 位客户端
LOCAL_MULTILIB := both

include $(BUILD_SHARED_LIBRARY)
