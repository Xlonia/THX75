# -*- coding: utf-8 -*-
## m213b 提交说明逐条对码（收尾协议⑱）：标识符在暂存内容里逐条 grep——缺一条即退出 1
## 跑法：python m213b_commit_check.py kit|th75|th75c（th75c＝收尾验证记录提交）
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_AR = "addons/keshinozo/versus/battle_arena.gd"
CHECKS = {
	"kit": dict(repo=KIT, added=[
		# ① 范围表
		'"rotate_offset": [0.0, 3.1415927, 0.005]', '"alarm_shader_alpha": [0.0, 256.0, 1.0]', "sl.max_value = 256", "color_r/g/b=[0,256]",
		"范围一律以《数据类型一览.csv》", "特别要求",
		# ② 激光
		"预警期不透明度已含在 current_alpha_01()", "本行删除，不再另乘",
		# ③ 勾选框
		"func _attach_gate_check", "func _gate_check_unlocked", "func _gate_check_sync", 'row[2] == "expr" or row[2] == "expr_num" or row[2] == "gate"',
		"box.add_child(_attach_gate_check(w as LineEdit))", 'le.text = "1" if on else "0"', "is_equal_approx(v, 0.0) or is_equal_approx(v, 1.0)",
		"恒真(1)/恒假(0)", "已锁定：框里是概率数字或命题", "set_pressed_no_signal", "直接放在两个按钮的旁边而不新开一行",
	], absent=[
		(F_AR, "c.a *= bl.ev.alarm_shader_alpha"),
		(F_ED, "[-3.1415927, 3.1415927, 0.005]"), (F_ED, '"alarm_shader_alpha": [0.0, 1.0, 0.01]'), (F_ED, "sl.max_value = 255"),
	], count=[]),
	"th75": dict(repo=TH75, added=[
		"52c8231",
		"BE23", "BE24", "_gate_check_unlocked", "a24_alarm", "真实窗口范围 0~256",
		"三十二、m213b 批", "渲染图", "数据类型一览", "m213b_failtest", "m213b_regression", "m213b_diffcheck", "m213b_commit_check",
		"m213b_export_batches", "m213b_mtable", "m213b_dbcopy", "_mtable.txt",
	], absent=[], count=[]),
	"th75c": dict(repo=TH75, added=["收尾验证记录", "4f16c0f", "52c8231", "m213b_close_verify", "CLOSE_VERIFY_DONE ed_th75=True ed_kit=True ed_fresh=True", "KIT_OK", "EDT_OK", "ENT_OK", "FLOW_OK", "EXT_FAIL 4", "godot_ai_workbench", "推送后复跑", "浅克隆", "三仓=", "m213b 收尾验证汇总", "三十二、m213b 批", "过程失误补记第 11 条", "没覆盖到的四项", "d7bb1ccff33c", "1087 文件", "13 条全被抓"], absent=[], count=[]),
	"th75c2": dict(repo=TH75, added=["f14c7c0", "4f16c0f", "52c8231", "纯文档回填"], absent=[], count=[]),
	"th75c3": dict(repo=TH75, added=["kit_probe_wrapper", "_redirect_table", "PRIVATES_OVERRIDE", "_wrap_privates.csv", "mtime_all", "MTIME_AFTER", "mtime_touched=1", "m213b_privates_guard", "GUARD_CAUGHT", "GUARD_CLEAN", "m213b_guard_mut", "privates_redirect_removed", "RESTORED=True", "4d1cea286c8", "六之二", "thx_kernel_cfg.json", "_load_package", "import_csv_text", "8a2f69d8"], absent=[], count=[]),
	"th75c4": dict(repo=TH75, added=["d6b21d2", "f62c597", "52c8231", "mtime_touched=1", "纯文档回填"], absent=[], count=[]),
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
print("[%s] 撤除项 %d 条：仍在的 %d %s" % (key, len(cfg["absent"]), len(bad_abs), bad_abs))
bad = [f for f in files if f.endswith(".import")]
if bad:
	print("!! 暂存里有 .import 文件（永不提交）：", bad)
sys.exit(1 if (miss or bad or bad_abs) else 0)
