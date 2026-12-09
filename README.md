# 雾隐档案：雨夜第七人

一款运行在 HarmonyOS 上的单机校园线索推理应用。玩家在校史社成员的身份下调查二十年前的一桩失踪案，通过场景探索、线索收集、组合推理，最终作出判断并走进三个不同结局。全程离线，不依赖服务器。

> 课程：鸿蒙高级应用开发工程师认证 · 期末大作业
> 主题：主题一 迷雾档案——校园线索推理与多结局探索
> 作者：王淑培（20230313244，物联网工程 华为班，23 物联 2 班）
> 指导教师：王旗

## 功能一览

| 能力 | 实现情况 | 说明 |
| --- | --- | --- |
| 可探索场景 | 4 个 | 特藏室、校报编辑部、钟楼、澄湖码头 |
| 事件节点 | 12 个 | 每个节点都会改变状态，无纯文字跳转 |
| 可查阅线索 | 7 条 | 分场景产出，按时间、人物、物证、地点、动机打标签 |
| 推理组合 | 2 组 | K1 断电真相、K2 第七人身份 |
| 结局 | 3 个 | 回声、沉湖、封存，条件判定而非点击顺序判定 |
| 线索板 | 支持 | 分组筛选、已查阅/已钉选、发起组合验证 |
| 关键状态提示 | 支持 | 行动点、阶段进度、信任值常驻可见 |
| 存档 | 3 槽 | 保存、列表预览、载入、删除 |
| 进程恢复 | 支持 | 杀进程后重启恢复到最后一屏 |
| 重开 | 支持 | 结局页与档案库均可重开新档 |

## 开发环境

| 项目 | 版本 |
| --- | --- |
| DevEco Studio | 5.0.13.230（DevEco Studio 5.0.5 Release） |
| HarmonyOS SDK | HarmonyOS 5.0.5 Release SDK（API 17，sdk-pkg 5.0.5.165） |
| compileSdkVersion | 5.0.5(17) |
| compatibleSdkVersion | 5.0.5(17) |
| targetSdkVersion | 5.0.5(17) |
| hvigor | modelVersion 5.0.5 |
| 语言 | ArkTS（Stage 模型） |
| UI | ArkUI 声明式 |
| 测试 | @ohos/hypium 1.0.21 + @ohos/hamock 1.0.0 |
| 运行设备 | 手机模拟器 / 真机（竖屏） |

> 工程外壳取自本机 DevEco Studio 模板（`hvigor/hvigor-config.json5`、`build-profile.json5`、`oh-package.json5` 均为 IDE 生成格式），已用 `hvigorw assembleHap` 实测编译通过（BUILD SUCCESSFUL，仅缺签名）。换机器时保持 SDK 为 API 17 即可。

## 目录结构

```
AppScope/ — 应用级配置与图标
entry/src/main/ets/entryability/ — 入口 Ability，初始化内容与数据层
entry/src/main/ets/pages/ — Index / Scene / ClueBoard / Verdict / Ending / Archive / Settings
entry/src/main/ets/components/ — ClueCard、HotspotMarker、PhaseProgress
entry/src/main/ets/viewmodel/ — GameVM（全局唯一状态持有者）
entry/src/main/ets/domain/ — CaseEngine、EndingResolver、RuleChecker、ContentLoader
entry/src/main/ets/data/ — SaveRepository、SaveCodec、ClueRepository、EventLogRepo
entry/src/main/ets/common/ — Constants、Types、GameState
entry/src/main/resources/rawfile/ — case_content.json（场景/热点/线索/结局定义）
entry/src/test/ — 9 条 hypium 本地单元测试与其内容夹具
docs/ — 需求说明书、运行截图、运行录屏
README.md — 本文件
```

## 运行方法

1. 安装 DevEco Studio 5.0.5（本机为 5.0.13.230），首次启动时安装配套 HarmonyOS 5.0.5 SDK（API 17）。
2. 克隆仓库：`git clone https://github.com/wangshupei44/wsp.git`。
3. 用 DevEco Studio 打开工程根目录，等待 Sync 完成（首次会下载 ohpm 依赖）。
   > 工程所在路径必须全是英文和数字，不能带中文目录名。放在中文路径下时 hvigor 会直接报 `Invalid project path`，Sync 与编译都会失败。
4. 配置签名：File → Project Structure → Signing Configs，勾选 Automatically generate signature（需登录华为开发者账号）。
5. 选择设备：Tools → Device Manager 启动手机模拟器，或用 USB 连接真机并开启开发者模式。
6. 点击 Run ▶，选择 entry 模块运行。
7. 冷启动后首页出现“雾隐档案”标题，点“新开档”即可进入接案流程。

