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

# CM_AGS_W09: 启用 64 位用户态（abilist64=arm64-v8a，zygote64_32）。
# vendor 的相机 HAL（camera.msm8937.so）只有 32 位，CM 上游已把
# cameraserver/mediaserver/audioserver/drmserver 固定为 32 位
# （LOCAL_32_BIT_ONLY），32 位服务可正常加载 32 位 vendor HAL。
# 必须在 full_base.mk（会继承 core_minimal.mk 写入 zygote32 默认值）
# 之前继承 core_64_bit.mk。
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, vendor/cm/config/common_full_tablet_wifionly.mk)
# 注：AudioFX/Contacts 已分别在 vendor/cm/config/common.mk 与
# build/target/product/core.mk 的来源列表中移除（产品 makefile 的
# filter-out 无法跨继承节点移除其他节点加入的包）。
$(call inherit-product, device/huawei/agsw09/device.mk)

PRODUCT_NAME := cm_agsw09
PRODUCT_DEVICE := agsw09
PRODUCT_BRAND := Huawei
PRODUCT_MODEL := AGS-W09
PRODUCT_MANUFACTURER := Huawei

PRODUCT_GMS_CLIENTID_BASE := android-huawei
