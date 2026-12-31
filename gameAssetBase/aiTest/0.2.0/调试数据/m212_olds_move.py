# -*- coding: utf-8 -*-
"""m212：工程根 olds/ 隔离（作者 20261231 令）。
被 git 跟踪的用 git mv（保留历史）；未跟踪的残留普通移动（保持未跟踪）。
每项记录"现路径 ← 原路径"到 olds/olds.md。olds/.gdignore=Godot 整目录不导入不解析。
用法：python m212_olds_move.py [--dry]
"""
import os, sys, subprocess, shutil, datetime
sys.stdout.reconfigure(encoding="utf-8")
ROOT = r"D:\Hyomumoene\game\th75"
os.chdir(ROOT)
DRY = "--dry" in sys.argv
TODAY = "20261231"

# (原路径, 类别, 备注)
TRACKED = [
    ("gamedata.gd", "早期脚本", "0.0.8 前根目录脚本；无引用"),
    ("gamedata.gd.uid", "早期脚本", "上项的 uid 伴生"),
    ("stats.gd", "早期脚本", "根目录早期统计脚本；无引用"),
    ("stats.gd.uid", "早期脚本", "上项的 uid 伴生"),
    ("test1.gd", "试验场景", "手工试验脚本"),
    ("test1.gd.uid", "试验场景", "上项的 uid 伴生"),
    ("test.tscn", "试验场景", "手工试验场景（引 test1.gd、Players/Marisa）"),
    ("test-.tscn", "试验场景", "同上"),
    ("Players/Marisa", "试验场景", "0.0.8 时代自机试验角色（仅 test*.tscn 引用）"),
    ("workbench_mcp_server.gd", "过去实现", "工作台 MCP 原型；现役=addons/godot_ai_workbench"),
    ("workbench_mcp_server.gd.uid", "过去实现", "上项的 uid 伴生"),
    ("_long.gd", "探针残留", "长跑探针脚本（1104）"),
    ("_long.gd.uid", "探针残留", "上项的 uid 伴生"),
    ("_long.tscn", "探针残留", "长跑探针场景"),
    ("_patch16.py", "一次性补丁", "1021~1026 一次性补丁脚本"),
    ("_patch17.py", "一次性补丁", "同上"),
    ("_patch18.py", "一次性补丁", "同上"),
    ("_patch20.py", "一次性补丁", "同上"),
    ("_patch31.py", "一次性补丁", "同上"),
    ("_bt2.txt", "输出转储", "1101 输出转储 987KB"),
    ("_r.txt", "输出转储", "1031 输出转储"),
    ("bin", "来历不明", "PE 可执行（无扩展名 365KB·1031）——移入隔离、未删"),
    ("AI_热力图-RET-RETA_人类拟真度分析报告.md", "分析报告", "0930 分析文档"),
    ("godot-2d-rpg-main", "参考下载件", "Godot 2D RPG 参考工程（515 文件·无嵌套 project.godot）"),
    ("godot-copy-all-errors-5ab5055222311666b16982270e1fac051cdd17aa", "参考下载件", "参考插件下载件（export_presets.cfg 排除项仍写着它·无害）"),
    ("doc-fetch-resources", "参考下载件", "网页抓取素材"),
    ("GDScript/addons/YATI", "过去实现", "Tiled 导入插件副本（未启用；不在 res://addons）"),
    ("map", "过去实现", "Tiled 地图工具链（含 dialogic-main.zip 参考包）"),
    ("TH75_0.tiled-project", "过去实现", "Tiled 工程文件（随 map/）"),
    ("TH75_0.tiled-session", "过去实现", "Tiled 会话文件（随 map/）"),
    ("1blocks.tsx", "过去实现", "Tiled tileset（随 map/）"),
    ("item.tsx", "过去实现", "Tiled tileset（随 map/）"),
    ("_dis_bench.gd.uid", "uid 孤儿", "对应 .gd 已不存在"),
    ("_edmode.gd.uid", "uid 孤儿", "同上"),
    ("_ext_test.gd.uid", "uid 孤儿", "同上"),
    ("_fcmp.gd.uid", "uid 孤儿", "同上"),
    ("_pre_revert_arena.gd.uid", "uid 孤儿", "同上"),
    ("_pre_revert_bullet.gd.uid", "uid 孤儿", "同上"),
    ("_repcheck.gd.uid", "uid 孤儿", "同上"),
    ("_settime.gd.uid", "uid 孤儿", "同上"),
    ("_sh2.gd.uid", "uid 孤儿", "同上"),
    ("_tb2.gd.uid", "uid 孤儿", "同上"),
    ("_tb3.gd.uid", "uid 孤儿", "同上"),
    ("_tb4.gd.uid", "uid 孤儿", "同上"),
    ("_tb5.gd.uid", "uid 孤儿", "同上"),
    ("_tb6.gd.uid", "uid 孤儿", "同上"),
    ("_tb7.gd.uid", "uid 孤儿", "同上"),
]
UNTRACKED = [
    ("debug.log", "探针残留", "编辑器残留日志（1118）"),
    ("dist", "探针残留", "dist/export_probe=一次性导出验证产物 125MB（1130）"),
    ("probe", "探针残留", "content_fs 探针写目标（探针会再生成）"),
    ("chapter_03", "探针残留", "ch_scope 探针写目标残枝（1130）"),
    ("gameAssetBase/probe", "探针残留", "ch_scope 探针写目标（探针会再生成）"),
    ("gameAssetBase/chara/motion_track", "旧轨资产", "m190 退役的轨资产（MarisaA.thx）"),
    ("addons/thx_gamekit/data", "探针残留", "kit 迁子模块前的游离空文件 chapters.csv(+.import)"),
    ("Tools/battle_spell.py", "一次性脚本", "内核改写/探针脚本"),
    ("Tools/m120_chapter_host.py", "一次性脚本", "同上"),
    ("Tools/m120_entops.py", "一次性脚本", "同上"),
    ("Tools/m120_entops2.py", "一次性脚本", "同上"),
    ("Tools/m120_probe2.py", "一次性脚本", "同上"),
    ("Tools/m120_probe3.py", "一次性脚本", "同上"),
    ("Tools/m120_rename_probe.py", "一次性脚本", "同上"),
    ("Tools/m120_strip.py", "一次性脚本", "同上"),
    ("Tools/m120_strip2.py", "一次性脚本", "同上"),
    ("Tools/m120_wires.py", "一次性脚本", "同上"),
    ("Tools/m121_host_probe.py", "一次性脚本", "同上"),
    ("Tools/m121_kernel.py", "一次性脚本", "同上"),
    ("Tools/m122_cdf.py", "一次性脚本", "同上"),
    ("Tools/m123_multi.py", "一次性脚本", "同上"),
    ("Tools/m146_field_wires.py", "一次性脚本", "同上"),
    ("Tools/m147_wires.py", "一次性脚本", "同上"),
    ("Tools/rot_pend_wheels.py", "一次性脚本", "同上（旋转重复批补丁文本）"),
    ("Tools/spell3slot_ui.py", "一次性脚本", "同上"),
    ("Tools/spell_page.py", "一次性脚本", "同上"),
    ("Tools/splice_exec.py", "一次性脚本", "同上"),
]
RMDIRS = [("_sbtest", "空目录（已删除）", "1126 空目录")]
# 不动的（记录在 olds.md 末尾，便于日后复核）
KEEP = [
    ("reimu_bgswf.gd(+.uid) / themes.tscn / themes/images", "title_menu.gd:32/38/43 运行时装载（活代码）"),
    ("gameAssetBase/scripts/aa、demo1.script.json", "官方脚本目录；作者 1225 新作"),
    ("gameAssetBase/chara/motion/", "motion_panel 活跃运动池"),
    ("Tests/_shots/、Tests/_tmp/", "探针截图/沙箱写目标（会再生成）"),
    ("Tests/*.gd.uid", "已跟踪探针的 uid 伴生（应入库·非残留）"),
    ("projectdata/", "作者声明的本地产物目录"),
    ("addons/thxgamekit/music/", "作者音乐目录"),
]

