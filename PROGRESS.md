# PROGRESS — DailyHisab v5 (2026-12-02)

## 本轮修复（针对 CI 报错 + 用户反馈）

### 1. CI 构建（gen_localizations）失败 — 已修
- `pubspec.yaml` 补回 `flutter: generate: true`（CI 报错：l10n.yaml 存在但 pubspec 缺该旗标）。
- 仓库附带有效 `l10n.yaml` + `lib/l10n/app_en.arb` + `app_bn.arb`。

### 2. 两个 analyze 错误 — 已修
- `AccountsRepository.getAllIncludingArchived()`（备份/导出需要含已归档账户）。
- `archivedAccountsStreamProvider`（`lib/data/app_providers.dart`），另附 `unarchive()` / `watchArchived()` 闭环。

### 3. 点"添加"红屏 — 三个根因全部修复
- **交易面板崩溃（最关键）**：`_AddTxnSheet` 新增模式漏初始化 `late DateTime _date` → 打开即抛 `LateInitializationError`。已补 `DateTime.now()`。
- **对话框关闭崩溃**：categories/budgets/savings 页在 `showDialog` 结束后立刻 `dispose()` 控制器，退出动画仍在使用 → "used after being disposed"。已移除。
- **Hero 冲突**：5 个页面 FAB 共用默认 heroTag，弹出对话框时抛 "multiple heroes"。已全部加唯一 `heroTag`。

### 4. 归档功能补全
- 账户页新增"সংরক্ষিত অ্যাকাউন্ট"分区，可一键恢复；归档前弹确认框。

### 5. 孟加拉语 UI + 使用指南 + 品牌
- 全部页面/路由/启动器名称为孟加拉语；首次启动自动弹出"ব্যবহার গাইড"（如何记账/看分析/看总额/设预算），设置页可再次打开。
- 内置 Noto Sans Bengali 字体（部分设备系统字体缺字），主题 fallback 已配置。
- 主题种子色改为品牌蓝 #1E88E5（与蓝色启动器图标一致）。

### 6. Rust
- `errors.rs`：`CoreError` 增加 `PartialEq, Eq`。
- `calculations.rs`：去掉嵌套 `format!`（clippy format_in_format_args）。

### 7. android/gradle.properties
- `org.gradle.jvmargs` 从 `-Xmx8G` 降到 `-Xmx1536M`（小内存 CI/容器上 8G 会被 OOM 杀掉），Kotlin 改为进程内编译。

## 验证
- `flutter analyze` → **No issues found**
- `flutter test` → **17/17 通过**（含全页面+全部添加流程的 fresh-install 流程测试、归档单元测试）
- 推送后 CI 应可全绿并产出 APK（此前 CI 的两类失败根因均已消除）。

## 本地构建说明（沙箱受限，未能在本环境产出 APK）
本沙箱仅 ~2GB 可用内存 / 10GB 磁盘，Gradle 构建（sqlite3 NDK 编译 + 变换缓存）多次触发 OOM/磁盘满，APK 未能在本地完成。在正常机器上构建：
```
cd apps/mobile
flutter build apk --debug            # 全架构；或 --target-platform android-arm64 更快
```
注意（仅本地/受限环境）：
- 若用 Gradle 9.5 + 老插件报 instrumentation-hierarchy.bin 错，可在 gradle.properties 临时加 `org.gradle.internal.instrumentation.agent=none`，并把 pub-cache 中 sqlite3_flutter_libs/android/build.gradle 的 `classpath AGP 8.7.3` 升到与主工程一致（如 9.x）——本仓库 zip 未包含这两处改动。


## v6 (简化版) — 2026-12-02

### 界面简化：7 个底部标签 → 4 个
- হোম / লেনদেন / রিপোর্ট / সেটিংস。
- 账户与分类管理移入 设置页（অ্যাকাউন্ট ম্যানেজমেন্ট / খাত ম্যানেজমেন্ট 入口）。
- 预算与储蓄在 রিপোর্ট 页顶部一键直达。
- 所有路由保留，功能一个不少，只是入口更清楚。

### 图标问题（"绿色图标又回来了"）
- 本仓库内全部启动器资产逐像素验证：mipmap 5 个密度的 ic_launcher / ic_launcher_round 均为品牌蓝 #1E88E5，前景图形为白色，自适应背景色 #1E88E5 —— **没有绿色残留**。
- 你看到绿色说明手机上装的还是旧 APK（或启动器缓存了旧图标）。请安装新 APK；若已装仍显示旧图标，重启一下桌面（launcher）即可刷新缓存。

### 本地 APK 未产出（沙箱资源上限）
- 本环境 ~2GB 可用内存 / 10GB 磁盘；sdkmanager 下载 platforms;android-35 反复被截断（android.jar 缺失）导致 Gradle 依赖解析失败。CI（硬件正常）不受影响。
- 正常机器构建：`cd apps/mobile && flutter build apk --debug`
