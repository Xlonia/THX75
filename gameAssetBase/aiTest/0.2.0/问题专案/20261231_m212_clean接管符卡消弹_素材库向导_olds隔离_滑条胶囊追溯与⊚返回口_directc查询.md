# m212：clean 接管符卡消弹＋素材库向导＋olds 隔离＋滑条·胶囊追溯·⊚ 返回口＋directc（作者 2026-12-31 消息；12-31 开工、01-01 收尾；第 269 轮·清单点 86）

> 作者消息要点：①复核答复六条（clean 留空=敌对一方可行；旧 clean 是新 clean 的子集——"可以将 THX75 中的那些符卡消弹用现在功能完成了，就像我之前的意思——尽量把旧版本的代码实现变为新编辑器可以直接修改，包括片段化、转为花映塚实现，都是这个目标"；history 口径确认；"不直接列出所有图片，而是将其先做进素材库向导，先以目录树的形式展示所有文件夹，然后每个种类的素材分别允许用户勾选是否在素材库显示这些文件夹的素材"；键格式收到；检索器分组"做的好"）②"创建一个 olds 文件夹，把所有用途较少、过去实现、残留等，都隔离到 olds，在 olds 文件夹还应该有一个 olds.md，用于记录移动到这里的文件原来在哪"③"整理一下本版本清单里非未来版本解决的问题……争取两三轮任务、在这个跨年的时段结束 0.2.0 的版本"④"本批次主要的任务正如你说的，那些之前点名的内容（当然也包括版本清单里说过本版本完成但还没做的），没有明显疑问的地方就直接做吧"。

## 一、本轮落地（作者反馈逐条对码）

