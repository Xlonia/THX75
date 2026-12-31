# olds —— 隔离区（用途较少·过去实现·残留）

作者 20261231 令："创建一个 olds 文件夹，把所有用途较少、过去实现、残留等，都隔离到 olds，在 olds 文件夹还应该有一个 olds.md，用于记录移动到这里的文件原来在哪"。

- 本目录含 `.gdignore`：Godot 整目录不导入、不解析（旧 .gd 留在工程树里会污染全局类缓存）。
- 内容根扫描（THXGameKit `ContentFS.RESOURCE_SKIP_DIRS`）跳过 `olds`。
- 本目录 `.gitignore`：未跟踪的残留不再出现在 git status；git mv 进来的已跟踪件照常跟踪。
- 以后每轮清理出的残留都按这里走：移入 olds/、在下表补一行（现路径 ← 原路径）。
- 移入日期：20261231（m212）。要取回某文件=按「原路径」移回去。

| 现在在 olds 里的路径 | 原来在哪 | 入库状态 | 类别 | 备注 |
|---|---|---|---|---|
| `olds/gamedata.gd` | `gamedata.gd` | 跟踪·git mv | 早期脚本 | 0.0.8 前根目录脚本；无引用 |
| `olds/gamedata.gd.uid` | `gamedata.gd.uid` | 跟踪·git mv | 早期脚本 | 上项的 uid 伴生 |
| `olds/stats.gd` | `stats.gd` | 跟踪·git mv | 早期脚本 | 根目录早期统计脚本；无引用 |
| `olds/stats.gd.uid` | `stats.gd.uid` | 跟踪·git mv | 早期脚本 | 上项的 uid 伴生 |
| `olds/test1.gd` | `test1.gd` | 跟踪·git mv | 试验场景 | 手工试验脚本 |
| `olds/test1.gd.uid` | `test1.gd.uid` | 跟踪·git mv | 试验场景 | 上项的 uid 伴生 |
| `olds/test.tscn` | `test.tscn` | 跟踪·git mv | 试验场景 | 手工试验场景（引 test1.gd、Players/Marisa） |
| `olds/test-.tscn` | `test-.tscn` | 跟踪·git mv | 试验场景 | 同上 |
| `olds/Players/Marisa` | `Players/Marisa` | 跟踪·git mv | 试验场景 | 0.0.8 时代自机试验角色（仅 test*.tscn 引用） |
| `olds/workbench_mcp_server.gd` | `workbench_mcp_server.gd` | 跟踪·git mv | 过去实现 | 工作台 MCP 原型；现役=addons/godot_ai_workbench |
| `olds/workbench_mcp_server.gd.uid` | `workbench_mcp_server.gd.uid` | 跟踪·git mv | 过去实现 | 上项的 uid 伴生 |
| `olds/_long.gd` | `_long.gd` | 跟踪·git mv | 探针残留 | 长跑探针脚本（1104） |
| `olds/_long.gd.uid` | `_long.gd.uid` | 跟踪·git mv | 探针残留 | 上项的 uid 伴生 |
| `olds/_long.tscn` | `_long.tscn` | 跟踪·git mv | 探针残留 | 长跑探针场景 |
| `olds/_patch16.py` | `_patch16.py` | 跟踪·git mv | 一次性补丁 | 1021~1026 一次性补丁脚本 |
| `olds/_patch17.py` | `_patch17.py` | 跟踪·git mv | 一次性补丁 | 同上 |
| `olds/_patch18.py` | `_patch18.py` | 跟踪·git mv | 一次性补丁 | 同上 |
| `olds/_patch20.py` | `_patch20.py` | 跟踪·git mv | 一次性补丁 | 同上 |
| `olds/_patch31.py` | `_patch31.py` | 跟踪·git mv | 一次性补丁 | 同上 |
| `olds/_bt2.txt` | `_bt2.txt` | 跟踪·git mv | 输出转储 | 1101 输出转储 987KB |
| `olds/_r.txt` | `_r.txt` | 跟踪·git mv | 输出转储 | 1031 输出转储 |
| `olds/bin` | `bin` | 跟踪·git mv | 来历不明 | PE 可执行（无扩展名 365KB·1031）——移入隔离、未删 |
| `olds/AI_热力图-RET-RETA_人类拟真度分析报告.md` | `AI_热力图-RET-RETA_人类拟真度分析报告.md` | 跟踪·git mv | 分析报告 | 0930 分析文档 |
| `olds/godot-2d-rpg-main` | `godot-2d-rpg-main` | 跟踪·git mv | 参考下载件 | Godot 2D RPG 参考工程（515 文件·无嵌套 project.godot） |
| `olds/godot-copy-all-errors-5ab5055222311666b16982270e1fac051cdd17aa` | `godot-copy-all-errors-5ab5055222311666b16982270e1fac051cdd17aa` | 跟踪·git mv | 参考下载件 | 参考插件下载件（export_presets.cfg 排除项仍写着它·无害） |
| `olds/doc-fetch-resources` | `doc-fetch-resources` | 跟踪·git mv | 参考下载件 | 网页抓取素材 |
| `olds/GDScript/addons/YATI` | `GDScript/addons/YATI` | 跟踪·git mv | 过去实现 | Tiled 导入插件副本（未启用；不在 res://addons） |
| `olds/map` | `map` | 跟踪·git mv | 过去实现 | Tiled 地图工具链（含 dialogic-main.zip 参考包） |
| `olds/TH75_0.tiled-project` | `TH75_0.tiled-project` | 跟踪·git mv | 过去实现 | Tiled 工程文件（随 map/） |
| `olds/TH75_0.tiled-session` | `TH75_0.tiled-session` | 跟踪·git mv | 过去实现 | Tiled 会话文件（随 map/） |
| `olds/1blocks.tsx` | `1blocks.tsx` | 跟踪·git mv | 过去实现 | Tiled tileset（随 map/） |
| `olds/item.tsx` | `item.tsx` | 跟踪·git mv | 过去实现 | Tiled tileset（随 map/） |
| `olds/_dis_bench.gd.uid` | `_dis_bench.gd.uid` | 跟踪·git mv | uid 孤儿 | 对应 .gd 已不存在 |
| `olds/_edmode.gd.uid` | `_edmode.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_ext_test.gd.uid` | `_ext_test.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_fcmp.gd.uid` | `_fcmp.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_pre_revert_arena.gd.uid` | `_pre_revert_arena.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_pre_revert_bullet.gd.uid` | `_pre_revert_bullet.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_repcheck.gd.uid` | `_repcheck.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_settime.gd.uid` | `_settime.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_sh2.gd.uid` | `_sh2.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb2.gd.uid` | `_tb2.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb3.gd.uid` | `_tb3.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb4.gd.uid` | `_tb4.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb5.gd.uid` | `_tb5.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb6.gd.uid` | `_tb6.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/_tb7.gd.uid` | `_tb7.gd.uid` | 跟踪·git mv | uid 孤儿 | 同上 |
| `olds/debug.log` | `debug.log` | 未跟踪·移动 | 探针残留 | 编辑器残留日志（1118） |
| `olds/dist` | `dist` | 未跟踪·移动 | 探针残留 | dist/export_probe=一次性导出验证产物 125MB（1130） |
| `olds/probe` | `probe` | 未跟踪·移动 | 探针残留 | content_fs 探针写目标（探针会再生成） |
| `olds/chapter_03` | `chapter_03` | 未跟踪·移动 | 探针残留 | ch_scope 探针写目标残枝（1130） |
| `olds/gameAssetBase/probe` | `gameAssetBase/probe` | 未跟踪·移动 | 探针残留 | ch_scope 探针写目标（探针会再生成） |
| `olds/gameAssetBase/chara/motion_track` | `gameAssetBase/chara/motion_track` | 未跟踪·移动 | 旧轨资产 | m190 退役的轨资产（MarisaA.thx） |
| `olds/addons/thx_gamekit/data` | `addons/thx_gamekit/data` | 未跟踪·移动 | 探针残留 | kit 迁子模块前的游离空文件 chapters.csv(+.import) |
| `olds/Tools/battle_spell.py` | `Tools/battle_spell.py` | 未跟踪·移动 | 一次性脚本 | 内核改写/探针脚本 |
| `olds/Tools/m120_chapter_host.py` | `Tools/m120_chapter_host.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_entops.py` | `Tools/m120_entops.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_entops2.py` | `Tools/m120_entops2.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_probe2.py` | `Tools/m120_probe2.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_probe3.py` | `Tools/m120_probe3.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_rename_probe.py` | `Tools/m120_rename_probe.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_strip.py` | `Tools/m120_strip.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_strip2.py` | `Tools/m120_strip2.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m120_wires.py` | `Tools/m120_wires.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m121_host_probe.py` | `Tools/m121_host_probe.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m121_kernel.py` | `Tools/m121_kernel.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m122_cdf.py` | `Tools/m122_cdf.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m123_multi.py` | `Tools/m123_multi.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m146_field_wires.py` | `Tools/m146_field_wires.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/m147_wires.py` | `Tools/m147_wires.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/rot_pend_wheels.py` | `Tools/rot_pend_wheels.py` | 未跟踪·移动 | 一次性脚本 | 同上（旋转重复批补丁文本） |
| `olds/Tools/spell3slot_ui.py` | `Tools/spell3slot_ui.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/spell_page.py` | `Tools/spell_page.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `olds/Tools/splice_exec.py` | `Tools/splice_exec.py` | 未跟踪·移动 | 一次性脚本 | 同上 |
| `（已删除）` | `_sbtest` | 未跟踪·空目录 | 空目录（已删除） | 1126 空目录 |

## 核对后不动的（留档）

| 路径 | 原因 |
|---|---|
| `reimu_bgswf.gd(+.uid) / themes.tscn / themes/images` | title_menu.gd:32/38/43 运行时装载（活代码） |
| `gameAssetBase/scripts/aa、demo1.script.json` | 官方脚本目录；作者 1225 新作 |
| `gameAssetBase/chara/motion/` | motion_panel 活跃运动池 |
| `Tests/_shots/、Tests/_tmp/` | 探针截图/沙箱写目标（会再生成） |
| `Tests/*.gd.uid` | 已跟踪探针的 uid 伴生（应入库·非残留） |
| `projectdata/` | 作者声明的本地产物目录 |
| `addons/thxgamekit/music/` | 作者音乐目录 |
