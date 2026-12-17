# Alioth Device Tree (TWRP / Android 12.1)

Redmi K40 / POCO F3 / Mi 11X（`alioth` / `aliothin`，SM8250）的 TWRP 设备树，放在 `device/xiaomi/alioth`。

## 关键配置

| 项 | 值 |
|---|---|
| 平台 | `kona` / `xiaomi_sm8250`，arm64-a / arm-a v8-2a，kryo385 |
| 启动方式 | `BOARD_USES_RECOVERY_AS_BOOT := true`，header v3，无独立 recovery 分区 |
| 内核 | 预编译 `prebuilt/Image.gz-dtb`（4.19）+ `prebuilt/dtbo.img` |
| 分区 | boot 201326592（192MiB）、vendor_boot 100663296、super 9126805504（qti_dynamic_partitions） |
| 加密 | `TW_INCLUDE_CRYPTO` + FBE metadata decrypt，`BOARD_USES_QCOM_FBE_DECRYPTION` |
| 主题/语言 | `portrait_hdpi`，默认 `zh_CN`，支持多语言 |
| 其他 | repacktools（magiskboot）、resetprop、ntfs-3g、python、logcat、fastbootd、虚拟 A/B |

## 目录

- `recovery/root/`：`fstab.qcom`、`init.recovery.qcom.rc`、`ueventd.rc` 等 recovery ramdisk 内容
- `prebuilt/`：内核与 dtbo
- `security/miui_releasekey.x509.pem`：MIUI OTA 验签证书（`PRODUCT_EXTRA_RECOVERY_KEYS`）
- `bootctrl/`、`gpt-utils/`：bootctrl HAL 与分区工具

## 注意

- 设备树从 OrangeFox 移植而来（文件头保留了 OFox 版权注释），当前 `TW_*` 标志已逐项对照 `bootable/recovery/Android.mk` 校验，均被支持。
- 修改 `BOARD_BOOTIMAGE_PARTITION_SIZE` 前先核对真机 GPT（alioth 的 boot 为 0xC000000）。
- 编译入口在 `Alioth_Builder_Twrp`，产物为 `boot.img`。
