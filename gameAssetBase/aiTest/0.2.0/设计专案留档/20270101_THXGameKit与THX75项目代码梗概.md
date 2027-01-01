# THXGameKit 与 THX75 项目代码梗概

（20270101·m213·作者 20261231 消息："如果没有大事项的话，本批次还可以做一个关于整个 THXGameKit 与 THX75 的项目代码梗概"）

> **读者**：接手本项目的开发者（含下一版本起参与的其他模型）。
> **口径**：行数＝`.gd` 物理行；盘点于 kit `main@755b72b`＋m213 工作树／th75 `7c6aa4b`＋m213 工作树（20270101）；只计第一方脚本，不含 `.godot/`、第三方插件与 `aiTest/` 里的代码快照。
> **术语**：从策划案与 kit `docs/TERMINOLOGY.md`；"m 编号"＝提交轮次，只增不减。
> **本文只讲"有什么、在哪、谁调谁"**；"怎么改才不出事"的规矩见 kit `docs/CRITICAL-AREAS.md`（禁区清单）与下文第九节。
> **凡标"（按文件名/头注释）"的职责描述是 AI 据名字与文件头注释归纳的**，没有逐行读过全文；其余事实均经 grep／读文件核对。

---

## 〇、三十秒版

1. **两个仓库、三份工作目录**：内核仓 THXGameKit（github.com/Xlonia/THXGameKit）在 th75 里是子模块 `addons/thxgamekit/kit`，另有一份独立副本 `D:\Hyomumoene\game\THXGameKit`；游戏仓 THX75（github.com/Xlonia/THX75）在 `D:\Hyomumoene\game\th75`。
2. **三层**：内核 Kit（弹幕引擎＋弹幕编辑器，`kit/addons/thx_gamekit`）→ 玩法插件「消望」（决斗宿主，`kit/addons/keshinozo`）→ 游戏 THX75（数据、剧情、C++ 性能扩展、探针）。
3. **一切数据驱动**：弹幕事件、角色、符卡、片段、章节、场地规则、流程脚本全是 CSV／JSON／纯文本／包文件；**引擎不替数据兜底**（例如 m213 撤掉的"符卡缺省每拍流程"——没有在每拍触发器上挂 `clean` 的符卡就是不消弹）。
4. **流程系统**是 0.2.0 的主线：脚本＝触发器节点→操作节点；一张节点图＝一个脚本；符卡／角色／章节／场地／关卡都能挂脚本，操作有等级（角色(符卡)＜章节＜场地＜关卡）。
5. **性能靠 C++ 扩展＋GPU**：GDExtension 四个类（表达式编译、批量运动学、弹幕.setup、空间哈希）＋ 13 个 GLSL 计算着色器（弹幕图 DDM、热力图族）；源码在 th75 `extension/`，运行时探测类名、没有就自动回退 GDScript。
6. **先读禁区再动手**：`project.godot` 有两条铁则（见第九节），历轮"项目缺失／打开即坏"事故全出在这里。

---

## 一、仓库与工作目录

| 名称 | 位置 | 说明 |
|---|---|---|
| 内核仓 THXGameKit | 远端 github.com/Xlonia/THXGameKit | 弹幕引擎内核＋编辑器；Godot 4.7 插件形态；自带 `project.godot`（可独立打开＝"裸本体"） |
| ├ 子模块（th75 内） | `D:\Hyomumoene\game\th75\addons\thxgamekit\kit` | **裸嵌套侧**：这里的 `project.godot` 必须不存在（改名 `project.godot.standalone`）——嵌入宿主时若在位，内核全局类不注册＝类全失效 |
| └ 独立副本 | `D:\Hyomumoene\game\THXGameKit` | **恒在位独立副本**：`project.godot` 与 `project.godot.standalone` 都必须在位；任何流程不得删除或改动 |
| 游戏仓 THX75 | `D:\Hyomumoene\game\th75` | 游戏＋数据＋扩展源码＋探针；`.gitmodules` 指向上面的内核仓 |

**同步方向（双向同步铁律）**：kit 改动 → kit 提交推送 → 独立副本快进（`git pull --ff-only`，随后三查：`project.godot` 在位／`standalone` 不入库／类缓存）→ th75 提交子模块指针并推送。跨仓改动（代码／资产／配置三面）必须互相同步；只改一侧＝两侧行为分叉。

**Autoload**：

| 单例 | th75 | 裸本体 | 文件 | 职责 |
|---|---|---|---|---|
| `THXKit` | ✓ | ✓ | `core/kit.gd`（830 行） | 内核数据基底：事件池／Mod 覆盖层／槽位与时间轴解析／官方表同步／内容根配置（素材库文件夹显示等） |
| `GameGlobals` | ✓ | ✓ | `keshinozo/game_globals.gd`（942 行） | 消望插件全局：事件池、自定义对战配置、编辑器状态跨场景保持 |
| `Dialogic` | ✓ | — | 第三方 `addons/dialogic` | 剧情系统 |
| `StoryBridge` | ✓ | — | `scripts/story_bridge.gd`（138 行） | 剧情桥（m126） |
| `ProfilerSaver` | ✓ | — | `profilersaver.gd`（56 行） | 性能数据落盘（默认禁用，`TH75_PROFILER=1` 开） |
| `GawWorkbenchRuntimeProbe` | ✓ | — | 第三方 `addons/godot_ai_workbench` | 第三方插件的运行时探针 |