| # | 作者原话 | 落地 | 位置 |
|---|---|---|---|
| 1 | "以前的 clean 功能是现在的子集，可以将 THX75 中的那些符卡消弹用现在功能完成了" | **符卡缺省每拍流程**：宿主原先硬编码的兜底 `steps_tick=[{"op":"clean","params":"inspellrange"}]`（`_mount_tier_spell`／`_spell_timeline_run` 两处）撤除，改为一个可编辑流程 `spelltick(){ clean("", "spellrange()") }`——符卡没写每拍步骤、也没挂 spelltick 脚本时每个事件帧跑它（`run.tick_default`）。编辑器逻辑工作区脚本列表多一项「缺省·符卡每拍（内置）」：打开即该流程的节点图，保存＝另存为脚本 `spell_tick_default`（内容脚本优先于内置；删掉＝回内置）。**挂了 spelltick 脚本的符卡不再叠加缺省**（侦查实锤：此前只看 steps_tick 是否为空，挂了脚本也照样叠加硬编码消弹） | `battle_arena.gd` `_mount_tier_spell`/`_spell_timeline_run`/`_ms_spell_tick`/`_ms_spell_has_tick`/`_spell_tick_default`；`flow_script_store.gd` `SPELL_TICK_DEFAULT`/`builtin_spell_tick_default`/`spell_tick_default_script`/`spell_tick_default_nodes`；`danmaku_editor.gd` `_refresh_ng_scripts`/`_ng_load_script` |
| 2 | 同上（旧=新的子集） | **旧写法归一**：宿主读到旧写法先归一成新写法再走同一条路（`_clean_by_emitters`）——`inspellrange`→`spellrange()`；`范围=N`→`radius(N)`；旧 `sel:`/`ev:` 记法→对应函数链。**spellrange()＝符卡登记范围**：半径＝svgresign 注册的半径→档位半径（能力 50／符卡 80／主要 150）→50，宿主代入成 `radius(R)`。**两种清除方式**：纯范围＋角色选择器留空＝持续消弹域（可视圆＋每事件帧再武装，与旧符卡消弹逐帧同款）；带其它条件（older/newer/max/带状/事件名）或指定发射者＝一次性清除 | `battle_arena.gd` `_exec_flow_step` clean 分支、`_clean_legacy_dsel`、`_dsel_run_radius`、`_dsel_pure_radius`、`_num_txt`、`_clean_by_emitters`；`bullet_ops.gd` `parse_dsel`（新函数 `spellrange()`/`inspellrange()`） |
| 3 | （做 clean 时查出的潜伏缺陷） | **函数链带小数被拆坏**：`BulletOps.parse_dsel` 原按所有 `.` 拆段，`radius(80.5)` 被拆成 `radius(80`／`5)` 整段丢失＝选不到任何弹（用户手写小数半径同样会坏；m212 宿主代入 `radius(80.0)` 实锤）→ 只按括号外的点拆段 | `bullet_ops.gd` `parse_dsel` |
| 4 | "不直接列出所有图片，而是将其先做进素材库向导，先以目录树的形式展示所有文件夹，然后每个种类的素材分别允许用户勾选是否在素材库显示这些文件夹的素材" | **素材库向导**（`asset_dirs_dialog.gd`）：左＝素材种类下拉（图片／字体…`ContentFS.ASSET_KINDS`），中＝目录树三态勾选（勾＝显示·取消＝隐藏·半选＝下级里有不同设置），右＝说明与计数。勾某文件夹＝只对它设一次、下级沿用（想单独留下某下级就点它单独勾上）；「全部显示」清掉本种类设置。入口：素材库左坞「文件夹显示…」按钮；图片/字体数据源向导里的「文件夹…」按钮（设置改动后该向导目录即时回灌）。**生效处**：图像/字体数据源向导目录、素材库纹理列表。设置随内容走（`thx_kernel_cfg.json` 的 `asset_dirs` 键——独立编辑器与内嵌编辑器同一份；AI 自主：没存本机偏好 editor_prefs.json，理由=排除应随内容包走） | `content_fs.gd` `ASSET_KINDS`/`asset_dir_effective`/`asset_dirs_filter`/`asset_dirs_tree`；`kit.gd` `asset_dirs_cfg`/`asset_dir_hidden`/`asset_dir_set`/`asset_dir_clear`；`danmaku_editor.gd` `_open_asset_dirs_dialog`/`_on_asset_dirs_changed`/`_ng_dyn_items`（fonts/images 过滤）/`_refresh_assets`；`flow_param_wizard.gd` `dirs_requested`/`reload_ext`/「文件夹…」 |
| 5 | "创建一个 olds 文件夹，把所有用途较少、过去实现、残留等，都隔离到 olds，在 olds 文件夹还应该有一个 olds.md" | **工程根 `olds/`**：75 项移入（被 git 跟踪的 47 项用 `git mv` 保留历史；未跟踪残留 27 项普通移动；空目录 1 个删除）。`olds/olds.md` 逐条记"现在在 olds 里的路径 ← 原来在哪＋入库状态＋类别＋备注"，末尾留档核对后不动的项（title_menu 运行时装载的 `reimu_bgswf.gd`/`themes/`、作者 12-25 新写的 `gameAssetBase/scripts/`、活跃运动池、探针沙箱…）。`olds/.gdignore`（Godot 整目录不导入不解析——旧 .gd 留在工程树会污染全局类缓存）＋`olds/.gitignore`（未跟踪残留不再刷 git status）。kit `ContentFS.RESOURCE_SKIP_DIRS` 加 `olds`（内容根＝项目根，否则旧图片全进素材目录）；导出预设 `exclude_filter` 加 `olds/*`（隔离区里有 125MB 导出残留与参考工程；`.gdignore` 拦不住 include_filter 的 txt/csv/json 扫描）——该文件工作树里另有作者未提交的改动，提交时只暂存 HEAD＋这一处 | `olds/`、`olds/olds.md`；`content_fs.gd`；`export_presets.cfg`；移动脚本 `调试数据/m212_olds_move.py`＋日志、`m212_export_exclude.py` |
| 6 | "有明确最大值的参数=带拖动条的输入框"（作者 2026-12-24 原话） | **拖动条**：形参声明加 `range: [lo, hi, step]`（透传到槽）；节点内值框底部细轨（按住拖＝直接改、点上半＝打字；行内框打开时底下带 HSlider）；检查器同款 HSlider。**梳理结果**：全部 20 个数值形参里只有 `setspell 序号`（1~3）有可靠的最大值——其余（伤害值/数量/速度/磁吸半径…）策划案没给上限，不硬造；循环次数上限 256 是防死循环护栏不是参数上限。作者若要给某些参数加上限，在 `flow_signature.gd` 对应形参加 `"range": [lo, hi, step]` 即可 | `flow_signature.gd` setspell；`flow_graph.gd` `_slot_dict`；`node_graph.gd` `_range_of`/`_slider_at`/`_slider_move`/`_slider_fmt`/`_draw_slider_track`/`_apply_param_value`；`danmaku_editor.gd` 检查器 |
| 7 | "不能输入的（角色）=胶囊形文本显示框双击追溯连接节点（多连接弹菜单）" | **胶囊形显示框＋追溯**：接了线的槽（接续槽与值槽）＝胶囊形显示框（显示来源节点·边线＝来源种类色；值槽行尾 ⊚）；双击胶囊＝跳到来源节点（选中＋画布平移到居中）；双击返回数据节点的 ⊚ 输出口＝跳到它接到的节点，接了多个＝弹菜单列出；检查器外供行加「追溯 →」按钮。**没接线的槽按作者记法**：可打字的＝下划线式输入框；选取/拉线/角色/解除条件等＝括号式（不能文本定义） | `node_graph.gd` `_draw_slots`/`_draw_capsule`/`_draw_brackets`/`_trace_at`/`_jump_to`/`_trace_menu_show`/`_slot_typable`/`_src_color` |
| 8 | "⊚=引用节点图返回数据的行＋右侧同类图标连接"（视觉升级） | **⊚ 返回口**：返回数据的节点（查询/常量/运算/命题/选择器/检索器/取参/列表/取位）右侧输出口＝外圈圆环（种类色）＋内嵌类型字形（1130 规范的形状照旧可读）；流程形输出（触发器/操作/语句的接续）仍是原来的圆。**对照 Penpot 板 v2·05 实读对色**：触发器/命题嵌套＝紫边紫底（#c887ff／#241a2e），目标选择器＝蓝边蓝底（#3bc5ff／#1d2a3d）——此前命题嵌套画成蓝边、目标选择器画成绿边，与设计稿不符 | `node_graph.gd` `C_TRIG_BG`/`C_TSEL_BG`/`C_CAPSULE_BG`、`TYPE_COLOR`、`_panel_bg`、`_draw_out_port`、`_draw_shape`（半边长参数） |
| 9 | "directc/角色方向查询（宿主语境补）" | **directc 运动方向**（策划案 新二 L1411）：一圈以 −11.25° 为起点分 16 份（每份 22.5°，第一份序号 0）；宿主每物理帧按位移记（`_ct_directc_track`；从未移动=−1；停下后保留最近一次方向）；进实体命题语境 `_ct_ctx`、角色命题编译变量表、流程条件语境、查询节点目录（角色·运动方向directc）、取参目录。0 向右·4 向上·8 向左·12 向下 | `battle_arena.gd` `_char_triggers_tick`/`_ct_ctx`/`_ct_cond_ok`/`_ct_directc_track`/`_ct_directc`；`flow_graph.gd` `QUERY_ITEMS`/`QUERY_DESC`/`UBY_PARAMS` |
| 10 | history 口径确认／键格式收到／检索器分组"做的好" | 无改动（按作者确认） | — |
| 11 | "整理一下本版本清单里非未来版本解决的问题……争取两三轮任务……结束 0.2.0" | 成表见全点清单「三十」与本文第七节 | — |

