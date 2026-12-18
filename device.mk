#
# Alioth (Redmi K40 / POCO F3 / Mi 11X) — TWRP product configuration
# Copyright (C) 2026 VastCoreOS3
#
# SPDX-License-Identifier: GPL-3.0-or-later
#

DEVICE_PATH := device/xiaomi/alioth

# ---------------------------------------------
# Base product
# ---------------------------------------------
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/gsi_keys.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)

# ---------------------------------------------
# Platform level
# ---------------------------------------------
# The vendor blobs are built against API 30 with a VNDK 31 vendor side.
PRODUCT_SHIPPING_API_LEVEL := 30
PRODUCT_TARGET_VNDK_VERSION := 31
PRODUCT_SOONG_NAMESPACES += $(DEVICE_PATH)

# TW_FRAMERATE lives in BoardConfig.mk: it is consumed by twrp's board-stage
# soong configuration, not by product config.

# ---------------------------------------------
# Dynamic partitions / virtual A/B
# ---------------------------------------------
PRODUCT_USE_DYNAMIC_PARTITIONS := true
ENABLE_VIRTUAL_AB := true
AB_OTA_UPDATER := true

AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    system \
    system_ext \
    product \
    vendor \
    vendor_boot \
    odm \
    vbmeta \
    vbmeta_system

# MIUI OTA signing key, needed to verify stock packages
PRODUCT_EXTRA_RECOVERY_KEYS += \
    $(DEVICE_PATH)/security/miui_releasekey

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=ext4 \
    POSTINSTALL_OPTIONAL_system=true

# ---------------------------------------------
# A/B slot control
# ---------------------------------------------
PRODUCT_PACKAGES += \
    android.hardware.boot@1.1-impl \
    android.hardware.boot@1.1-service \
    bootctrl.xiaomi_sm8250.recovery \
    android.hardware.boot@1.1-impl-qti.recovery

# ---------------------------------------------
# OTA / sideload stack
# ---------------------------------------------
PRODUCT_PACKAGES += \
    otapreopt_script \
    checkpoint_gc \
    cppreopts.sh \
    update_engine \
    update_verifier \
    update_engine_sideload

# ---------------------------------------------
# fastbootd
# ---------------------------------------------
PRODUCT_PACKAGES += \
    android.hardware.fastboot@1.0-impl-mock \
    android.hardware.fastboot@1.0-impl-mock.recovery \
    fastbootd

# ---------------------------------------------
# Libraries that must be present inside the recovery ramdisk
# ---------------------------------------------
TARGET_RECOVERY_DEVICE_MODULES += \
    libion \
    vendor.display.config@1.0 \
    vendor.display.config@2.0

# libion already comes in through TARGET_RECOVERY_DEVICE_MODULES above. The
# display.config pair is kept explicit on purpose: they are installed to
# system_ext (commonsys-intf) rather than system/lib64, and losing them means
# the recovery UI cannot bring up the display. Verify against the built ramdisk
# before treating any of these three lines as redundant.
RECOVERY_LIBRARY_SOURCE_FILES += \
    $(TARGET_OUT_SHARED_LIBRARIES)/libion.so \
    $(TARGET_OUT_SYSTEM_EXT_SHARED_LIBRARIES)/vendor.display.config@1.0.so \
    $(TARGET_OUT_SYSTEM_EXT_SHARED_LIBRARIES)/vendor.display.config@2.0.so

# ---------------------------------------------
# Qualcomm FBE decryption
# ---------------------------------------------
PRODUCT_PACKAGES += \
    qcom_decrypt \
    qcom_decrypt_fbe

TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true
TW_INCLUDE_FBE_METADATA_DECRYPT := true
BOARD_USES_QCOM_FBE_DECRYPTION := true
BOARD_USES_METADATA_PARTITION := true

# ---------------------------------------------
# Platform version / patch level
# ---------------------------------------------
# Recovery only needs these to be newer than anything it may encounter; the
# real SPL of the installed ROM is read at runtime.
PLATFORM_VERSION := 99.87.36
PLATFORM_SECURITY_PATCH := 2127-12-31
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# ---------------------------------------------
# Vibrator HAL
# ---------------------------------------------
# Not built from vendor/qcom/opensource/vibrator on purpose. That module is
# vendor: true and ships its own init .rc declaring the *same* service name
# (vendor.qti.vibrator), so building it next to the overlay below yields two
# definitions with different uids and an order-dependent winner.
#
# The binary is shipped as a ramdisk overlay instead:
# recovery/root/vendor/bin/hw/vendor.qti.hardware.vibrator.service, with the
# service defined in init.recovery.qcom.rc so the startup uid is explicit.

# ---------------------------------------------
# Virtual A/B property tweaks
# ---------------------------------------------
# No snapshot creation inside recovery, and tolerate a source hash mismatch
# when the ROM was signed with a different chain than the installed one.
PRODUCT_PROPERTY_OVERRIDES += \
    ro.virtual_ab.skip_snapshot_creation=true
PRODUCT_PROPERTY_OVERRIDES += \
    ro.virtual_ab.skip_verify_source_hash=true
