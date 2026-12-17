# Alioth (Redmi K40 / POCO F3 / Mi 11X) TWRP 编译说明

本仓库是合仓后的单仓库方案：**仓库根就是设备树 `device/xiaomi/alioth`**，`.github/workflows/` 是编译流水线，`tools/` 是两个本地排查用的小脚本。原来独立的 `Alioth_Builder_Twrp` 仓库已并入此处，不再需要单独 clone 设备树。

| 仓库 | 作用 |
|---|---|
| `Alioth_Device_Tree_Twrp`（本仓库） | 设备树 + Actions 流水线 + 辅助脚本 |
| `Alioth_Manifest_Twrp` | repo 清单（`default.xml` → `twrp-default.xml` → `remove-minimal.xml`） |
| `Alioth_Recovery_Twrp` | TWRP 源码树（`android-12.1` 分支） |

## 如何编译

Actions → `TWRP - Build` → Run workflow，默认值已对准本设备，直接运行即可。流水线始终使用**触发这次运行的那个 commit** 作为设备树，所以推完改动物件后重跑即可。

输入参数：

| 参数 | 默认值 | 说明 |
|---|---|---|
| `MANIFEST_URL` | `https://github.com/VastCoreOS3/Alioth_Manifest_Twrp` | 清单仓库 |
| `MANIFEST_BRANCH` | `twrp-12.1` | 清单分支 |
| `DEVICE_PATH` | `device/xiaomi/alioth` | 本仓库在源码树中的落点 |
| `DEVICE_NAME` | `alioth` | 设备代号（决定 out 目录） |
| `MAKEFILE_NAME` | `twrp_alioth` | lunch 目标，本设备树只此一个 |
| `BUILD_TARGET` | `boot` | 唯一可用值（recovery-as-boot） |
| `USE_CCACHE` | `true` | 启用 10G ccache 缓存 |

执行流程：`checkout` 本仓库到 `dt/` → repo init/sync（`--depth=1`）→ 把 `dt/` 复制到 `twrp/device/xiaomi/alioth` 并清掉 `.git`/`.github`/`tools`（CI 专用内容不进源码树）→ `lunch twrp_alioth-eng` → `make clean && mka adbd bootimage` → 以 `run_id` 为 tag 发 Release，上传 `out/target/product/alioth/*.img` 和 `*.zip`。

首次全量编译（repo sync + 编译）在 ubuntu-22.04 + 12G swap 上约 1.5–2.5 小时，命中 ccache 后明显变快。

## 产物与刷入

alioth 是 Virtual A/B 机型，**没有独立 recovery 分区**，recovery ramdisk 只能放进 boot（`BOARD_USES_RECOVERY_AS_BOOT := true`）。因此：

```
fastboot flash boot boot.img    # 永久刷入
fastboot boot boot.img          # 临时启动验证，不写分区
```

- `BUILD_TARGET` 只保留 `boot`：`recovery` 目标产出的 `recovery.img` 在本机无处可刷，`vendor_boot` 型产物不含 recovery ramdisk，两者均不提供。
- 刷 ROM / OTA 会覆盖 boot，TWRP 随之消失，刷机后需补刷 TWRP 的 `boot.img`；TWRP 内的对应功能是「高级 → 刷入当前 TWRP」（依赖 `TW_INCLUDE_REPACKTOOLS`）。
- `prebuilt/dtbo.img` 必须与当前固件匹配，不匹配的典型表现是黑屏/卡第一屏。
- 更多机型侧细节见 [`README.md`](README.md)。

## 本地排查脚本

- `tools/libneeds <elf>`：列出某个 so/bin 的 `NEEDED` 依赖。
- `tools/ldcheck -p <libdir> <elf...>`：对比已定义与未解析符号，检查 recovery ramdisk 里缺了哪个库（来自 `_that@xda`）。

## 已知约束

- 产物用 AVB testkey 签名（`BOARD_AVB_ENABLE := true`，testkey_rsa2048），不适用于锁 bootloader 的 OTA 校验场景。
- 清单中 qcom 相关仓库当前统一对齐到 `lineage-19.1` / `lineage-19.1-caf`（与 `android-12.1` 对应），如果哪天需要改成其他 qcom 分支，记得同时改 `hardware/qcom-caf/bootctrl`。
- 本仓库默认分支是 `twrp-12.1`（不是 `main`），Actions 只从默认分支读取 workflow，命令行推送时注意指定分支。
- 无签名密钥、无 release 审批流程，所有产出均为 Unofficial。
