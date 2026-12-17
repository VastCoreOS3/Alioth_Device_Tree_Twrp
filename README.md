# Alioth TWRP 设备树（TWRP 12.1 · SM8250）

![TWRP - Build](https://github.com/VastCoreOS3/Alioth_Device_Tree_Twrp/actions/workflows/twrp-build.yml/badge.svg?branch=twrp-12.1)

Redmi K40 / POCO F3 / Mi 11X 的 TWRP 设备树，源码位置 `device/xiaomi/alioth`，分支 `twrp-12.1`（AOSP 12.1 + TWRP 12.1）。

本仓库是**单仓结构**：设备树本体、recovery ramdisk 覆盖层、预编译内核、GitHub Actions 流水线、排查脚本全部在同一个仓库里。Actions 直接 checkout 本仓库当作设备树使用，不再依赖外部 Builder 仓库。

| 机型 | 代号 | 识别方式 |
|---|---|---|
| Redmi K40（国行） | `alioth` | `ro.boot.hwc=CN` |
| POCO F3（国际） | `alioth` | `ro.boot.hwc` 为其他值 |
| Mi 11X（印度） | `aliothin` | `ro.boot.hwc=INDIA` |

三个变体共用**一份镜像**，开机时由 `unified-script.sh` 按 `ro.boot.hwc` 修正 `ro.product.*`（详见[运行时行为](#运行时行为)）。

---

## 一、刷入与恢复

alioth 没有独立 `recovery` 分区，TWRP 的 ramdisk 是打进 **boot** 镜像的，所以产物是 `boot.img`：

```bash
fastboot flash boot boot.img    # 永久刷入
fastboot boot boot.img          # 临时启动，不写入分区（用于验证）
```

需要注意的几件事：

1. **刷 ROM / 刷 OTA 会覆盖 boot 分区，TWRP 随之消失**。这是 boot-as-recovery 的固有行为，不是 bug；刷机包需要在末尾重新刷回 TWRP 的 `boot.img`。
2. 已在 TWRP 内时，正确的回注方式是「高级 → 刷入当前 TWRP」（依赖 `TW_INCLUDE_REPACKTOOLS`，即用 `magiskboot` 重打包 boot）。前提是当前 boot 分区里跑的就是这份 recovery。
3. **`dtbo.img` 必须与当前固件版本匹配**。`fastboot flash boot` 只写内核 + ramdisk，不碰 dtbo；dtbo 与固件不一致的典型表现是开机黑屏、卡第一屏。回滚时需一并恢复原厂 dtbo。
4. 不要用 `vendor_boot` 产物。本树不是 vendor_boot 型 recovery，`vendorbootimage` 里的 ramdisk 不含 TWRP。
5. `recoveryimage` 目标能编出 `recovery.img`，但本机没有分区可刷，只用于分析。

---

## 二、为什么是 recovery-as-boot

alioth 出厂 Android 11、Virtual A/B，分区表里只有 `boot` / `vendor_boot`，**没有 `recovery` 分区**。因此：

- 只定义 `BOARD_BOOTIMAGE_PARTITION_SIZE`（201326592 = 192 MiB），不定义 `BOARD_RECOVERYIMAGE_PARTITION_SIZE`；
- `BOARD_USES_RECOVERY_AS_BOOT := true`，boot header v3，recovery ramdisk 与内核一起进 boot；
- `BOARD_BUILD_SYSTEM_ROOT_IMAGE := false`：system 走动态分区 + `first_stage_mount`，不再塞进 ramdisk。

### 为什么不用 `TW_INCLUDE_INJECTTWRP`

已评估并**排除**。本仓 `injecttwrp/injecttwrp.c` 头部明确写着 “Recovery Ramdisk Injection Tool for Samsung devices”，它依赖 boot 镜像里 `recovery_len=` 这类三星专用偏移表来定位第二段 ramdisk，alioth 的 AOSP boot v3 镜像没有这个结构。为此打开该标志没有意义。

---

## 三、云端编译（GitHub Actions）

流水线：`.github/workflows/twrp-build.yml`（`workflow_dispatch`，仅手动触发），运行在 `ubuntu-22.04`。

| 输入项 | 默认值 | 说明 |
|---|---|---|
| `MANIFEST_URL` | `https://github.com/VastCoreOS3/Alioth_Manifest_Twrp` | repo 清单仓库 |
| `MANIFEST_BRANCH` | `twrp-12.1` | 清单分支 |
| `DEVICE_PATH` | `device/xiaomi/alioth` | 本仓库被复制到的位置 |
| `DEVICE_NAME` | `alioth` | 产物目录名 |
| `MAKEFILE_NAME` | `twrp_alioth`（唯一选项） | lunch 目标前缀 |
| `BUILD_TARGET` | `boot`（唯一选项） | 产物类型，本机型只有 boot 可刷 |
| `USE_CCACHE` | `true` | 10 GB ccache，key 按分支区分 |

执行流程：

1. `actions/checkout` 把本仓库拉到 `dt/`；
2. `slimhub_actions` 清理预装工具链，`set-swap-space` 加 12 GB swap（AOSP 编译内存不够时的保命措施）；
3. 装编译依赖（`akhilnarang/scripts` 的 `android_build_env.sh`）；
4. `repo init --depth=1` + `repo sync --force-sync` 同步清单；
5. 把 `dt/` 内容复制到 `device/xiaomi/alioth`，并删除 `.git`、`.github`、`tools`（CI 专用物不得进入源码树）；
6. 编译：`lunch twrp_alioth-eng && make clean && mka adbd bootimage -j$(nproc)`。启用 ccache 时会顺手打一个 `build/soong/ui/build/sandbox_linux.go` 的补丁（`return sandboxConfig.working` → `return false`），绕过沙箱导致的 ccache 失效；
7. `softprops/action-gh-release` 把 `out/target/product/alioth/*.img` 与 `*.zip` 发到 Release，`tag_name` 用 `${{ github.run_id }}`，标题带日期（`Asia/Shanghai`）。

> 当前仓库**尚无任何 Release**，即流水线还没有成功产出过镜像。想要拿到可刷文件，先手动跑一次 `TWRP - Build`。

---

## 四、本地编译

```bash
mkdir twrp && cd twrp
repo init --depth=1 -u https://github.com/VastCoreOS3/Alioth_Manifest_Twrp -b twrp-12.1
repo sync -j$(nproc --all) --force-sync

# 把本仓库放进源码树的设备位置
git clone -b twrp-12.1 https://github.com/VastCoreOS3/Alioth_Device_Tree_Twrp device/xiaomi/alioth

source build/envsetup.sh
export ALLOW_MISSING_DEPENDENCIES=true
lunch twrp_alioth-eng
mka adbd bootimage -j$(nproc --all)
```

产物：`out/target/product/alioth/boot.img`。

lunch 可选目标：`twrp_alioth-user` / `twrp_alioth-userdebug` / `twrp_alioth-eng`（CI 固定用 `eng`）。

清单仓库的分支对应关系是硬约束：`bootable/recovery` 走 `VastCoreOS3/Alioth_Recovery_Twrp@android-12.1`，构建系统与 AOSP 核心仓走 `TeamWin/*@android-12.1`，外部库与 qcom caf 仓（含 `hardware/qcom-caf/bootctrl`）走 `LineageOS/*@lineage-19.1` / `lineage-19.1-caf`。bootctrl 的分支错配往往在编译后期才炸，改动前先确认。

---

## 五、关键配置

| 项 | 值 |
|---|---|
| 平台 | `PRODUCT_PLATFORM := kona`，`TARGET_BOARD_PLATFORM := xiaomi_sm8250`，GPU `qcom-adreno650` |
| ABI | arm64 `armv8-2a` / `arm64-v8a`，副架构 arm `armeabi-v7a`；`TARGET_CPU_VARIANT_RUNTIME := kryo385` |
| 内核 | 预编译 `prebuilt/Image.gz-dtb`（非 GKI 4.19，约 21 MiB） + `prebuilt/dtbo.img` |
| boot 头 | `BOARD_BOOT_HEADER_VERSION := 3`，pagesize 4096 |
| 加载地址 | base `0x00000000`、kernel `0x00008000`、second `0x00f00000`、tags `0x00000100`、ramdisk `0x01000000`、dtb `0x01f00000` |
| 分区尺寸 | boot 192 MiB（0xC000000）、vendor_boot 96 MiB、super 8.5 GiB（9126805504） |
| 动态分区 | `qti_dynamic_partitions`：system / product / odm / system_ext / vendor，可用空间 9122611200 |
| A/B | `AB_OTA_UPDATER := true`，`ENABLE_VIRTUAL_AB := true` |
| AVB | 启用，`vbmeta_system` 用 AOSP testkey（`testkey_rsa2048.pem`，SHA256_RSA2048） |
| 加密 | `TW_INCLUDE_CRYPTO` + `TW_INCLUDE_CRYPTO_FBE` + `TW_INCLUDE_FBE_METADATA_DECRYPT`，`BOARD_USES_QCOM_FBE_DECRYPTION` |
| API 级别 | `PRODUCT_SHIPPING_API_LEVEL := 30`，`PRODUCT_TARGET_VNDK_VERSION := 31`；`PLATFORM_VERSION := 99.87.36`，SPL `2127-12-31`（仅为“比任何 ROM 新”） |
| UI | `TW_THEME := portrait_hdpi`，默认 `zh_CN`，`TW_EXTRA_LANGUAGES`，locale `en_US / zh_CN / zh_TW` |
| 亮度 | `TW_DEFAULT_BRIGHTNESS := 750`，`TW_MAX_BRIGHTNESS := 2047`，节点 `/sys/class/backlight/panel0-backlight/brightness` |
| 帧率 | `TW_FRAMERATE := 120`（放在 BoardConfig 的 board 阶段，避免依赖 product/board 加载顺序） |
| 功能开关 | repacktools、resetprop、python、ntfs-3g、logcat/`TARGET_USES_LOGD`、fastbootd、EDL 菜单、`TW_SUPPORT_INPUT_AIDL_HAPTICS`、`TARGET_RECOVERY_QCOM_RTC_FIX` |

### 两个刻意不设的开关

- **`TW_NO_SCREEN_BLANK` 不设**。alioth 是 AMOLED 屏，唯一的息屏路径是往背光节点写 0（`minuitwrp/graphics_fbdev.cpp` 配合 `TW_BRIGHTNESS_PATH` / `TW_MAX_BRIGHTNESS`）。把息屏编掉后，长时间备份会让屏幕常亮：烧屏风险、耗电，以及电量耗尽导致的备份截断。
- **`TW_INCLUDE_INJECTTWRP` 不设**，原因见前文。

---

## 六、运行时行为

recovery ramdisk 的覆盖层在 `recovery/root/`，对应镜像里的 `/`。

### 1. 三机型身份修正 —— `system/bin/unified-script.sh`

一份镜像服务三个零售变体：镜像是按 K40 编的，开机后按 `ro.boot.hwc` 重写 `ro.product.model / brand / device` 及其 odm / system / system_ext / product / vendor 派生属性。有 `resetprop`（`TW_INCLUDE_RESETPROP`）时用 `resetprop -n` 覆盖，否则回退 `setprop`。

### 2. VINTF 解析失败的急救 —— `system/bin/healthy-boot.sh`

部分 HyperOS 运行时会动态生成 `/system/etc/vintf/manifest/boot-service.qti.xml`，声明 `<manifest version="9.0">`；而 Android 12.1 的 `libvintf 4.0` 不认这个版本，`hwservicemanager` 解析报错 `Unrecognized manifest.version 9.0`，recovery 直接 bootloop。

预先放一个降版本到 4.0 的同名文件**不管用**——该路径属于 framework manifest，塞 device manifest 进去会报 `Cannot add a device manifest to a framework manifest`。脚本的做法最干脆：文件在就删掉。

### 3. `init.recovery.qcom.rc` 要点

| 动作 | 原因 |
|---|---|
| `LD_LIBRARY_PATH` 加 `/vendor/lib64[/hw]` | FBE / decrypt 相关库在 vendor 侧 |
| `chown/chmod` `aw8697_haptic` 的 `f0_save`、`osc_save`、`custom_wave` 及 `qcom-haptics` 的校准节点 | 否则振动设置页与触感反馈 EACCES |
| `symlink /dev/block/bootdevice` → `platform/soc/${ro.boot.bootdevice}` | fstab 与 zip 安装脚本都按这个名字找设备 |
| `sched_lib_name := recovery,Updater,updater,update_engine_sideload`，`sched_lib_mask_force := 255` | 把 UI 与刷机线程从能效核上摘出来，避免刷机时掉帧/卡死 |
| `on property:prepdecrypt.vendor_mounted=1 → setprop crypto.ready 1` | HyperOS 在已刷入的 recovery 上设 `crypto.ready` 太晚，导致解密失败（热启动却正常）；挂到 qcom decrypt 真正 mount 完 vendor 的时刻，其他 ROM 上这个属性不出现，不受影响 |
| `vendor.qti.vibrator` 服务 | AIDL/HIDL 振动 HAL，`seclabel u:r:recovery:s0` |
| `sys.usb.config adb` | 开机默认 ADB 在线 |

### 4. 分区映射（`system/etc/twrp.flags` + `system/etc/recovery.fstab`）

- `/data`：f2fs，FBE `aes-256-xts:aes-256-cts:v2` + `inlinecrypt_optimized` + `wrappedkey_v0`，metadata 加密目录 `/metadata/vold/metadata_encryption`；
- `/metadata`：ext4，`wrappedkey`，参与 FBE 解密；
- `/cache`：实际映射 `rescue` 分区（MIUI 没有独立 cache）；
- `/cust`、`/exaid`、`/mi_ext`：miui/HyperOS 额外分区，可备份；
- 固件类：`bluetooth` / `dsp` / `modem` 只读挂载，另有 `*_image` 条目支持整块备份与 `flashimg`；
- `efs1/efs2/efsc/efsg`：`modemst1/modemst2/fsc/fsg`，`efs1` 为主、其余 `subpartitionof`；
- `/storage` → `/data/media/0`（`RECOVERY_SDCARD_ON_DATA`），`/usb_otg` 与 `sdcard1` 可移动存储。

### 5. USB gadget（`init.recovery.usb.rc`）

configfs 手动构建设备：`adb` = `18D1:4EE7`，`mtp` = `2717:FF40`，`mtp,adb` = `2717:FF48`，`fastboot`（fastbootd）= `18D1:D00D`。`vendor.prop` 打开 `vendor.usb.use_ffs_mtp=1`。

### 6. 属性注入

`system.prop`：`ro.adb.secure=0`、`ro.boot.dynamic_partitions=true`、`vendor.gatekeeper.disable_spu=true`、`ro.charger.enable_suspend=1`、`persist.sys.isUsbOtgEnabled=true`、`ro.crypto.allow_encrypt_override=true`。
`device.mk` 另加 Virtual A/B 容错：`ro.virtual_ab.skip_snapshot_creation=true`、`ro.virtual_ab.skip_verify_source_hash=true`。

---

## 七、目录结构

```
.
├── BoardConfig.mk              # 板级配置：内核、分区、AVB、TWRP 开关
├── device.mk                   # 产品配置：包、FBE、OTA/fastbootd 栈、属性
├── twrp_alioth.mk              # lunch 目标（twrp_alioth-{user,userdebug,eng}）
├── AndroidProducts.mk / Android.mk / Android.bp
├── board-info.txt              # fastboot update 的 board 校验：alioth|aliothin
├── system.prop / vendor.prop
├── bootctrl/Android.bp         # bootctrl.xiaomi_sm8250 + android.hardware.boot@1.1-impl-qti
├── gpt-utils/                  # libgptutils（GPT 解析 + recovery UFS BSG），bootctrl HAL 依赖
├── security/                   # miui_releasekey.x509.pem（MIUI OTA 验签）
├── prebuilt/
│   ├── Image.gz-dtb            # 4.19 内核 + dtb
│   ├── dtbo.img                # 需与固件版本匹配
│   └── dtbs/                   # kona / kona-v2 / kona-v2.1 单文件 dtb（当前未被 mk 引用）
├── recovery/root/              # recovery ramdisk 覆盖层
│   ├── fstab.qcom              # 挂载表（含 erofs 回退项）
│   ├── init.recovery.qcom.rc   # 见上
│   ├── init.recovery.usb.rc
│   ├── ueventd.rc
│   ├── system/bin/             # gatekeeper / keymaster 4.0+4.1 / qseecomd / 振动 HAL / 两个脚本
│   ├── system/etc/             # recovery.fstab、twrp.flags、vintf、task_profiles、event-log-tags
│   └── vendor/                 # lib64（QSEECom、keymaster、drm、spcom、secureui…）、bin/hw、etc/vintf
├── tools/                      # ldcheck / libneeds：排查 ramdisk 里 so 依赖（不参与编译）
└── .github/workflows/twrp-build.yml
```

`recovery/root/vendor/lib64` 里的 `libQSEEComAPI`、`libkeymaster*`、`libdrm*`、`libspcom`、`libsecureui` 等是 FBE 解密链的实际依赖，`recovery/root/system/bin` 里的 `gatekeeper@1.0` / `keymaster@4.0` / `keymaster@4.1` / `qseecomd` 是预编译二进制，不动它们就不用管。

---

## 八、已知限制与待办

| 项 | 说明 |
|---|---|
| 无 `LICENSE` | 各文件头混用 GPL-3.0-or-later（本仓自有文件）与 Apache-2.0（LineageOS/AOSP 派生），建议补一个根级 `LICENSE` 说明 |
| AVB 用 AOSP testkey | 未解锁的 bootloader 不会接受这个签名，镜像只适用于已解锁设备 |
| 编译容忍项 | `ALLOW_MISSING_DEPENDENCIES`、`BUILD_BROKEN_*` 全开，会掩盖真正缺失的模块（HAL、so、脚本）。发版前建议临时把 `BUILD_BROKEN_MISSING_REQUIRED_MODULES` 置 false 跑一遍 |
| `prebuilt/dtbs/*.dtb` | 未被任何 mk 引用（只用 `dtbo.img`），属于可选素材，勿误以为参与打包 |
| boot 分区尺寸 | 192 MiB 来自真机 GPT（`0xC000000`），改之前先核对 |
| 无 push 触发 | 流水线仅 `workflow_dispatch`，改代码不会自动出包 |
| `ro.adb.secure=0` | recovery 内 ADB 免授权，调试方便但**非安全默认**，正式分发版本需自行评估 |
| `TW_HAS_EDL_MODE` | 只加菜单项，能否真正进 EDL 取决于 bootloader 是否响应 `edl` reboot reason，部分 ROM 组合下点了没反应（无害） |
| `tools/` 不进源码树 | CI 会删掉 `.git` / `.github` / `tools`，因此这两支脚本只能本地用 |

---

## 九、致谢

- [TeamWin](https://github.com/TeamWin) —— TWRP
- [azwhikaru](https://github.com/azwhikaru)、[carlodandan](https://github.com/carlodandan) —— Recovery Builder 模板
- [LineageOS](https://github.com/LineageOS)、[AOSP](https://source.android.com) —— 平台与 qcom caf 组件
- `tools/ldcheck` 原作者 _that@xda

设备树自有部分：Copyright (C) 2026 VastCoreOS3，GPL-3.0-or-later。