**文档**：`docs/FLOW-SYNTAX.md`——四（弹幕选择器表加 `spellrange()`、小数半径说明）、五之二改写（两种清除方式＋旧写法归一）、新增五之三（符卡缺省每拍流程）、八（directc）、九（素材库文件夹显示设置）。

## 二、设计取舍（AI 自主处，可改）

1. **缺省流程放哪**：做成"内容脚本优先、内核内置兜底"（`spell_tick_default`）。没做成 SpellData 新字段——符卡千张，逐张写缺省值是噪音；一张缺省脚本改一次全改。符卡自己接管的两条路（写每拍步骤／挂 spelltick 脚本）都停用缺省。
2. **持续消弹域 vs 一次性清除**：旧符卡消弹是"每事件帧把敌对弹挡在圆外"的持续域（`clear_radius`＋8 帧再武装，`_physics_process` 每帧衰减）。为了"旧=新的子集"逐帧行为不变，纯范围＋敌对一方走 `_apply_clean`（同一函数）；带条件的一次性清除走 `_clean_by_emitters` 的逐发路径。
3. **素材库设置存内容不存本机**：`thx_kernel_cfg.json` 随内容包走，独立编辑器与内嵌编辑器读同一份。
4. **弹幕纹理文件夹也归"图片"种类管**：`gameAssetBase/shooting/danmaku16pxs` 在图片目录树里是一个可勾的节点——勾掉它＝素材库不再列内容根里的弹幕纹理（标题提示）。编辑器自带的内核纹理（`addons/…/data/textures`，扫描本就跳过）不受影响。
5. **拖动条只给有可靠上限的参数**：见一·6。
6. **`stype` 槽元数据**：槽里新增声明类型 `stype`（编辑器区分"弹幕选择器槽"与"事件名槽"——两者向导键都是 `dyn:events`，只有前者目录打头 `spellrange()`）；旧图没有该键＝按形参表查。

