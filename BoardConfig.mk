#
# Alioth (Redmi K40 / POCO F3 / Mi 11X) — TWRP board configuration
# Copyright (C) 2026 VastCoreOS3
#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Scope: recovery-only build of an sm8250 (kona) device that ships Virtual A/B.
# Every value below is taken from the device's own partition layout and the
# prebuilt kernel that is checked in under prebuilt/.
#

DEVICE_PATH := device/xiaomi/alioth

# ---------------------------------------------
# SoC and ABIs
# ---------------------------------------------
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a76
TARGET_CPU_VARIANT_RUNTIME := kryo385

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a55
TARGET_2ND_CPU_VARIANT_RUNTIME := kryo385

TARGET_IS_64_BIT := true
TARGET_SUPPORTS_64_BIT_APPS := true
ENABLE_CPUSETS := true
ENABLE_SCHEDBOOST := true

# ---------------------------------------------
# Platform identity
# ---------------------------------------------
BOARD_VENDOR := xiaomi
TARGET_OTA_ASSERT_DEVICE := alioth,aliothin

PRODUCT_PLATFORM := kona
TARGET_BOOTLOADER_BOARD_NAME := $(PRODUCT_PLATFORM)
QCOM_BOARD_PLATFORMS += xiaomi_sm8250
TARGET_BOARD_PLATFORM := $(QCOM_BOARD_PLATFORMS)
TARGET_BOARD_PLATFORM_GPU := qcom-adreno650

BOARD_USES_QCOM_HARDWARE := true
TARGET_USES_UEFI := true
TARGET_NO_BOOTLOADER := true

# Lets `fastboot update <zip>` know what it is talking to
TARGET_BOARD_INFO_FILE := $(DEVICE_PATH)/board-info.txt

# ---------------------------------------------
# Kernel and boot image
# ---------------------------------------------
# alioth uses a non-GKI 4.19 kernel, so kernel + dtb are shipped prebuilt
# together with the matching dtbo image.
KERNEL_PATH := $(DEVICE_PATH)/prebuilt
TARGET_PREBUILT_KERNEL := $(KERNEL_PATH)/Image.gz-dtb
BOARD_PREBUILT_DTBOIMAGE := $(KERNEL_PATH)/dtbo.img

TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_KERNEL_PAGESIZE := 4096

BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_KERNEL_SECOND_OFFSET := 0x00f00000
BOARD_KERNEL_TAGS_OFFSET := 0x00000100
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_DTB_OFFSET := 0x01f00000

BOARD_BOOT_HEADER_VERSION := 3

# Command line for the boot image. androidboot.hardware=qcom lets init pick
# the right recovery rc file, the rest is the stock boot chain setup.
BOARD_KERNEL_CMDLINE := console=ttyMSM0,115200n8 \
    androidboot.hardware=qcom \
    androidboot.console=ttyMSM0 \
    androidboot.memcg=1 \
    lpm_levels.sleep_disabled=1 \
    video=vfb:640x400,bpp=32,memsize=3072000 \
    msm_rtb.filter=0x237 \
    service_locator.enable=1 \
    androidboot.usbcontroller=a600000.dwc3 \
    swiotlb=2048 \
    loop.max_part=7 \
    cgroup.memory=nokmem,nosocket \
    reboot=panic_warm \
    androidboot.init_fatal_reboot_target=recovery