**主场景**：th75＝`scenes/title_menu.tscn`（根脚本＝kit `keshinozo/ui/title_menu.gd`，游戏标题画面）；裸本体＝`scenes/title_menu.tscn`（根脚本＝`editor/title_menu.gd`，内核标题画面）。两份 `project.godot` 都设 `run/max_fps=60`、`gl_compatibility` 渲染法、子窗口不内嵌（`embed_subwindows=false`）、`vsync_mode=0`。

---

## 二、分层与目录

```
游戏 Game（th75 第一方）  数据/剧情/弹幕图分析层/C++ 扩展源码/着色器/探针
      │ 挂载（submodule）
玩法插件 Plug  kit/addons/keshinozo「消望」  决斗宿主 battle_arena・决斗实体・火控・态势卡・RET・杂兵排布・自定义对战/设置/标题 UI
      │ 依赖
内核 Kit      kit/addons/thx_gamekit         数据基底・弹幕运行时・表达式・实体底座・流程系统・弹幕编辑器・试炼场・场景编辑器
```

### 2.1 内核 `kit/addons/thx_gamekit`（57 个 .gd／约 3.2 万行）

| 目录 | .gd／行 | 内容 |
|---|---|---|
| `core/kit.gd` | 1／830 | autoload `THXKit`，见上表。**路径口径**：内核内部写逻辑路径 `res://addons/thx_gamekit/...`，运行时经 `THXKit.kpath()` 重写到实际挂载点（裸本体＝同路径；th75＝`res://addons/thxgamekit/kit/addons/thx_gamekit/...`） |
| `core/content_fs.gd` | 1／607 | `ContentFS`：内容根统一读取层（m129）。解析序"三源一序，外置优先"；资源种类表 `ASSET_KINDS`；素材库文件夹显示的纯函数（`asset_dir_effective`／`asset_dirs_filter`／`asset_dirs_tree`）；`is_probe_context()`＋`probe_official_write_guard`（探针上下文里禁止写作者官方数据）；`RESOURCE_SKIP_DIRS`（含 `olds`） |
| `core/danmaku/` | 6／3422 | 弹幕运行时：`bullet_runtime.gd`（`Bullet`，1644 行）／`bullet_hash.gd`（`BulletHash`，68）／`danmaku_event_data.gd`（`DanmakuEventData`，1093，@tool）／`danmaku_expr.gd`（`DanmakuExpr`，366，@tool）／`danmaku_tex.gd`（`DanmakuTex`，140）／`timeline_data.gd`（`TimelineData`，111） |
| `core/entity/entity_core.gd` | 1／249 | `EntityCore extends Node2D`：玩法无关的实体底座——三部位 HP/AP／瘫痪、判定圆、慢快机移动、双朝向、局部帧、杂兵跟随、被弹结算 |
| `core/flow/` | 17／6342 | 流程系统（见第四节） |
| `core/data/` | 2／460 | `chara_db.gd`（`CharaDB`：角色/杂兵 CSV 读写基建）／`formation_presets.gd`（`ThxFormationPresets`：杂兵排布预设） |
| `core/render/chara_tex.gd` | 1／155 | `CharaTex`：角色贴图装载（首帧/逐帧） |
| `editor/`（直接） | 11／12542 | 弹幕编辑器主控件 `danmaku_editor.gd`（约 1.08 万行）、`title_menu.gd`（458）、`trial_ground.gd`（205，试炼场）、`danmaku_preview_stage.gd`（473，弹幕预览舞台）、`scenario_editor.gd`（317，@tool，Godot 主屏页签"THXGameKit"的四子标签：场景树/UI 画布/逻辑链/内核引用）＋骨架画布、`preview_overlay.gd`（展示画布）、`game_globals_compat.gd`（编辑器兼容层）、`console_tail.gd`（内窗口调试的控制台尾巴）、`arena_painters.gd` |
| `editor/ui_v2/` | 15／7378 | 编辑器 v2 的各工作区子面板（见第五节） |
| `shaders/bullet_tint.gdshader` | — | 弹幕着色 |
| `data/` | 1／9 | 内核样例数据：`characters.csv`／`spell.csv`／`danmaku_clip.csv`／`danmaku_event*.csv` 表头／`field_rules.csv`／`privates.csv`／`chapters.csv`、`clips_thx/` 两个 .thx、`textures/`（弹幕 16px 基准包＋示例角色）、`timelines/youshio_timeline1.gd` |
| `scenes/` | 1／24 | `danmaku_editor.tscn`／`title_menu.tscn`（主场景）／`trial_ground.tscn` |
| `Tests/` | 23／1297 | 24 个探针/冒烟场景（见第八节） |
| `docs/` | 10 篇 | `ARCHITECTURE-PROPOSAL`／`CRITICAL-AREAS`（禁区）／`FLOW-SYNTAX`（流程伪脚本表达规范 v2）／`INTEGRATION`（接入指南）／`MEMORY-SHARING`／`MIGRATION-STEP1`／`PACKAGE-FORMATS`（包格式 v0）／`SCHEMA-CHARACTERS`／`TERMINOLOGY`（消歧义词典）／`danmaku_motion_api` |

