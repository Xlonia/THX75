# -*- coding: utf-8 -*-
## m213 提交说明逐条对码（收尾协议⑱）：标识符检查表在暂存内容里逐条 grep——缺一条即退出 1
##   ADDED＝必须出现在暂存的新增行里；ABSENT＝必须不在最终文件里（撤除项）；COUNT＝某子串在最终文件里的出现次数
## 跑法：python m213_commit_check.py kit|th75|th75c（th75c＝收尾验证记录提交）
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
F_STORE = "addons/thx_gamekit/core/flow/flow_script_store.gd"
F_SIG = "addons/thx_gamekit/core/flow/flow_signature.gd"
F_ARENA = "addons/keshinozo/versus/battle_arena.gd"
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_NG = "addons/thx_gamekit/editor/ui_v2/node_graph.gd"
F_TM = "addons/thx_gamekit/editor/title_menu.gd"
F_DOC = "docs/FLOW-SYNTAX.md"
CHECKS = {
	"kit": dict(repo=KIT, added=[
		# ① 撤缺省
		"符卡消弹不设内核缺省流程", "run0[\"steps_tick\"] = sp0.steps_tick", "每拍步骤只来自符卡数据",
		"无符卡定义:", "不会消弹；请在符卡页定义它，并在每拍（spelltick）挂 clean", "var g := FlowScriptStore.read_graph(sname)",
		# ② 滑块与锁定
		"static func slider_unlocked", "static func slider_text", "is_valid_float()", '"%.*f" % [dec, v]',
		"const PARAM_RANGES", '"rate": [0.0, 1.0, 0.01]', '"pattern": [0.0, 1.0, 0.01]', '"rotate_range": [0.0, 3.1415927, 0.005]',
		'"rotate_offset": [-3.1415927, 3.1415927, 0.005]', '"alpha": [0.0, 256.0, 1.0]', '"hue": [-256.0, 256.0, 1.0]',
		'"saturation": [0.0, 256.0, 1.0]', '"alarm_shader_alpha": [0.0, 1.0, 0.01]',
		"func _attach_range_slider", "func _range_slider_sync", "set_value_no_signal", "滑块已锁定", "框里是纯数字时可拖动",
		"FlowSignature.slider_text", "FlowSignature.slider_unlocked", "L674", "L827",
		# ③ 不弹窗
		"var _shell_open_blocked", "func _shell_open(target: String) -> bool", 'DisplayServer.get_name() == "headless"',
		"_shell_open(ProjectSettings.globalize_path(path.get_base_dir()))", "_shell_open(ProjectSettings.globalize_path(open_dir)))",
		"docs.godotengine.org",
		# ④ 文档
		"五之三", "符卡数据在每拍触发器上挂 clean",
	], absent=[
		(F_STORE, "SPELL_TICK_DEFAULT"), (F_STORE, "builtin_spell_tick_default"), (F_STORE, "spell_tick_default_script"), (F_STORE, "spell_tick_default_nodes"),
		(F_ARENA, "SPELL_TICK_DEFAULT"), (F_ARENA, "_ms_spell_has_tick"), (F_ARENA, "_spell_tick_default"), (F_ARENA, "tick_default"),
		(F_ED, 'add_item("缺省·符卡每拍（内置）")'), (F_ED, "spell_tick_default_nodes"), (F_ED, "spell_tick_default_script"),
		(F_NG, "spell_tick_default"), (F_TM, "spell_tick_default"),
	], count=[
		(F_ED, "OS.shell_open(", 1), (F_TM, "OS.shell_open(", 1), (F_ED, "_shell_open(", 4, "ge"), (F_TM, "_shell_open(", 3, "ge"),
		(F_ED, "FlowSignature.slider_unlocked", 1, "ge"), (F_NG, "FlowSignature.slider_unlocked", 1, "ge"),
	]),
	"th75": dict(repo=TH75, added=[
		# ① 数据迁移
		",,spell_classical_tick", ",spell_classical_n_tick", ",spell_classical_s_tick", '"format": "thx_flow_v2"',
		# ② 子模块指针
		"bf075b5",
		# ③ 探针
		"FS20a", "FS20b", "slider_unlocked", "slider_text", "get_script_constant_map", "get_script_method_list",
		"I17f", "I17g", "I17i", "i17_tick", "i17_domain_ok", "BE17d", "BE17e", "BE18", "BE19", "BE20", "BE21", "BE22",
		"sl_locked0", "sl_lockedf", "_shell_open_blocked", "be20_root", "SPCLASS_OK",
		# ④⑤⑥ 文档与归档
		"三十一、m213 批", "裁定落实", "复核落实", "排期调整", "THXGameKit与THX75项目代码梗概",
		"m213_failtest", "m213_regression", "m213_diffcheck", "m213_spell_migrate", "m213_commit_check",
	], absent=[], count=[]),
	# th75 第二笔＝收尾验证记录：标识符全部取自该提交说明里的断言，在暂存内容（专案验证节＋全点清单验证行＋梗概＋日志）里逐条 grep
	"th75c": dict(repo=TH75, added=[
		"151 条被删行", "10 个改动脚本", "32 条全被抓", "21/21 全绿", "33fa044873ca", "1035 文件", "4132f126",
		"CLOSE_VERIFY_DONE", "godot_ai_workbench", "project.godot.standalone 在库", "三仓", "bf075b5", "08838a9",
		"KIT_OK", "EDT_OK", "ENT_OK", "FLOW_OK", "EXT_FAIL 4",
		"FLOWSCRIPT_DONE fails=0", "FLOWMOUNT_DONE fails=0", "FLOWRUNTIME_DONE fails=0", "EC_OK",
		"没覆盖到的", "value_changed", "xlonia_verses", "m213_close_verify", "m213_export_chat.py", "m213_dbcopy.py",
		"kit 36 条", "th75 38 条", "对话存档", "未入库",
	], absent=[], count=[]),
}
key = sys.argv[1] if len(sys.argv) > 1 else "kit"
repo, cfg = CHECKS[key]["repo"], CHECKS[key]
staged = subprocess.run(["git", "-C", repo, "diff", "--cached"], capture_output=True).stdout.decode("utf-8", "replace")
added = "\n".join(l[1:] for l in staged.split("\n") if l.startswith("+") and not l.startswith("+++"))
files = subprocess.run(["git", "-C", repo, "diff", "--cached", "--name-only"], capture_output=True).stdout.decode("utf-8", "replace").split()
miss = [i for i in cfg["added"] if i not in added]
print("[%s] 暂存文件 %d 个：%s" % (key, len(files), ", ".join(f.split("/")[-1] for f in files[:16]) + (" …" if len(files) > 16 else "")))
print("[%s] 标识符 %d 条：命中 %d 缺 %d %s" % (key, len(cfg["added"]), len(cfg["added"]) - len(miss), len(miss), miss))
bad_abs = []
for f, s in cfg["absent"]:
	txt = io.open(repo + "\\" + f.replace("/", "\\"), "r", encoding="utf-8", errors="replace").read()
	if s in txt:
		bad_abs.append("%s 仍含 %s" % (f.split("/")[-1], s))
bad_cnt = []
for f, s, n, *mode in cfg["count"]:
	txt = io.open(repo + "\\" + f.replace("/", "\\"), "r", encoding="utf-8", errors="replace").read()
	c = txt.count(s)
	ok = (c == n) if not mode else (c >= n)
	if not ok:
		bad_cnt.append("%s 里 %s 出现 %d 次（应为 %s%d）" % (f.split("/")[-1], s, c, "≥" if mode else "", n))
print("[%s] 撤除项 %d 条：仍在的 %d %s；计数项 %d 条：不符 %d %s" % (key, len(cfg["absent"]), len(bad_abs), bad_abs, len(cfg["count"]), len(bad_cnt), bad_cnt))
bad = [f for f in files if f.endswith(".import")]
if bad:
	print("!! 暂存里有 .import 文件（永不提交）：", bad)
sys.exit(1 if (miss or bad or bad_abs or bad_cnt) else 0)