## 三、0.2.0 未完成项清单（非未来版本解决的）与收尾排期

口径：只收"0.2.0 内该做而未做"的；作者明确延期到 0.2.1 的 13 项另册（见全点清单第六节与点 80 备忘）不计。

### 3.1 已做完（m212）

点名四件（滑条／胶囊追溯／⊚ 返回口／directc）＋clean 接管符卡消弹＋素材库向导＋olds 隔离＋清单整理。

### 3.2 仍未做（按排期）

| 轮 | 事项 | 出处 | 体量估计 |
|---|---|---|---|
| **m213**（第 270 轮） | ①0.2.1 地基六件：数学函数节点／类型转换／子流程调用／注释框／执行高亮／撤销覆盖核查 ②同族小项：smooth 无 CSV 列（存盘丢）；display 位置改场地点选取；display 样式与时长"专门探讨"（作者点名——需作者给方向，AI 备方案） | m208/m210/m211 下批；m207 | 大（六件各成一件） |
| **m214**（第 271 轮） | ③场地规则变量声明→轮次模板章→试炼场入口（链路：变量声明是另两件的前置）④可测试性集中批（整体/章节分段测试）⑤花映塚式自定义对战的引擎侧缺口：弹幕预算列（变量声明与③同批） | m207/m209/m210/m211 | 大 |
| **m215**（第 272 轮·收尾） | ⑥0.2.0 收尾：全清单逐点核对（◎→✓）、交接书（作者："在几批工作后，或者本版本收尾，我们写一套交接书"）、版本收口 ⑦保存链 Q5 逐面盘点补证（B6 落地清单无对应） | m209/m204 | 中 |

### 3.3 需作者一句话裁定（不裁定＝按建议走）

| # | 事项 | 现状 | 建议 |
|---|---|---|---|
| a | 跨章相关（E-12/T-18） | 作者令缓做·随全点 10 演进 | 不计入 0.2.0 收尾条件 |
| b | 花映塚式自定义对战（编排四件＋模板三件＋消望一件＝投降） | m209 必做清单成文（设计专案留档），实现未动 | 只做引擎侧缺口（见 m214⑤），编排/模板/投降留 0.2.1 首批——**若作者认为必须进 0.2.0，收尾要再加一轮** |
| c | 可测试性集中批 | 作者："日后集中处理" | 排 m214；装不下则顺延成 m215、收尾轮后移一轮 |
| d | display 样式与时长专门探讨 | 作者："需要专门探讨" | m213 里 AI 出方案请作者批 |
| e | 符卡宣言画面 | 作者承诺 m207 开工前补策划案描述，至今未见（已列 0.2.1 备忘） | 不阻塞 0.2.0 收尾；提醒 0.2.1 开工前补 |
| f | m204"4 张小表已修改"归因 | 无下文 | 结案（此后各轮导出与 md5 核对均正常） |
| g | 剩余纯打字槽 12 个 | 自由文本 4／规则下属参数 3（作者令 0.2.1）／矢量动画·贝塞尔文件·image 起点·对话主题 4／display 位置 1 | 本版本只做 display 位置；其余随各自系统（0.2.1） |

## 四、待作者复核