带 `class_name` 的第一方类共 39 个（内核 30＋消望 9）——**内核与插件不得同名**（全局类注册竞争，m38 事故）。

### 2.2 玩法插件「消望」`kit/addons/keshinozo`（17 个 .gd／约 1.25 万行）

| 文件 | 行 | 内容 |
|---|---|---|
| `plugin.gd` | 24 | 最小插件入口，无编辑器侵入逻辑 |
| `game_globals.gd` | 942 | autoload `GameGlobals` |
| `versus/battle_arena.gd` | 8596 | **决斗宿主**（全仓最大）：装载双方角色与杂兵、符卡挂载与时间轴、流程步骤执行（`_exec_flow_step`）、每事件帧 tick、消弹域、被弹结算、AI（态势驱动＋APF＋RET）、热力图族与弹幕图的挂接、HUD、绘制层（`arena_painters`） |
| `versus/battle_entity.gd` | 236 | `BattleEntity extends EntityCore`：决斗实体（角色＋杂兵统一） |
| `versus/fire_control.gd` | 465 | `FireControl`：火力点（主机/僚机、Pt 与 T 系数） |
| `versus/sit_card_system.gd` | 272 | `SitCardSystem`：态势卡（环形缓冲 30 张、正态抽卡 A/N/D） |
| `versus/ret_system.gd` | 264 | `RetSystem`：RET 快速探索树（RET-C 挑战探索树→APF 引力点） |
| `versus/private_formation.gd` | 131 | `PrivateFormation`：杂兵排布（owner 相对位、系绳、增援时间） |
| `versus/key_bindings.gd` | 61 | `KeyBindings`：键位表 |
| `versus/arena_painters.gd` | 47 | 绘制层桥接：`entities` 实体圈／`bullets` 激光与轨道线／`bulletmm` MultiMesh 粒子弹幕／`ddm` DDM 调试 |
| `ui/title_menu.gd` | 223 | 游戏标题画面（th75 主场景根脚本） |
| `ui/versus_menu.gd` | 967 | 自定义对战选人 |
| `ui/settings_menu.gd` | 113 | 设置面板（覆盖层，非场景切换——空转专案教训）；键位页 |
| `ui/completion_view.gd` | 76 | 完成度一览（缺贴图/槽未配全/未实装机控） |
| `ui/preset_point_picker.gd`／`retreat_point_picker.gd` | 41／42 | 机控预设点／撤退预设点的鼠标点选 |
| `ui/placeholder_scene.gd` | 31 | 剧情模式／EX 关卡占位场景 |

### 2.3 游戏 THX75（第一方，th75）

