# Alioth Device Tree (TWRP / Android 12.1)

Redmi K40 / POCO F3 / Mi 11X（`alioth` / `aliothin`，SM8250）的 TWRP 设备树，放在 `device/xiaomi/alioth`。

本仓库同时是 TWRP 的云端编译入口：设备树（仓库根）与 GitHub Actions 流水线、辅助脚本合并在同一个仓库里，编译细节见 [`BUILD.md`](BUILD.md)。

## 关键配置

| 项 | 值 |
|---|---|
| 平台 | `kona` / `xiaomi_sm8250`，arm64-a / arm-a v8-2a，kryo385 |
| 启动方式 | `BOARD_USES_RECOVERY_AS_BOOT := true`，header v3，无独立 recovery 分区 |
| 内核 | 预编译 `prebuilt/Image.gz-dtb`（4.19）+ `prebuilt/dtbo.img` |
| 分区 | boot 201326592（192MiB = 0xC000000）、vendor_boot 100663296、super 9126805504（qti_dynamic_partitions） |
| 加密 | `TW_INCLUDE_CRYPTO` + FBE metadata decrypt，`BOARD_USES_QCOM_FBE_DECRYPTION` |
| 主题/语言 | `portrait_hdpi`，默认 `zh_CN`，支持多语言 |
| 其他 | repacktools（magiskboot）、resetprop、ntfs-3g、python、logcat、fastbootd、虚拟 A/B |

## 启动方式：为什么是 recovery-as-boot

alioth 是 Virtual A/B 机型、出厂 Android 11，分区表里只有 `boot` / `vendor_boot`，**没有独立 `recovery` 分区**。所以：

- 本树只定义 `BOARD_BOOTIMAGE_PARTITION_SIZE`，不定义 `BOARD_RECOVERYIMAGE_PARTITION_SIZE`；
- recovery 的 ramdisk 打进 boot 镜像，`lunch twrp_alioth-eng && mka bootimage` 的产物就是可刷的 TWRP；
- 清单/Builder 里的 `recovery` 构建目标产出的 `recovery.img` 在本机无处可刷，仅用于分析；
- `vendor_boot` 虽然存在，但本树不是 vendor_boot 型 recovery，`vendorbootimage` 产物不含 recovery ramdisk，**不要用**。

### 刷入与恢复

```
fastboot flash boot boot.img      # 永久刷入
fastboot boot boot.img            # 临时启动，不改分区
```

刷 ROM / 刷 OTA 后 boot 分区被覆盖，TWRP 会随之消失，这是 boot-as-recovery 的固有行为，不是 bug。刷机包需要在末尾重新刷回 TWRP 的 boot.img。

TWRP 内的正确回注方式是「高级 → 刷入当前 TWRP」（依赖 `TW_INCLUDE_REPACKTOOLS`，即 `magiskboot` 重打包 boot）。

> `TW_INCLUDE_INJECTTWRP` 已评估并**不能**用于本机型：本仓 `injecttwrp/injecttwrp.c` 头部写明是 “Recovery Ramdisk Injection Tool for Samsung devices”，它靠 boot 镜像里的 `recovery_len=` 偏移表定位第二段 ramdisk，alioth 的 AOSP boot v3 镜像没有这个结构。不要为此打开这个标志。

### dtbo

`fastboot flash boot` 只管内核+ramdisk；`prebuilt/dtbo.img` 必须与当前固件版本匹配，否则常见表现为开机黑屏/卡第一屏。回滚时需一并恢复原厂 dtbo。

## 目录

- `recovery/root/`：`fstab.qcom`、`init.recovery.qcom.rc`、`ueventd.rc` 等 recovery ramdisk 内容
- `prebuilt/`：内核与 dtbo
- `security/miui_releasekey.x509.pem`：MIUI OTA 验签证书（`PRODUCT_EXTRA_RECOVERY_KEYS`）
- `bootctrl/`、`gpt-utils/`：bootctrl HAL 与分区工具
- `.github/workflows/twrp-build.yml`：Actions 流水线（manifest sync → 装入本仓库 → `mka bootimage` → 发 Release）
- `tools/ldcheck`、`tools/libneeds`：排查 recovery ramdisk 里 so 依赖是否齐全的辅助脚本（不参与编译）

## 注意

- 当前 `TW_*` 标志已逐项对照 `bootable/recovery/Android.mk` 校验，均被支持。
- 修改 `BOARD_BOOTIMAGE_PARTITION_SIZE` 前先核对真机 GPT（alioth 的 boot 为 0xC000000 = 192MiB）。
- 编译入口是本仓库 Actions 里的 `TWRP - Build`（默认分支 `twrp-12.1`），产物为 `boot.img`。