1. **符卡缺省每拍流程的停用条件**：符卡写了每拍步骤**或**挂了 `spelltick` 脚本＝以它为准、不叠加缺省（此前挂了脚本也叠加硬编码消弹——这是行为变化，现有符卡数据里没有挂 spelltick 脚本的，实测无影响）。
2. **旧 `clean|sel:/ev:` 记法的归一**：以前 sel:/ev: 对 clean 实际无效（仍按登记半径武装消弹域）；现在 sel: 的半径/带状、ev: 的事件名真生效。官方数据里没有这种写法（只有 inverse/inheritdamage 用 ev:），属纯理论变化。
3. **拖动条范围**：目前只有 `setspell 序号` 有。要不要给别的参数加上限（如 setspeed 0~x、itemget 范围 0~x）——请给数值，AI 照加。
4. **素材库设置存内容不存本机**（设计取舍 3）。
5. **弹幕纹理文件夹也归图片种类管**（设计取舍 4）。
6. **directc 的角度基准**：取数学角（0 向右、4 向上、8 向左、12 向下）；策划案只写了分份起点 −11.25°，没写 0 号份对着哪边。
7. **节点底色对色**（触发器/命题嵌套紫底、目标选择器蓝底）与 **没接线槽的记法**（可打字＝下划线、选取类＝括号）——对照 Penpot 板 v2·05 实读与作者 12-24 原话；请在编辑器里看一眼实际观感。
8. **olds/ 移入清单**（`olds/olds.md` 75 项）：其中 Tiled 工具链（map/、*.tsx、*.tiled-*）、参考下载件（godot-2d-rpg-main 等）、0.0.8 试验场景三件套是被跟踪文件——`git mv` 保留了历史，要取回按 olds.md 的原路径移回即可。`bin`（无扩展名 PE 可执行·1031）来历不明，移入隔离未删。

## 五、0.2.1 待办（作者点名·不计入本版本）

包含循环的 history；ruleset／场地规则作资源；战利品表＝游戏资源系统；规则下属参数 3 个打字槽；运算节点清单（节点图 v2）；片段自定义事件帧率；连锁召唤器；图片转字体工具；纵向 Scratch 式节点图；dialog/display 字符串格式代码；9 个未实装关卡操作单独写；符卡宣言画面；游戏 UI。

## 六、过程失误（如实）

