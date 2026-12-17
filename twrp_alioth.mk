#
# Alioth (Redmi K40 / POCO F3 / Mi 11X) — TWRP product definition
# Copyright (C) 2026 VastCoreOS3
#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Lunch target: twrp_alioth-eng
#

PRODUCT_RELEASE_NAME := alioth
DEVICE_PATH := device/xiaomi/$(PRODUCT_RELEASE_NAME)

# Board and product halves of the tree
$(call inherit-product, $(DEVICE_PATH)/device.mk)

# TWRP common configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# Product identity (must come after all inherits)
PRODUCT_NAME := twrp_$(PRODUCT_RELEASE_NAME)
PRODUCT_DEVICE := $(PRODUCT_RELEASE_NAME)
PRODUCT_BRAND := Redmi
PRODUCT_MANUFACTURER := Xiaomi
PRODUCT_MODEL := Redmi K40

# Locales shipped with the recovery UI
PRODUCT_LOCALES += en_US zh_CN zh_TW

PRODUCT_GMS_CLIENTID_BASE := android-xiaomi