| 目录 | 规模 | 内容 |
|---|---|---|
| `project.godot` | 95 行 | autoload 见第一节；`[editor_plugins]` dialogic／godot_ai_workbench／thx_gamekit／keshinozo；GDExtension `res://project_ext/th75ext.gdextension`（debug＋release 两条目） |
| `scenes/` | 7 个 tscn | `title_menu`（主）、`versus_menu`、`battle_arena`（三者的根脚本都在 kit 的 keshinozo 下）、`danmaku_editor`（根脚本 `scenes/danmaku_editor.gd`＝**独立进程编辑器的包装**，24 行：起一个进程跑 kit 的 `scenes/danmaku_editor.tscn`）、`story_placeholder`／`ex_placeholder`、根 `themes.tscn` |
| `scripts/` | 8／2161 | `story_bridge.gd`（autoload 剧情桥）、`story_test_panel.gd`、`danmaku/`：**弹幕图与热力图分析层**——`ddm_gpu.gd`（`DdmGpu` 260：DDM 伤害弹幕图 GPU 后端）、`heatmap_field.gd`（`HeatmapField` 347：Ht/Hv 双图）、`family_maps.gd`（`FamilyMaps` 583：热力图族期望系 He/Hd/Hr/Hp）、`hv_field.gd`（`HvField` 121：全局速度热点图）、`contour_field.gd`（`ContourField` 408：等高线/等高面）、`ddm_field.gd`（140，整体注释保留）。**宿主按路径 `load("res://scripts/danmaku/*.gd")` 挂接**（`battle_arena.gd` 约 328–340 行），内核代码不硬引用这些类名——宿主没有这些文件时不建 |
| `shaders/` | 3 gdshader＋13 glsl | gdshader：`bullet_tint`／`contour_tint`（等高面色图）／`heat_tint`；GLSL 计算着色器：`contour_down`／`ddm_clear`／`ddm_clear_region`／`ddm_stamps`／`fam_decay`／`ha_block`／`hp_derive`／`ht_derive`／`ht_sample`／`ht_step`／`hv_derive`／`hv_step`／`traj_stamp` |
| `extension/` | C++ 10 文件 1337 行 | GDExtension 源码：`bullet_hot.cpp`（`Th75BulletHot`：表达式 compile/eval/eval_batch）、`motion_hot.cpp`（`Th75MotionHot`：批量运动学 register/step 系列）、`bullet_setup.cpp`（`Th75BulletSetup.apply_frozen`）、`bullet_hash_cpp.cpp`（`Th75BulletHashCpp`：begin_frame/insert/query/count 格构建粗查询）、`register_types.cpp`；`SConstruct`（`python -m SCons api_version=4.7`） |
| `project_ext/` | `th75ext.gdextension`＋`bin/` 两个 dll | 扩展的装载描述与 debug/release 二进制（导出时随行，勿删） |
| `gameAssetBase/` | 数据 | `Characters.csv`（26 行 68 列）／`Enemy.csv`（199）／`charas_elements_arrays.csv`／`danmaku_event*.csv`（六类型分表）／`danmaku_clip.csv`／`spell.csv`（5 列：符卡名＋spellstart／spellfin／spelltick＋scripts）／`privates.csv`／`thx_kernel_cfg.json`（内核配置：`bullet_clear canvas_h canvas_w hitbox_edit plugin_enabled special_hitbox`，运行后还会写 `asset_dirs` 等）／`scripts/*.script.json`（挂载流程脚本，如 `spell_classical_tick`＝spelltick→clean("", spellrange())）／`clips_thx/`（片段 .thx）／`chara/`（.thx＋`motion/` 运动池）／`shooting/`（弹幕纹理 `danmaku16pxs`、角色贴图）／`UIs`／`EFL_uis` |
| `gameAssetBase/aiTest/` | `.gdignore` | AI 工作档：代码快照（0.0.8／0.0.9，带 class_name——**必须 .gdignore，否则遮蔽现役类**）、`0.0.9/`、`0.2.0/问题专案/`（每轮专案）／`调试数据/`（脚本与日志）／`设计专案留档/`、`olds/` |
| `scheme/` | `.gdignore` 12 份 | 策划案（现行＝"弹幕编辑器-新二"）；只读 |
| `content/` | 181 文件 | 部署侧内容根（161 个 .translation＋csv…）；导出产物 `dist/content/` 的源 |
| `Tests/` | .gd 113／.tscn 109 | 探针与冒烟（见第八节）；`Tests/_tmp` 探针写目标、`Tests/_shots` 截图 |
| `Players/Battle/Chars/` | 26 张 | 现役角色贴图库 |
| `themes/`、`themes.tscn`、`reimu_bgswf.gd` | — | 标题画面运行时装载的主题与灵梦标题动画 |
| `Tools/` | 24 个 py | 一次性内核改写/导出脚本（`export_content.py` 等） |
| `olds/` | 隔离区 | 用途较少·过去实现·残留（`.gdignore`＋`.gitignore`＋`olds.md` 记原路径；Godot 与内容根扫描都跳过；导出排除） |
| 根文件 | — | `README.md`／`TECH_SPEC.md`（第①期技术规格书）／`CHANGELOG.md`／`edit.bat`·`play.bat`·`启动弹幕编辑器.bat`·`同步THXGameKit内核.bat`／`export_presets.cfg`（Windows Desktop；`include_filter` 含 `*.csv,*.txt,*.json`；`exclude_filter` 含 `content/*,Tests/*,Tools/*,dist/*,*.md,olds/*`） |

---

## 三、一发弹幕的一生（运行时主链）

```
数据 ──装载──▶ 事件对象 ──触发──▶ 发射 ──每帧──▶ 更新 ──▶ 判定 ──▶ 显示 ──▶ 消弹
```

1. **数据来源**：官方表 `gameAssetBase/danmaku_event_{regular,physical,functed,nodes,laser}.csv`（六类型分表；NodesB 与 Nodes 共表）＋ `.thx` 扩展包（事件表＋材质，SHA-256 签名）＋ `.thxp` 工程包／`.thxe` 发布包。读取优先级（th75 README）：关卡覆盖层 `content/chapter_<id>/` ＞ `content/` 散装 ＞ exe 同级 `*.thxe` ＞ `mods/` ＞ pck 内置基线。
2. **装载**：`THXKit`（事件池、Mod 覆盖层、槽位与时间轴解析、官方表同步）经 `ContentFS` 定位内容根；`DanmakuEventData` 读行、按六类型编译；`DanmakuTex` 把材质名解析成 `Texture2D`（先 .thx 导入的内存缓存，再官方材质库 `gameAssetBase/shooting/danmaku16pxs/`）。
3. **表达式**：`DanmakuExpr` 把参数字段的运算式编译（常量折叠）；`Th75BulletHot` 存在且编译成功则求值走 C++（约 2.8 倍），失败或无扩展自动回退 Godot `Expression`。变量含 `t`（事件年龄）、`t_copy`（副本年龄）、`wpcs`、`to_c`、`gettarget(x/y/d)`、`getChataFriend/Enemy`、`getField`、`r0/r1` 等。
4. **触发**（三条路都通到"某个实体、某个时刻、发射某个事件"）：
   - 时间轴／片段：`TimelineData`（0.1 s 一 tick，`.gd` 纯文本）／`ClipData`（片段＝可安放数个弹幕事件的时间轴）；
   - 流程脚本的操作节点（发射类 op，见第四节）；
   - 火力点：`FireControl` 按角色的火力点排布与占比，把事件分到主机／僚机。
