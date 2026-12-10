#
# Copyright (C) 2026 The CyanogenMod Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

LOCAL_PATH := device/huawei/agsw09

# Inherit vendor blobs
$(call inherit-product, vendor/huawei/agsw09/agsw09-vendor.mk)

# Bluetooth feature 声明（官方放在 vendor/etc/permissions，CM14.1 的
# SystemConfig 不读 vendor 分区；缺失时 SystemServer 判定
# "Bluetooth Hardware Not Present"，不启动 BluetoothManagerService）
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:system/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:system/etc/permissions/android.hardware.bluetooth_le.xml

# WiFi feature 声明（与蓝牙同理）：缺失 android.hardware.wifi 时
# PackageManager.hasSystemFeature(FEATURE_WIFI) 为 false，Settings 的
# doUpdateTilesList 会把 WLAN 磁贴禁用（组件 disabled），设置里看不到 WiFi。
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.wifi.xml:system/etc/permissions/android.hardware.wifi.xml

# USB feature 声明：CM14.1 的 SystemConfig 只读 /system/etc/permissions
# 与 /oem，不读 /vendor/etc/permissions（官方 vendor 分区虽有这两个
# XML，但不会被解析）。缺失时 SystemServer 不启动 UsbService
# （FEATURE_USB_HOST/ACCESSORY 均 false），UsbManager.mService 为 null，
# 开发者选项 updateUsbConfigurationValues() 调用 isFunctionEnabled()
# 直接 NPE 闪退。官方固件支持 OTG（fstab 有 usbotg），故声明。
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.usb.host.xml:system/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:system/etc/permissions/android.hardware.usb.accessory.xml

# 基础硬件 feature（CM 产品配置不会自动包含 tablet_core_hardware.xml）：
# 缺失 audio.output/microphone/touchscreen/sensor/location 等会让应用
# 兼容性过滤与功能判断异常。设备树版本已按本机实际硬件裁剪（无
# compass/light/proximity/GPS/telephony/flash/fingerprint/vulkan）。
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/permissions/tablet_core_hardware.xml:system/etc/permissions/tablet_core_hardware.xml \
    frameworks/native/data/etc/android.hardware.camera.autofocus.xml:system/etc/permissions/android.hardware.camera.autofocus.xml \
    frameworks/native/data/etc/android.hardware.sensor.stepcounter.xml:system/etc/permissions/android.hardware.sensor.stepcounter.xml \
    frameworks/native/data/etc/android.software.midi.xml:system/etc/permissions/android.software.midi.xml

# 注：不声明 android.hardware.wifi.direct。声明后会启动 WifiP2pService，
# CM 的 P2P 初始化要求 init 中存在 `p2p_supplicant` 服务（qcwcn HAL 的
# 约定），本机只有 `wpa_supplicant`，P2P 初始化失败会连带主 supplicant
# 启动失败（WifiStateMachine: Failed to start supplicant!）。官方固件声明
# 且 EMUI 支持 WiFi Direct，但 CM 侧需要完整的 p2p_supplicant 集成，未完成
# 前不声明以保证 WiFi 正常。

# 相机：CM 默认相机应用 Snap（之前只打通 HAL，未把 app 编入 system；
# AOSP Camera2 由 generic_no_telephony 带进来但 CM 默认应用是 Snap）。
# 相机 feature 声明：后摄 + 前摄（AGS-W09 双摄，无闪光灯）。
PRODUCT_PACKAGES += \
    Snap

# 性能档位 power HAL（device/huawei/agsw09/power）：向 framework 报告
# 3 档 profile（省电/均衡/性能），切换 CPU governor；其余 hint 转发官方
# power.qcom.so。JNI 优先加载 /system/lib{,64}/power.agsw09.so（7.1
# classloader-namespace 不允许 dlopen /system/lib64/hw 下的库）。
PRODUCT_PACKAGES += power.agsw09
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.camera.xml:system/etc/permissions/android.hardware.camera.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:system/etc/permissions/android.hardware.camera.front.xml

# 媒体解码器：/system/etc/media_codecs.xml 用 <Include href=
# "media_codecs_google_audio.xml"/> 引入软件音频解码器（aac/mp3/vorbis/
# flac/opus 等），但 CM14.1 构建把 media_codecs_google_*.xml 只装在
# /vendor/etc，/system/etc 下缺失 → Include 解析失败 → 系统没有任何
# 软件音频解码器，MediaPlayer/SoundPool 全部解码失败（表现为无声，
# 连系统通知音都没有）。从官方 vendor 分区提取并补入 system/etc。
PRODUCT_COPY_FILES += \
    vendor/huawei/agsw09/proprietary/system/etc/media_codecs_google_audio.xml:system/etc/media_codecs_google_audio.xml \
    vendor/huawei/agsw09/proprietary/system/etc/media_codecs_google_telephony.xml:system/etc/media_codecs_google_telephony.xml \
    vendor/huawei/agsw09/proprietary/system/etc/media_codecs_google_video.xml:system/etc/media_codecs_google_video.xml

