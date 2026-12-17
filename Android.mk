#
# Copyright (C) 2019 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Alioth (Redmi K40 / POCO F3 / Mi 11X) — sub-makefile dispatcher
# Copyright (C) 2026 VastCoreOS3
#

LOCAL_PATH := $(call my-dir)

ifneq ($(filter alioth,$(TARGET_DEVICE)),)
include $(call all-makefiles-under,$(LOCAL_PATH))
endif