5. **发射与更新**：宿主 `battle_arena.gd` 建弹（`Bullet.new()`→`setup`），进弹幕池（回收用 swap-remove O(1)；出界硬销毁兜底）。每帧 `Bullet.update(dt)`＝运动学＋表达式；批量部分交 `Th75MotionHot`（`register_frozen`／`step_frozen`／`step_table`／`step_wfrozen`）与 `Th75BulletSetup.apply_frozen`。**物理时序**：默认"渲染帧驱动"（每渲染帧恰一次物理，对 catch-up 雪崩结构性免疫），标题画面可勾"旧弹幕模式"回到引擎原调度；`max_physics_steps` 陷阱已锁死不再改。
6. **判定**：`BulletHash`（32px 格空间哈希，CPU 侧被弹解析，语义等价于 DDM 上升沿探测）／`Th75BulletHashCpp`（C++ 建格粗查询，GD 端 per-hit 成员判定）；实体侧 `EntityCore` 结算三部位 HP/AP，`BattleEntity` 追加决斗规则（I 类被剥甲等）。
7. **显示**：绘制层 `arena_painters` 的 `bulletmm` 画家按材质分组 MultiMesh 批量提交（激光与轨道线走 `bullets` 画家）；着色 `bullet_tint.gdshader`；弹幕采样平滑（冻结弹每 N 帧大步进＋中间帧插值）。
8. **弹幕图与 AI**：每帧把印章数据 (x,y,r) 交给 `DdmGpu`（GPU 弹幕图）→ `HeatmapField`（Ht 热力／Hv 速度热点）→ `FamilyMaps`（He/Hd/Hr/Hp 族期望）→ `ContourField`（等高线/等高面显示）；AI＝`SitCardSystem` 态势卡＋`RetSystem` 探索树→APF 引力点。
9. **消弹**：流程操作 `clean(角色选择器, 弹幕选择器)`——纯范围＋角色选择器留空（＝敌对一方）＝持续消弹域（`clear_radius`＋8 帧再武装）；带其它条件或指定发射者＝一次性清除。`BulletOps` 提供弹幕批量操作纯函数（`select`／`reflex`…，`parse_dsel` 解析弹幕选择器，支持 `spellrange()`／`radius()`／函数链）。

---

## 四、流程系统（0.2.0 主线；`core/flow/` 17 文件 6342 行）

**一句话**：脚本是挂在实体上的流程单元（数据形态＋等级规则）——**触发器节点→操作节点**；一张节点图＝一个脚本；触发器节点的参数决定检测什么（策划案里的触发器＝预设触发器表）。

| 层 | 文件 | 内容 |
|---|---|---|
| 数据 | `spell_data.gd`（`SpellData` 104） | 符卡：`spell.csv` 五列＝符卡名＋spellstart／spellfin／spelltick（每格＝挂载的流程步骤 JSON 数组）＋`scripts`（分号分隔的脚本名） |
| | `clip_data.gd`（`ClipData` 348） | 弹幕片段（0.1 s/tick 的时间轴，火力点配置的最小单元） |
| | `chapter_data.gd`（`ChapterData` 485） | 章节＝关卡的组成单元（计分/回档/音乐重复参与单元）；总剪辑＝整关时间轴 |
| | `motion_data.gd`（`MotionData` 56） | 角色运动文件（`.thx` 代码态，`chara/motion`） |
| | `field_rules.gd`（`FieldRules` 423） | 场地规则（规则头＝本地化键名＋ID；特定区域内操作可被应用或覆写） |
| | `level_state.gd`（`LevelState` 206） | 关卡级数值（life／miss／extend／bonus／score） |
| | `behavior_score.gd`（`BehaviorScore` 67） | 行为检测累计（擦弹等；结算规则返回次数并重置） |
| | `char_flow.gd`（`CharFlowData` 113） | 角色流程（本体侧 morerule／部署侧 progess，纯文本） |
| 编译 | `flow_script.gd`（`FlowScript` 377） | 脚本对象（name／触发时机／节点数组）与编译 |
| | `flow_graph.gd`（`FlowGraph` 1339） | 节点图⇄脚本：节点＝纯字典（type：trig 触发器／func 操作／prop 命题／tsel 选择器／flow 语句／blk 语块／q 查询／op 运算／cst 常量…），本类只管语义，绘制在 `node_graph.gd`；查询目录 `QUERY_ITEMS` |
| | `flow_script_store.gd`（`FlowScriptStore` 523） | 脚本文件读写（`gameAssetBase/scripts/<名>.script.json`，`{"format":"thx_flow_v2",…}`）、`scripts_list()`、查询目录；**无内核缺省脚本** |
| | `flow_signature.gd`（`FlowSignature` 550） | 每个操作的形参表（名称/类型/默认/提示/`range`）＝编辑器自动生成输入框的声明源；`OP_DOC`；滑块工具 `slider_unlocked`／`slider_text` |
| 执行 | `preset_triggers.gd`（`PresetTriggers` 219） | 预设触发器表（spelltick 符卡宿主每事件帧／spelltickc 角色侧…） |
| | `op_levels.gd`（`OpLevels` 70） | 操作等级表：角色(符卡)＜章节＜场地＜关卡——低级触发器不能执行高级操作（章节除外） |
| | `entity_ops.gd`（`EntityOps` 281） | 角色定位器 v2：`closest()/farthest()/upst()/downst()/boss()/player()/self()/random()/enemies()`、`iterate(命题)`、`randomp`、`geniterate` |
| | `bullet_ops.gd`（`BulletOps` 179） | 弹幕批量操作与弹幕选择器解析 |
| | `chapter_flow.gd`（`ChapterFlow` 1024） | 章节流程内核：顺序块流转（skip/goto/select/fix/slug/trigged/loop）＋触发器全类（章界／关卡级／globe 并集） |
| 宿主挂载 | `battle_arena.gd` | `_ms_index_all`（读 spell.csv 建索引 `_ms_spell[符卡名][触发时机]`）→`_mount_tier_spell`（挂档位符卡，`steps_tick` 只来自符卡数据）→`_ms_spell_tick`（每事件帧跑符卡 spelltick 脚本＋角色侧 spelltickc）→`_exec_flow_step`（逐操作执行）／`_spell_timeline_run`（无符卡定义时只登记圈并提示一次） |