BOARD_MKBOOTIMG_ARGS := --base $(BOARD_KERNEL_BASE)
BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --second_offset $(BOARD_KERNEL_SECOND_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --dtb_offset $(BOARD_DTB_OFFSET)
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_MKBOOTIMG_ARGS += --board ""

# ---------------------------------------------
# Recovery image command line (pinned)
# ---------------------------------------------
# vendor/twrp/config/BoardConfigTWRP.mk appends `twrpfastboot=1` to
# INTERNAL_KERNEL_CMDLINE, but in CI run 50193894632 the value that actually
# reached mkbootimg was *only* that marker: parsing the published boot.img shows
# the header cmdline field (offset 44) holding "twrpfastboot=1" and nothing else,
# with no bootconfig section, so all 13 parameters above were dropped.
# That is not cosmetic: without androidboot.hardware=qcom, init.rc's
# `import /init.recovery.${ro.hardware}.rc` resolves to nothing, so
# /init.recovery.qcom.rc is never parsed and the /dev/block/bootdevice symlink it
# creates never exists -> every twrp.flags entry (/dev/block/bootdevice/by-name/*)
# fails to resolve and no partition can be mounted.
# Pin the string into BOARD_MKBOOTIMG_ARGS, not BOARD_RECOVERY_MKBOOTIMG_ARGS:
# build/make/core/Makefile does `ifndef BOARD_RECOVERY_MKBOOTIMG_ARGS /
# BOARD_RECOVERY_MKBOOTIMG_ARGS := $(BOARD_MKBOOTIMG_ARGS)`, so pre-setting
# BOARD_RECOVERY_MKBOOTIMG_ARGS here flips that ifndef false and silently drops
# every base/offset/--header_version/--pagesize argument (run 50215928747 shipped
# a header v0 image with 2 KiB pages for exactly that reason).
# Listing the recovery args after INTERNAL_RECOVERYIMAGE_ARGS still means this
# --cmdline wins over the one derived from INTERNAL_KERNEL_CMDLINE.
BOARD_MKBOOTIMG_ARGS += --cmdline "$(strip $(BOARD_KERNEL_CMDLINE)) twrpfastboot=1"

# ---------------------------------------------
# Recovery placement / OTA mode
# ---------------------------------------------
# alioth has no dedicated recovery partition: the recovery ramdisk is packed
# into boot. `mka bootimage` is therefore the flashable artifact, while a
# standalone recoveryimage would have no partition to land on.
BOARD_USES_RECOVERY_AS_BOOT := true
BOARD_BUILD_SYSTEM_ROOT_IMAGE := false

AB_OTA_UPDATER := true

# ---------------------------------------------
# Partitions and file systems
# ---------------------------------------------
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 201326592
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296

TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_SYSTEMIMAGE_PARTITION_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
TARGET_COPY_OUT_VENDOR := vendor

# Dynamic partitions live in super
BOARD_SUPER_PARTITION_SIZE := 9126805504
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 9122611200
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := system product odm system_ext vendor

# ---------------------------------------------
# AVB
# ---------------------------------------------
# Images are signed with the AOSP test key, which is fine for an unofficial
# recovery but does not satisfy a locked bootloader.
BOARD_AVB_ENABLE := true
BOARD_AVB_VBMETA_SYSTEM := system
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 1

# ---------------------------------------------
# Injected properties
# ---------------------------------------------
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# ---------------------------------------------
# TWRP UI
# ---------------------------------------------
TW_THEME := portrait_hdpi
TW_DEFAULT_LANGUAGE := zh_CN
TW_EXTRA_LANGUAGES := true
TW_DEFAULT_BRIGHTNESS := 750
TW_MAX_BRIGHTNESS := 2047
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"

# Rate the GUI event loop runs at. Kept at board stage on purpose:
# vendor/twrp/config/BoardConfigSoong.mk turns it into a soong global variable
# that becomes -DTW_FRAMERATE=..., and it lazily defaults to 30. Setting it here
# makes the value independent of product/board file load order.
TW_FRAMERATE := 120

# TW_NO_SCREEN_BLANK is intentionally not set. alioth drives an AMOLED panel,
# so the only usable blanking path is writing brightness=000 through
# TW_BRIGHTNESS_PATH / TW_MAX_BRIGHTNESS (minuitwrp/graphics_fbdev.cpp). With
# blanking compiled out, a long backup would hold a static screen at full lit
# state: burn-in risk, battery drain, and a possibly truncated backup when the
# battery runs out mid-way.

TW_SUPPORT_INPUT_AIDL_HAPTICS := true
TARGET_RECOVERY_PIXEL_FORMAT := "RGBX_8888"
TARGET_RECOVERY_QCOM_RTC_FIX := true
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_USE_TOOLBOX := true
LC_ALL := C

# ---------------------------------------------
# TWRP capabilities
# ---------------------------------------------
RECOVERY_SDCARD_ON_DATA := true
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_ROOT_EXTRA_FOLDERS := bluetooth dsp firmware persist
BOARD_SUPPRESS_SECURE_ERASE := true
TARGET_USES_MKE2FS := true

TW_INCLUDE_NTFS_3G := true
TW_INCLUDE_REPACKTOOLS := true
TW_INCLUDE_RESETPROP := true
TW_INCLUDE_PYTHON := true
TW_EXCLUDE_APEX := true
TWRP_INCLUDE_LOGCAT := true
TARGET_USES_LOGD := true

# Declared explicitly instead of relying on the PRODUCT_USE_DYNAMIC_PARTITIONS
# side effect in twrp's data.cpp that also unlocks the fastbootd menu entry.
TW_INCLUDE_FASTBOOTD := true

# Adds a "Reboot to EDL" entry (twrp data.cpp sets TW_EDL_MODE). The actual
# reboot still depends on the bootloader honouring the edl reboot reason, so on
# some bootloader/ROM pairs the entry does nothing useful - harmless if so.
TW_HAS_EDL_MODE := true

# ---------------------------------------------
# Build tolerances for a recovery-only tree
# ---------------------------------------------
# These keep the tree building without the full framework, but they also hide
# genuinely missing modules. Flip BUILD_BROKEN_MISSING_REQUIRED_MODULES to
# false once before a release to verify nothing has silently disappeared from
# the recovery ramdisk (HALs, libs, scripts).
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_USES_NETWORK := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true

# CI: touch to validate the push trigger