1. **函数链带小数被拆坏**（潜伏缺陷，本轮自查抓出）：`parse_dsel` 按所有 `.` 拆段，`radius(80.0)` 丢失——首版 `_dsel_run_radius` 用 `str(float)` 生成 `radius(80.0)` 触发，挂载探针 I17c/d/f 与 I16l 四条同时红；定位后两头都修（拆段看括号深度＋整数不带 .0）。
2. **素材库向导窗口 `rebuild()` 把扩展名表转成了字符串**（`str(Array)` 传给 `list_resource_files`）→ 运行时报参数类型错、目录树空——编辑器闭环探针 BE17b 抓到，改传数组。
3. **`asset_dir_clear` 留空壳键**（`asset_dirs: {}` 仍写进配置）——BE17a 抓到，改为表空即去掉键。
4. **设置改动回灌时对已释放的向导取值**（`var wz: PopupPanel = 已释放实例` 报错）——探针里此前打开过的向导已释放，BE 抓到；改先验活。
5. **探针笔误**：I17 段五个 `:=` 推断失败（Variant 返回值须显式类型）、一处缩进多一个空格、占位变量名；BE17 的变量 `fn` 与既有作用域重名——各改一次即过。
6. **违反协议⑰一次**：探针加固补丁用 Bash heredoc 落盘，反斜杠被吃（锚点匹配失败 2 次）——改用 Write 落盘后通过。本轮其余脚本均按协议 Write 落盘。
7. **额度中断一次**（20261231 末）：中断点=挂载探针排障中；续做前按协议㉒核对两仓工作树（kit 11 文件＋新文件、th75 两探针）与被删行，无损。
8. **中断前一度把 `spellrange()` 加进了整个 `dyn:events` 目录**（事件名槽也会选到它）——自查发现后改为只给弹幕选择器槽（新增 `stype` 槽元数据）。
9. **失误测试自身的毛病四条**（主跑 32 条里 4 条不算数，逐条修正后复抓）：M06 注入串少一个闭括号＝内核类解析失败→探针挂到超时（200 秒白等）；M28 同类（把 `var` 行改成 `return`＝后面用到未声明变量）；**M18 两版都注在"测试值不经过的分支"上**（关掉整数分支后通用分支照样得 "80"；改通用分支又只对小数生效）＝行为不变的无效注入，MISSED 不算数——第三版注整数分支的 return 才真被抓；**M27 是断言没落在被注坏的路上**（只查了信号连接数，没查"按下按钮真的弹出窗口"）→ BE17c 补硬（按下「文件夹…」→ 素材库向导窗口出现）后复抓。注入器随之加一步"注入后先 `--check-only`"（协议㉓）。
10. **又违协议⑰两次**：探针加固补丁用 heredoc 落盘（反斜杠被吃、锚点失配两次）；改注入器条目时再用一次 heredoc（替换文本行首 tab 被吃，所幸无害）。其余脚本均 Write 落盘。
11. **素材库向导窗口重建后可能折叠**：自查补 `set_collapsed(false)`（勾一下不该把展开的文件夹折回去）。
12. **导出预设漏排除 olds/**：隔离区里有 125MB 导出残留与参考工程，`.gdignore` 不拦 include_filter 的 txt/csv/json 扫描——补 `olds/*`；该文件有作者未提交改动，用 `hash-object --no-filters`＋`update-index` 只暂存自己的一处。

## 七、验证

| 项 | 结果 |
|---|---|
| 解析检查 `--check-only` | 14 个改动文件（kit 11＋探针脚本 3）零 Parse Error |
| diff 体检 | 115 条被删行逐条核对＝全部为本批有意改动（`调试数据/m212_diffcheck.log`） |
| flow_script_probe | `FLOWSCRIPT_DONE fails=0`——FS16g（查询目录 27 项）＋新增 FS19a–f |
| flow_mount_probe | `FLOWMOUNT_DONE fails=0`——新增 I17a–h（I16l 旧文本读入两形参走归一路径照过） |
| flow_runtime_probe | `FLOWRUNTIME_DONE fails=0` |
| editor_closure_probe | `EC_OK`——新增 BE17a–e；BE17a 对 `thx_kernel_cfg.json` 先备份后逐字节还原（md5 `4132f126…` 全程不变） |
| 失误测试 | **32 条全被抓**（`m212_failtest.py`：首跑 28 抓到＋4 条注入串自身毛病修正后复抓；注入器加「注入后先 --check-only」一步；**最终代码完整重跑 run5＝正式记录：caught=32 bad=0、全部 restored=OK**；记录=`m212_failtest_journal.txt`＋五次日志） |
| 回归 | **21/21 全绿**＋gameAssetBase md5 零变化（1020 文件·聚合 `6b3a284e3589`）——`m212_regression.log` |
| th75 编辑器模式 | `c561031` exit=0、零脚本错误（仅有的 10 条 ERROR 全＝godot_ai_workbench 插件退出清理·环境旧况） |
| 独立副本编辑器模式 | `755b72b` exit=0、零脚本错误、零 ERROR；project.godot／project.godot.standalone 在位 |
| kit 新克隆冒烟 | 整仓克隆两次 rc=128（网络）→浅克隆成功 head=`755b72b`；新克隆编辑器模式 OK；kit_smoke **KIT_OK**（4 PASS）／editor_smoke **EDT_OK**（13）／entity_smoke **ENT_OK**（5）／flow_probe **FLOW_OK**；ext_smoke FAIL 4＝新克隆无 C++ 扩展二进制（四项装载失败·th75 侧 EXT_OK·非回归） |
| 推送后复跑 | FSP fails=0／FMP fails=0／FRT fails=0／EC_OK |
| 三仓 | kit=`755b72b`／th75=`973fc61`（olds 隔离）＋`c561031`（m212 主提交）＋收尾验证记录提交／独立副本=`755b72b` |

**没覆盖到的（如实）**：①素材库设置里"字体"种类的编辑器接线（`_ng_dyn_items` 的 fonts 过滤）——内容根里包内字体为 0，没有真实数据可断言，只有纯函数（FS19e）覆盖；②节点图的绘制类改动（胶囊/括号/下划线/拖动条细轨/⊚/底色对色）只有函数在位与数据路径断言，**实际观感请作者在编辑器里看一眼**；③拖动条目前只有 `setspell 序号` 一个槽有。

## 八、下批

m213：0.2.1 地基六件＋smooth CSV 列＋display 位置场地点选取＋display 样式与时长方案。见第三节排期。