**节点图铁则**（作者 20261216）：不自动排版、不自动接线；语块内节点手动摆位；删除/断开/移出后绝不为失去连线的节点自动分配连接。

---

## 五、弹幕编辑器栈

| 件 | 文件 | 内容 |
|---|---|---|
| 独立进程编辑器 | th75 `scenes/danmaku_editor.gd`（24 行）＋kit `scenes/danmaku_editor.tscn` | 标题「编辑器」普通左键＝独立进程（推荐）；Shift+左键＝内窗口启动（同进程可拖动子窗口，调试用）。独立进程的报错经 `--log-file` 落盘，`console_tail.gd` 轮询显示（内窗口调试，仅编辑调试器环境） |
| 主控件 | `editor/danmaku_editor.gd`（约 1.08 万行） | 页签构建 `_build_tabs`；事件表单＝`SCHEMA_COMMON`／`SCHEMA_BY_TAG`／`SCHEMA_COLOR` 声明→`_make_form_page`→`_make_widget`→`_collect_form`（带上下限字段的滑块 `PARAM_RANGES`＋`_attach_range_slider`）；CSV 读写与官方表同步；`.thx`／`.thxp`／`.thxe` 导入导出与签名；逻辑工作区宿主 `_ng_*`（脚本列表 `_refresh_ng_scripts`、检查器、向导）；素材库 `_refresh_assets`＋素材库向导 `_open_asset_dirs_dialog`；设置落盘 `thx_kernel_cfg.json`；探针页（事件统计/材质缺失/编译状态）；系统窗口统一出口 `_shell_open`（headless 下不弹） |
| 五区壳 | `ui_v2/editor_shell.gd`（348） | 编辑器 v2 五区布局（m130；实现依据＝`设计专案留档/20261126_编辑器新UI两版设计与批复解答案.md`） |
| 逻辑工作区 | `ui_v2/node_graph.gd`（1915） | 节点图：绘制/交互/框选/平移缩放/行内编辑/值框拖动条（公式或留空＝锁定）/接了线的槽＝胶囊显示框双击追溯/⊚ 返回口/工具条竖杠分组 |
| | `ui_v2/flow_node_picker.gd`（348） | 节点菜单窗口（作用范围下拉＋带介绍的菜单） |
| | `ui_v2/flow_param_wizard.gd`（437） | 参数选取向导窗口（资源类数据源：图片/字体/对话/战利品表…；「文件夹…」转素材库向导） |
| 剪辑工作区 | `ui_v2/timeline_canvas.gd`（1340） | 总剪辑时间轴（动态轨道树，m171） |
| | `ui_v2/clip_preview_canvas.gd`（537） | 章节演练画面（400×400 场地框＋片段条） |
| 角色工作区 | `ui_v2/firemap_canvas.gd`（195） | 火力点配置图（角色剪影＋结界圈） |
| | `ui_v2/motion_panel.gd`（732） | 角色运动面板（单轨运动树） |
| | `ui_v2/hitbox_painter.gd`（144） | 特殊判定盒（位图）绘制子窗 |
| 场地工作区 | `ui_v2/field_canvas.gd`（199） | 场地规则范围画布 |
| 关卡工作区 | `ui_v2/chain_canvas.gd`（153） | 章间连接可视化（顺序块链） |
| | `ui_v2/chapter_preview.gd`（806） | 章节运行预览副本（A7 闭环） |
| 通用 | `ui_v2/assets_list.gd`／`drop_wrap.gd`／`asset_dirs_dialog.gd`（184） | 左坞素材库列表（拖出源）／通用拖放落点／素材库向导·文件夹显示设置（按素材种类勾选目录树） |
| 预览 | `editor/danmaku_preview_stage.gd`（473）／`preview_overlay.gd`（133）／`trial_ground.gd`（205） | 弹幕预览（独立浮窗，Z 发射）／展示画布／试炼场（替换主窗口的弹幕沙盒，Esc 面板） |
| 主屏页签 | `editor/scenario_editor.gd`（317，@tool）＋`plugin.gd` | Godot 编辑器顶栏"THXGameKit"页签（四子标签：场景树/UI 画布/逻辑链/内核引用；两个画布仍是骨架） |
| 内核标题画面 | `editor/title_menu.gd`（458） | 裸本体主场景：编辑器/帮助文档/选项/测试/关于我们/退出；打开 `.thxe` 游玩；弹窗出口同样走 `_shell_open` |

