# -*- coding: utf-8 -*-
## m212 提交说明逐条对码（收尾协议⑱）：标识符检查表在暂存内容里逐条 grep——缺一条即退出 1
## 跑法：python m212_commit_check.py kit|th75|th75c（th75c＝收尾验证记录提交）
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
CHECKS = {
	"kit": (KIT, [
		# ① 符卡缺省每拍流程
		"tick_default", "_ms_spell_has_tick", "_spell_tick_default", "SPELL_TICK_DEFAULT", "builtin_spell_tick_default",
		"spell_tick_default_script", "spell_tick_default_nodes", "缺省·符卡每拍", "not _ms_spell_has_tick(sp0)", "not _ms_spell_has_tick(sp)",
		# ② 旧写法归一
		"_clean_legacy_dsel", "_dsel_run_radius", "_dsel_pure_radius", "_num_txt", "_clean_by_emitters", "_apply_clean", "inspellrange",
		# ③ 函数链小数
		"var depth := 0", 'if ch == "." and depth == 0:',
		# ④ 素材库向导
		"ASSET_KINDS", "asset_dir_effective", "asset_dirs_filter", "asset_dirs_tree", '"olds"',
		"ASSET_DIRS_KEY", "asset_dirs_cfg", "asset_dir_hidden", "asset_dir_set", "asset_dir_clear", "asset_dirs_dialog",
		"_open_asset_dirs_dialog", "_on_asset_dirs_changed", "文件夹显示…", "dirs_requested", "reload_ext", "文件夹…", "ext_src",
		"set_indeterminate", "CELL_MODE_CHECK", "tex_hidden",
		# ⑤ 弹幕选择器槽
		"_ng_slot_is_dsel", '"stype"', "for_dsel",
		# ⑥ 滑条
		'"range": [1, 3, 1]', "_range_of", "_slider_at", "_slider_move", "_slider_fmt", "_draw_slider_track", "_apply_param_value", "HSlider",
		# ⑦ 胶囊与追溯
		"_draw_capsule", "_draw_brackets", "_slot_typable", "_src_color", "_trace_at", "_jump_to", "_trace_menu_show", "_trace_menu", "_trace_ids", "追溯 →", "double_click",
		# ⑧ ⊚ 返回口
		"_draw_out_port", "_panel_bg", "C_TRIG_BG", "C_TSEL_BG", "C_CAPSULE_BG", '"prop": Color("c887ff")', '"tsel": Color("3bc5ff")',
		# ⑨ directc
		"_ct_directc_track", "_ct_directc", '"directc", "角色·运动方向directc"', '"directc", "运动方向directc"', "运动方向directc",
		# ⑩ 文档
		"五之三", "角色运动方向 directc", "素材库文件夹显示设置", "spellrange()",
	]),
	"th75": (TH75, [
		"FS19a", "FS19f", "I17a", "I17h", "BE17a", "BE17e", "三十、m212 批", "符卡缺省每拍流程", "收尾排期", "过程失误",
		"m212_failtest", "m212_regression", "m212_close_verify", "olds/*", "755b72b",
	]),
	# th75 第三笔＝收尾验证记录：标识符全部取自该提交说明里的断言，在暂存内容（专案验证节＋全点清单验证行＋两份日志）里逐条 grep
	"th75c": (TH75, [
		"没覆盖到的", "115 条被删行", "14 个改动文件", "32 条全被抓", "21/21 全绿", "6b3a284e3589", "1020 文件",
		"4132f126", "godot_ai_workbench", "project.godot.standalone", "三仓", "755b72b", "973fc61", "c561031",
		"验证（20270101 收尾", "KIT_OK", "EDT_OK", "ENT_OK", "FLOW_OK", "EXT_FAIL 4", "CLOSE_VERIFY_DONE",
		"FLOWSCRIPT_DONE fails=0", "FLOWMOUNT_DONE fails=0", "FLOWRUNTIME_DONE fails=0", "EC_OK", "m212_close_verify",
	]),
}
key = sys.argv[1] if len(sys.argv) > 1 else "kit"
repo, ids = CHECKS[key]
staged = subprocess.run(["git", "-C", repo, "diff", "--cached"], capture_output=True).stdout.decode("utf-8", "replace")
added = "\n".join(l[1:] for l in staged.split("\n") if l.startswith("+") and not l.startswith("+++"))
files = subprocess.run(["git", "-C", repo, "diff", "--cached", "--name-only"], capture_output=True).stdout.decode("utf-8", "replace").split()
miss = [i for i in ids if i not in added]
print("[%s] 暂存文件 %d 个：%s" % (key, len(files), ", ".join(f.split("/")[-1] for f in files[:14]) + (" …" if len(files) > 14 else "")))
print("[%s] 标识符 %d 条：命中 %d 缺 %d %s" % (key, len(ids), len(ids) - len(miss), len(miss), miss))
bad = [f for f in files if f.endswith(".import")]
if bad:
	print("!! 暂存里有 .import 文件（永不提交）：", bad)
sys.exit(1 if (miss or bad) else 0)