# 音频：官方 audio HAL（vendor 分区 audio.primary.msm8937.so）只从
# /system/etc 读取 mixer_paths*/audio_platform_info*，且对 msm8952 mtp
# 平台（DTB model=msm8952-snd-card-mtp）优先加载 mixer_paths_mtp.xml。
# CM system 缺该文件时回退 mixer_paths.xml（华为版但非 mtp 完整路由），
# 扬声器/耳麦路由不完整导致无声。从官方 vendor 分区提取（与官方 system
# 同源）补入。
PRODUCT_COPY_FILES += \
    vendor/huawei/agsw09/proprietary/system/etc/mixer_paths_mtp.xml:system/etc/mixer_paths_mtp.xml \
    vendor/huawei/agsw09/proprietary/system/etc/audio_platform_info.xml:system/etc/audio_platform_info.xml \
    vendor/huawei/agsw09/proprietary/system/etc/audio_platform_info_extcodec.xml:system/etc/audio_platform_info_extcodec.xml

# 相机配置：官方 EMUI 的 /system/etc/camera 是指向 /vendor/etc/camera 的
# symlink，HAL/daemon（libmmcamera2_sensor_modules）只从 /system/etc/camera
# 加载 camera_config_<product>.xml / camera_config.xml。CM system 没有该
# 目录 → 回退到 /vendor/etc/camera/camera_config.xml（只有注释的空配置）
# → sensor 自动探测 → mct_fps_table 表溢出（Publishing 0 ranges，capability
# 的 FPS range 数量字段为垃圾值）→ HAL1 的
# QCameraParameters::initDefaultParameters 越界 SIGSEGV，cameraserver 崩溃
# （Snap/Camera1 无法连接，Camera2 也随之 service unavailable）。
# AGS-W09（华为 Agassi 项目）后摄 sensor 为 s5k5e8_holitech_8579m_pad，
# 仅 camera_config_Agassi.xml 包含它（官方 vendor 分区提取）。
# 库按 camera_config_<product>.xml 查找（product 来自系统属性，具体键未知），
# 找不到时回退 camera_config.xml。CM 的 product 名（cm_agsw09 等）与官方
# 项目名（Agassi 等）不同，故：1) 安装全部官方项目配置；2) 将正确的
# Agassi 配置按所有可能的 product 名各放一份，保证命中。
PRODUCT_COPY_FILES += \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_Agassi.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Bach.xml:system/etc/camera/camera_config_Bach.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Chopin.xml:system/etc/camera/camera_config_Chopin.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Kobe.xml:system/etc/camera/camera_config_Kobe.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Selina.xml:system/etc/camera/camera_config_Selina.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Toronto.xml:system/etc/camera/camera_config_Toronto.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_cm_agsw09.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_agsw09.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_AGS-W09.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_AGS-W09HN.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_HWAGS-Q.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_msm8937.xml \
    vendor/huawei/agsw09/proprietary/system/etc/camera/camera_config_Agassi.xml:system/etc/camera/camera_config_msm8937_64.xml

# Ramdisk files
# 当前生效的 init 链：/init.rc -> /init.qcom.rc（极简适配版）-> ueventd.qcom.rc。
# 官方 ramdisk 的完整 init.huawei.*/init.target/init.qcom.* 脚本未被加载，
# 已从设备树移除（需要时从 git 历史取回）；外设配置均已在 init.qcom.rc 内。
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/fstab.qcom:root/fstab.qcom \
    $(LOCAL_PATH)/rootdir/init.qcom.rc:root/init.qcom.rc \
    $(LOCAL_PATH)/rootdir/ueventd.qcom.rc:root/ueventd.qcom.rc \
    $(LOCAL_PATH)/rootdir/sbin/busybox:root/sbin/busybox

# zram swap 初始化脚本（zram-setup 服务在 init.qcom.rc 中定义）
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/zram.sh:system/etc/zram.sh