**预览四分名**（TERMINOLOGY）：展示（参数页下方材质+判定盒+旋转中心）／弹幕预览（独立窗口迷你舞台）／试炼场（替换主窗口）／预览窗（内嵌编辑器本体）。

---

## 六、th75 侧的性能与弹幕图分析（作者核心愿景：同内核做弹幕编辑器＋stg 配套游戏，数百上千弹幕 60 帧是刚需）

- **性能红线**：60 帧／逻辑 10 ms。历轮大项：弹幕池化＋swap-remove 回收；MotionHot 批量运动学（"GD/C++ 混合双遍式"是反模式——状态面整体交 C++）；`BulletHashCpp` 格构建；Top5 padding 逐槽紧凑回读；`render_color_alpha()` 定值预计算；物理帧驱动双模式；弹幕采样平滑。
- **GPU 弹幕图**：`DdmGpu`＋`ddm_stamps`／`ddm_clear`／`ddm_clear_region`（消弹残影）等计算着色器；`ContourField`＋`contour_tint.gdshader`＋`contour_down`（等高线/等高面显示，8/16/24/32px 精度设置）；`HeatmapField`／`FamilyMaps`／`HvField`＋`ht_*`／`hv_*`／`fam_decay`／`hp_derive`／`ha_block`／`traj_stamp`。
- **C++ 扩展构建链**：`extension/` 下 `python -m SCons api_version=4.7` → 产物部署到 `project_ext/bin/`（debug＋release 两个 dll 都要——只带 debug 条目曾致导出版故障）。`.gdextension` 条目与 dll 必须成对。
- **导出注意**：`export_filter="all_resources"` 下 `.csv` 不是 Godot 资源，必须靠 `include_filter="*.csv"` 进 pck（m37 致命发布修复）。

---

## 七、数据与包格式

| 格式 | 用途 | 说明 |
|---|---|---|
| CSV | 官方数据表 | 事件六类型分表、角色（`Characters.csv` 68 列，列归属见 `docs/SCHEMA-CHARACTERS.md`）、杂兵、符卡、片段、章节、场地规则、行为检测 |
| `.thx` 代码态（zip） | 弹幕拓展包 | 事件表＋材质；SHA-256 签名；编辑器"导出拓展"产物；角色贴图 `.thx`、片段 `.thx`、运动文件也走它（文件头 `role` 区分） |
| `.thxp` | 工程 | 引用态＝JSON 清单→本地文件（热改即时生效，`projectdata/`）；打包态＝zip 全资源 |
| `.thxe` | 发布 | 签名强校验发布包；放 exe 同级即被读取；内容根首启空态可自动解压 `content_default.zip` |
| `.script.json` | 流程脚本 | `gameAssetBase/scripts/<名>.script.json`，`format: thx_flow_v2` |
| `.gd` 文本 | 时间轴／角色流程 | 纯文本可读 |
| `thx_kernel_cfg.json` | 内核配置 | 随内容走；编辑器设置落盘处（探针改动必须先备份后逐字节还原） |

**`gameAssetBase/` 是作者官方数据**：探针与回归不得往里写（`ContentFS.probe_official_write_guard`＋每轮 md5 前后核对）。

---

## 八、测试体系

| 侧 | 位置 | 内容 |
|---|---|---|
| kit | `Tests/`（23 .gd／24 tscn，根节点全 Node） | `kit_smoke`（KIT_OK）／`editor_smoke`（EDT_OK）／`entity_smoke`（ENT_OK）／`flow_probe`（FLOW_OK）／`ext_smoke`／`title_round_probe`／`window_exit_probe`／`scenario_probe`／`thxp_probe`／`env_detect_probe`／`fps_*`／`render_hunt_probe`／`spin_hunt_probe` 等；`kit_probe_wrapper.gd` 双布局包装；使用指南 `Tests/GUIDE.md` |
| th75 | `Tests/`（113 .gd／109 tscn） | 主回归探针：`flow_script_probe`（FSP）／`flow_mount_probe`（FMP）／`flow_runtime_probe`（FRT）／`editor_closure_probe`（EC）／`field_rules_probe`／`spell_classical_probe`／`tex_identity_probe`／`content_fs_probe`／`live_smoke`（真渲染长跑）；`wrap_*` 8 个包装场景（**kit 自带场景只能经 th75 的包装场景跑**——从 th75 直跑 kit 自带场景会挂超时）；`Tests/Unit` |
| 流程 | — | 每轮串行回归 21 项（EC／FSP／FMP／FRT／FC／A7／M172／CLIP／EDT／SPCLASS／TEXID／CHAP／CT／SMOKE／AE／KIT／ENT／EXT／tex_scan／tex_state／FRULE）＋gameAssetBase md5 前后零变化；失误测试注入器（把实现注坏→探针必须点名抓到）；脚本范式见 `调试数据/m21x_regression.py`／`m21x_failtest.py`／`m21x_diffcheck.py`／`m21x_commit_check.py` |
| 探针约定 | — | 探针写目标一律 `Tests/_tmp`／沙箱（`FlowScriptStore.dir_override`）；断言按名字/位置定位被测对象；探针进程只清带 `--headless --path …Tests/` 的，无参数的 GUI Godot 可能是作者的不动；headless 下不得弹任何系统窗口 |