> 只验证能否编译、不装设备时，可在工程根目录执行：
> `hvigorw --mode module -p module=entry@default -p product=default assembleHap --no-daemon`
> 输出 `BUILD SUCCESSFUL` 即说明 ArkTS 代码与资源全部通过编译，HAP 产物在 `entry/build/default/outputs/default/`。

## 测试运行方法

方式一（IDE，推荐）：在 `entry/src/test/` 上右键，选择 Run 'LocalUnitTest'，或用测试面板选中 `CaseEngine.test.ets` 单条运行。本地单元测试不需要设备和签名。

方式二（设备/模拟器上的命令行走测试，需要先配置签名）：

```bash
hvigorw --mode module -p module=entry@ohosTest test --no-daemon
```

测试覆盖正常、边界、异常三类共 9 条：

| 编号 | 类别 | 用例 | 断言要点 |
| --- | --- | --- | --- |
| T01 | 正常 | enterScene 首次进入 | phase=Fieldwork、actionLeft=23、热点数 4 |
| T02 | 正常 | 点击借阅卡热点 | 获得 C01、日志 +1 |
| T03 | 正常 | 组合 C01+C07 | 命中 K2、identity 置位 |
| T04 | 边界 | 信任值已达上限再加分 | trust 仍为 2、返回 CLAMPED |
| T05 | 边界 | 行动点剩 1 时交互 | 交互生效、阶段进入 Ending |
| T06 | 边界 | 结局条件差一条线索 | 判入 ending_seal |
| T07 | 异常 | 未满足前置点击通风口 | 返回 LOCKED、不扣点 |
| T08 | 异常 | 读取被截断的存档 | 返回 null、抛 SaveCorruptError |
| T09 | 异常 | 走到 N09 后强杀进程重启 | 状态完整恢复 |

## 截图

请把实际运行截图按下表命名放入 `docs/screenshots/`，README 中的图片引用保持与文件名一致。

| 文件名 | 建议拍摄内容 |
| --- | --- |
| 01-home.png | 首页，显示“继续调查 / 新开档 / 档案库” |
| 02-brief.png | 匿名信逐字显示中 |
| 03-scene-archive.png | 特藏室场景，热点标记与行动点 |
| 04-hotspot-result.png | 点击书架后的线索获得浮层 |
| 05-clueboard.png | 线索板，7 条线索与筛选分组 |
| 06-reason-hit.png | 推理台命中 K1 的连线动画 |
| 07-dock.png | 码头场景与最终判断台 |
| 08-ending.png | 某个结局页全文 |
| 09-archive-slots.png | 档案库三个存档槽 |
| 10-test-pass.png | hvigorw test 全绿输出 |

示例引用写法（截图补齐后取消注释即可）：

```markdown
![首页](docs/screenshots/01-home.png)
```

## 演示录屏

录屏文件为 `docs/demo.mp4`，时长 6—8 分钟，内容依次为：接案 → 特藏室收线索 → 编辑部 → 钟楼停电 → 推理验证 → 最终判断 → 结局 → 强杀进程重启恢复 → 测试运行。分镜与口播稿见 `docs/录屏脚本.md`。

## 数据持久化说明

- 进度快照（阶段、当前场景、剩余行动点、信任值、标记、已得线索、已触发节点）序列化为 JSON，写入 Preferences 的 `save_slot_1..3` 键；写入时先写 `_tmp` 再覆盖正式键，避免半写损坏。
- 线索明细与事件日志写入 RDB：`tb_clue(slot, id, state, discoveredAt)`、`tb_event_log(slot, nodeId, action, trustAfter, createdAt)`。
- 存档列表卡片读 Preferences 的 `slot_meta`，与 `save_slot_N` 同步更新；删除存档时两侧同步清理。
- 启动时先校验 `slot_meta` 与实际键的一致性，不一致则以实际键为准重建元信息。

## 版本与分支

- `main`：可运行主干，每次合并前需能编译并跑通 9 条测试。
- `dev`：集成分支。
- `feat-*`：功能分支，完成后合并回 `dev`。
- 提交信息格式：`类型(模块): 说明`，类型限定 feat / fix / test / docs / refactor。

## 已知限制

1. 剧情为单案单线，没有多案件复用同一引擎的设计，新增案件需要改 `case_content.json` 并补充对应资源。
2. 场景视觉依靠配色、纹理与动效，没有写实场景插画。
3. 未做平板与折叠屏的自适应布局，仅在 320—420 vp 宽度内验证。
4. 音效为可选占位，未接入完整音频资源。
5. 存档为本地单机，无云同步。

## 许可

本项目为课程作业，代码与剧情文本仅供教学与学习交流使用。