# USB 默认功能：正式版（user）默认 MTP（「传输文件」），不启用 ADB；
# 用户可在开发者选项里打开 USB 调试。userdebug/eng 由构建系统
# （post_process_props.py）依据 default.prop 的 ro.adb.secure=0 自动追加
# adb。不要无条件写成 adb：否则正式版默认开启 adb（连电脑弹调试授权），
# 且 MTP 无法作为默认 USB 功能。
ifeq ($(TARGET_BUILD_VARIANT),user)
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += persist.sys.usb.config=mtp
endif

# WiFi：CM 构建不提供 /system/bin/wpa_supplicant（qcwcn HAL 通过 ctl.start
# 启动该路径），使用官方 vendor 7.0 二进制拷贝到 /system/bin（CM
# file_contexts 的 wpa_supplicant_exec 标签随之 auto_trans 到 wpa 域）。
# wcnss_service 已改回 /vendor/bin 原生路径启动（QCOM sepolicy 的
# wcnss_service domain_auto_trans 生效），无需再拷贝到 system。
PRODUCT_COPY_FILES += \
    vendor/huawei/agsw09/proprietary/vendor/bin/wpa_supplicant:system/bin/wpa_supplicant

# 图形：本机 MSM8917/Adreno 306 无 UBWC，华为 hwcomposer 却把 GPU client target
# 描述为 RGBA8888-UBWC，导致 HWC PrepareLayerParams 崩溃（SF 崩溃循环）。
# debug.gralloc.gfx_ubwc_disable=1 统一由 system.prop 提供（避免重复）。

# Device characteristics
PRODUCT_CHARACTERISTICS := tablet
PRODUCT_AAPT_CONFIG := normal large xlarge mdpi hdpi
PRODUCT_AAPT_PREF_CONFIG := hdpi

DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Display
PRODUCT_PROPERTY_OVERRIDES += \
    ro.sf.lcd_density=213

# Graphics
PRODUCT_PROPERTY_OVERRIDES += \
    ro.opengles.version=196610

# Dalvik
# pm.dexopt.install：CM/AOSP 默认 interpret-only（安装时只生成解释执行的
# odex，不做机器码编译），本机 4×A53 上第三方应用冷启动/运行都明显偏慢
# （38MB 的 MT 管理器冷启动 1.6s+）。改为 speed，安装时全量 AOT 编译；
# 代价是安装耗时与 /data 占用略增（3GB/32GB 足够）。注意本属性写在
# PRODUCT_PROPERTY_OVERRIDES，其在 build.prop 中后于 core_minimal.mk 的
# PRODUCT_DEFAULT_PROPERTY_OVERRIDES 写入，可覆盖默认的 interpret-only。
PRODUCT_PROPERTY_OVERRIDES += \
    dalvik.vm.heapstartsize=16m \
    dalvik.vm.heapgrowthlimit=192m \
    dalvik.vm.heapsize=512m \
    dalvik.vm.heaptargetutilization=0.75 \
    dalvik.vm.heapminfree=4m \
    dalvik.vm.heapmaxfree=8m \
    pm.dexopt.install=speed

# 存储：CM14.1 的 vold 默认走 FUSE（/system/bin/sdcard + /dev/fuse），在本
# 内核上 FUSE 挂载失败（sdcard 退出成僵尸、vold 无限打印 "Waiting for FUSE
# to spin up..."），/storage/emulated/0 不可用；相机等 app 因存储不可用而
# 崩溃（Camera2: No possible values for pref_camera_storage_key）。
# 内核已注册 sdcardfs 2.1.3（CONFIG_SDCARD_FS=y），改用内核 sdcardfs。
PRODUCT_PROPERTY_OVERRIDES += \
    ro.sys.sdcardfs=true \
    persist.sys.sdcardfs=force_on

# WiFi
PRODUCT_PROPERTY_OVERRIDES += \
    wifi.interface=wlan0

# Media
PRODUCT_PROPERTY_OVERRIDES += \
    media.aac_51_output_enabled=true \
    mm.enable.smoothstreaming=true

# Tethering
PRODUCT_PROPERTY_OVERRIDES += \
    ro.tether.denied=false

# CM_AGS_W09: 不需要的系统应用已在来源处移除：
# - AudioFX：vendor/cm/config/common.mk（本机 AudioEffect 引擎不可用，
#   服务反复 NPE 崩溃）；
# - Contacts（通讯录）：build/target/product/core.mk（平板无通讯场景）。
# 注：产品 makefile 里的 PRODUCT_PACKAGES filter-out 无法跨继承节点
# 移除其他节点（如 build/target、vendor/cm）加入的包，必须在加入处
# 修改。