**控制台 exe 与跑法**：`D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe`；探针 `--headless --path <th75> res://Tests/<probe>.tscn`；解析检查 `--headless --path <th75> --check-only --script res://<脚本>`（autoload 不在→`Identifier not found: THXKit…` 是假警报，只认 `Parse Error`）；编辑器模式验证 `--headless --editor --quit-after 200 --path <工程>`。

---

## 九、改动前必读（禁区索引；全文见 kit `docs/CRITICAL-AREAS.md`）

1. **`project.godot`（两仓各自）★最高危★**：注释符只准 `;`；`enabled` 插件条目必须 `res://` 全路径；autoload／主场景段任何改动＝整工程风险，改后必跑 `--quit-after` 启动验证；单行 read-modify-write 禁令（read→变量→write 分步＋回读）。
2. **裸嵌套侧／恒在位独立副本**：th75 内 kit 的 `project.godot` 必须不存在（kit 仓树永无 `project.godot`——被 `.gitignore` 忽略；`project.godot.standalone` 在库，自 m128c／`81ac919` 起）；独立副本的 `project.godot`（在位且被忽略的本地文件）与 `project.godot.standalone` 都在位。副本 pull/stash/checkout 后三查：`project.godot` 在位／`standalone` 在库且内容未被改动／类缓存重建。
3. **类与全局类**：内核与插件不得同名 `class_name`；`@tool` 内核 `preload` 禁字面量路径（用类名直引）；强类型推断链在编辑器扫描期会爆；autoload（`THXKit`／`GameGlobals`）在 `@tool` 编辑器态不存在——引用处判空。
4. **渲染与场景**：`Window`／`FileDialog` 挂编辑器自身不挂 root（否则 change_scene 后永生残留空转烧帧）；`project.godot` 的 vsync／low_processor 显式设置保留；lambda 内变量不得与外层函数域同名。
5. **流程铁律**：任何 `SCRIPT ERROR` 不当噪声；双副本双验证；探针新增文件后 `--import` 重建；smoke 的每一条 FAIL 都要追查。
6. **编辑工具陷阱**（AI 协作经验）：多行带缩进的改动用落盘脚本按行精确改（编辑工具的弹性空白匹配会按新缩进回写原有行）；每轮编辑后 diff 体检＋`--check-only`；Bash heredoc 会吃反斜杠和行首 tab——脚本一律 Write 落盘再运行。
7. **作者工作区**：`scheme/`、`aiTest/` 只读（仅 `<版本>/问题专案/`、`设计专案留档/`、`调试数据/` 可写）；作者未提交的改动不卷进提交；`.import` 路径漂移噪音永不提交；工作时间内工程里突然出现的新文件先怀疑是 AI 自己的残留。

---

## 十、文档现状提示（以仓库现状为准）

- kit `README.md`"文件结构"一节仍是 0.0.9 内核化之前的平铺布局（`addons/thx_gamekit/danmaku/...`、四列 `spell.csv`），与现状（`core/`＋`editor/`＋`shaders/`＋`data/`、五列 `spell.csv`）不符；"状态"一节停在实体底座 v0。
- kit `docs/CRITICAL-AREAS.md` 第二节写"standalone 文件不入库（git rm --cached 重申）"——这是 m128c（2026-11-26，提交 `81ac919`）之前的口径；现行事实＝`project.godot.standalone` **入库**（m128c 起有意保留在库），kit 仓树**永无** `project.godot`（被 `.gitignore` 忽略）；独立副本的 `project.godot` 在位且被忽略。第九节按现行事实写。
- kit `docs/INTEGRATION.md` 写"当前 0.0.9"与 MIT License；记忆档记 kit LICENSE 已换知楹许可 v1.0（以仓库 `LICENSE` 为准）。
- th75 `scenes/ex_placeholder.tscn`／`story_placeholder.tscn` 引用的 `res://scripts/ui/placeholder_scene.gd` 在 th75 内不存在（实际脚本是 kit `keshinozo/ui/placeholder_scene.gd`）——占位场景，未实装。
- 以上是否回改 README 由作者定；本文不替作者改他的说明文档。
