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

# Platform
TARGET_BOARD_PLATFORM := msm8937
TARGET_BOOTLOADER_BOARD_NAME := msm8937
TARGET_NO_BOOTLOADER := true

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv7-a-neon
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

# CM_AGS_W09: 用户态同时支持 64/32 位（core_64_bit.mk 也会设置，
# 这里显式声明，确保 build/core/config.mk 生成 abilist64=arm64-v8a）。
TARGET_SUPPORTS_64_BIT_APPS := true
TARGET_SUPPORTS_32_BIT_APPS := true

TARGET_CPU_SMP := true
TARGET_USES_ION := true

# Kernel
BOARD_KERNEL_IMAGE_NAME := Image.gz-dtb
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_SOURCE := kernel/huawei/agsw09
TARGET_KERNEL_CONFIG := merge_msm8937_64_defconfig
TARGET_KERNEL_HEADER_ARCH := arm64

BOARD_KERNEL_CMDLINE := console=ttyHSL0,115200,n8 androidboot.console=ttyHSL0 androidboot.hardware=qcom msm_rtb.filter=0x237 ehci-hcd.park=3 androidboot.bootdevice=7824900.sdhci lpm_levels.sleep_disabled=1 androidboot.selinux=enforcing
BOARD_KERNEL_BASE := 0x80000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_KERNEL_TAGS_OFFSET := 0x00000100

# Partitions (GPT 实测)
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 83886080
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 83886080
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3154116608
BOARD_CACHEIMAGE_PARTITION_SIZE := 268435456
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_PARTITION_SIZE := 25175648256
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_HAS_LARGE_FILESYSTEM := true

# Recovery
# TWRP 使用专用 fstab（TWRP 格式：挂载点第一列）。不能直接用 Android 的
# fs_mgr 格式 fstab.qcom——TWRP 3.1.1 会把设备路径当挂载点、解析失败，
# 表现为 Install 镜像列表缺少 vendor 等分区。
TARGET_RECOVERY_FSTAB := device/huawei/agsw09/recovery/root/etc/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := "RGBX_8888"
TARGET_RECOVERY_DEVICE_DIRS := device/huawei/agsw09
BOARD_USES_MMCUTILS := true
BOARD_HAS_NO_SELECT_BUTTON := true

# WiFi
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
# WCNSS/prima 使用 qcwcn HAL（hardware/qcom/wlan/qcwcn/wifi_hal），
# 未设置时 WifiService 链接的是空 stub HAL（startHal 返回 NOT_SUPPORTED，
# 报 "Failed to start HAL"）
BOARD_WLAN_DEVICE := qcwcn

# Bluetooth
# WCNSS 集成 BT：HCI 走 SMD 通道（/dev/smd2 ACL、/dev/smd3 CMD），
# 由 libbt-vendor（hardware/qcom/bt/msm8992，qcom 用户态 HAL）直接读写，
# 内核无需 CONFIG_BT_HCIUART。不设置 qcom.bluetooth.soc（默认 SMD 路径）。
BOARD_HAVE_BLUETOOTH := true
BOARD_HAVE_BLUETOOTH_QCOM := true

# SELinux
# 引入 QCOM 通用 + msm8937 平台策略（/dev/kgsl-3d0→gpu_device、
# /dev/msm_camera→video_device、wcnss/sensors/audio 域规则与节点标签）。
# 本设备此前只加了设备自己的 sepolicy 目录，QCOM 规则从未编入，导致
# enforcing 下 kgsl/media/audio/sensors 等大量访问被拒。
# QCOM 官方要求该 include 放在设备自己的 BOARD_SEPOLICY_DIRS 之前。
include device/qcom/sepolicy/sepolicy.mk
BOARD_SEPOLICY_DIRS += device/huawei/agsw09/sepolicy

# Assert
# OTA updater assert 列表：agsw09 是 CM PRODUCT_DEVICE（CM 系统内 OTA 升级时
# ro.product.device=agsw09）；AGS-W09/HWAGS-Q 是官方/华为命名（TWRP 或官方
# 系统下的 ro.product.device）。缺 agsw09 时 CM 自己的 OTA 升级也 assert 失败。
TARGET_OTA_ASSERT_DEVICE := agsw09,AGS-W09,HWAGS-Q

# No separate vendor image: official vendor partition is kept untouched
TARGET_COPY_OUT_VENDOR := system/vendor

# ---- TWRP 3.1.1（TeamWin android-7.1 分支，bootable/recovery twrp-7.1） ----
# 中文：TWRP 3.1.1 自带 extra-languages/zh_CN，默认语言设为简体中文
TW_DEFAULT_LANGUAGE := zh_CN
TW_EXTRA_LANGUAGES := true
# 设备名：显示为版本后缀（如 3.1.1-AGS-W09）；zip 的 updater-script
# assert 使用 recovery 的 ro.product.device（由 TARGET_DEVICE=agsw09 生成）
TW_DEVICE_VERSION := AGS-W09
# 800x1280 / 213dpi
TW_THEME := portrait_hdpi
TW_MAX_BRIGHTNESS := 255
TW_BRIGHTNESS_PATH := /sys/class/leds/lcd-backlight/brightness
# CPU 温度：华为 msm8937 的 thermal_zone0 是 pa_therm0（-40 无效值），
# CPU 温度在 tsens_tz_sensor0（实测 zone4，单位℃）。旧版 TWRP 显示异常
# 即因默认读 zone0。
TW_CUSTOM_CPU_TEMP_PATH := /sys/class/thermal/thermal_zone4/temp
TW_NO_SCREEN_BLANK := true
TW_EXCLUDE_SUPERSU := true
# 触摸屏会上报 EV_REL，TWRP 默认据此绘制鼠标指针（屏幕中心出现光标）；
# 本设备无鼠标需求，禁用鼠标光标。
TW_NO_MOUSE_CURSOR := true