def git(*a):
    r = subprocess.run(["git", *a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        raise RuntimeError("git %s → %s%s" % (" ".join(a), r.stdout.strip(), r.stderr.strip()))
    return r.stdout

rows = []
errors = []
os.makedirs("olds", exist_ok=True)
if not DRY:
    with open("olds/.gdignore", "w", encoding="utf-8", newline="\n") as f:
        f.write("")  # 空文件=Godot 跳过整目录
    with open("olds/.gitignore", "w", encoding="utf-8", newline="\n") as f:
        f.write("# olds/=隔离区：未跟踪的残留不再出现在 git status；已跟踪件（git mv 进来的）照常跟踪\n*\n!/.gitignore\n!/olds.md\n!/\.gdignore\n")

for rel, cat, note in TRACKED:
    dst = "olds/" + rel
    if not os.path.exists(rel):
        errors.append("缺源 " + rel); continue
    os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
    if not DRY:
        git("mv", rel, dst)
    rows.append((dst, rel, "跟踪·git mv", cat, note))
    print("git mv", rel, "→", dst)
for rel, cat, note in UNTRACKED:
    dst = "olds/" + rel
    if not os.path.exists(rel):
        errors.append("缺源 " + rel); continue
    os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
    if not DRY:
        shutil.move(rel, dst)
    rows.append((dst, rel, "未跟踪·移动", cat, note))
    print("move  ", rel, "→", dst)
for rel, cat, note in RMDIRS:
    if os.path.isdir(rel):
        if not os.listdir(rel):
            if not DRY:
                os.rmdir(rel)
            rows.append(("（已删除）", rel, "未跟踪·空目录", cat, note))
        else:
            errors.append("非空目录不删 " + rel)

lines = []
lines.append("# olds —— 隔离区（用途较少·过去实现·残留）")
lines.append("")
lines.append("作者 20261231 令：\"创建一个 olds 文件夹，把所有用途较少、过去实现、残留等，都隔离到 olds，在 olds 文件夹还应该有一个 olds.md，用于记录移动到这里的文件原来在哪\"。")
lines.append("")
lines.append("- 本目录含 `.gdignore`：Godot 整目录不导入、不解析（旧 .gd 留在工程树里会污染全局类缓存）。")
lines.append("- 内容根扫描（THXGameKit `ContentFS.RESOURCE_SKIP_DIRS`）跳过 `olds`。")
lines.append("- 本目录 `.gitignore`：未跟踪的残留不再出现在 git status；git mv 进来的已跟踪件照常跟踪。")
lines.append("- 以后每轮清理出的残留都按这里走：移入 olds/、在下表补一行（现路径 ← 原路径）。")
lines.append("- 移入日期：%s（m212）。要取回某文件=按「原路径」移回去。"
             % TODAY)
lines.append("")
lines.append("| 现在在 olds 里的路径 | 原来在哪 | 入库状态 | 类别 | 备注 |")
lines.append("|---|---|---|---|---|")
for dst, src, st, cat, note in rows:
    lines.append("| `%s` | `%s` | %s | %s | %s |" % (dst, src, st, cat, note))
lines.append("")
lines.append("## 核对后不动的（留档）")
lines.append("")
lines.append("| 路径 | 原因 |")
lines.append("|---|---|")
for p, why in KEEP:
    lines.append("| `%s` | %s |" % (p, why))
lines.append("")
if not DRY:
    with open("olds/olds.md", "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print("\n写入 olds/olds.md（%d 行）" % len(rows))
else:
    print("\n[dry] 共 %d 项" % len(rows))
if errors:
    print("\n".join(errors))
    sys.exit(1)
