# -*- coding: utf-8 -*-
## m213 失误测试注入器（收尾协议①）：逐条把本批的实现注坏 → 跑对应探针 → 断言被点名抓到 → 还原并校验哈希。
##   备份放工程外（D:\Hyomumoene\game\_m213_scratch\backup\mut）；探针一律串行；判定=日志里带点名编号的 FAIL 行。
##   跑法：python m213_failtest.py [--dry] [组名 fsp/fmp/ec…] [--only M01,M05 或 --only=M01,M05]（两种写法都认——首版只认等号写法，
##         "空格写法"被当成全量重跑；20270101 收尾时正好当作探针补硬后的完整重跑记录）
##   运行期间不得改它正在注回的 kit 文件、不得并行跑别的探针（协议⑪）。
##   【本批注意】"不弹窗"相关的注入一律不真调 OS.shell_open（那会在作者桌面弹窗）——注"拦下但不记账"与"绕过助手但自带 headless 判断"。
import hashlib, io, os, re, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
BK = r"D:\Hyomumoene\game\_m213_scratch\backup\mut"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TMP = os.path.join(TH75, "Tests", "_tmp")
os.makedirs(BK, exist_ok=True)
F_STORE = "addons/thx_gamekit/core/flow/flow_script_store.gd"
F_SIG = "addons/thx_gamekit/core/flow/flow_signature.gd"
F_ARENA = "addons/keshinozo/versus/battle_arena.gd"
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_NG = "addons/thx_gamekit/editor/ui_v2/node_graph.gd"
F_TM = "addons/thx_gamekit/editor/title_menu.gd"
D_SPELL = os.path.join(TH75, "gameAssetBase", "spell.csv")            ## 绝对路径＝th75 数据文件（不做解析检查）
D_TICKS = os.path.join(TH75, "gameAssetBase", "scripts", "spell_classical_s_tick.script.json")
T = "\t"
N = "\n"
MUTS = [
	## —— 内核（FSP）——
	dict(id="M01", grp="fsp", file=F_STORE, marker="FS19d", count=1,
		old='## 数据——在符卡上挂一份脚本，触发器节点=spelltick（每拍），操作节点=clean("", spellrange())。' + N,
		new='## 数据——在符卡上挂一份脚本，触发器节点=spelltick（每拍），操作节点=clean("", spellrange())。' + N + 'const SPELL_TICK_DEFAULT := "x"' + N,
		desc="内核又冒出 SPELL_TICK_DEFAULT 常量（缺省流程复活）"),
	dict(id="M02", grp="fsp", file=F_STORE, marker="FS19d", count=1,
		old='## 数据——在符卡上挂一份脚本，触发器节点=spelltick（每拍），操作节点=clean("", spellrange())。' + N,
		new='## 数据——在符卡上挂一份脚本，触发器节点=spelltick（每拍），操作节点=clean("", spellrange())。' + N + N + 'static func builtin_spell_tick_default() -> void:' + N + T + 'pass' + N,
		desc="内核又冒出 builtin_spell_tick_default 函数"),
	dict(id="M03", grp="fsp", file=F_SIG, marker="FS20a", count=1,
		old=T + 'return t != "" and t.is_valid_float()' + N,
		new=T + "return true" + N,
		desc="滑块锁定判据恒为解锁（公式也能被滑块覆盖）"),
	dict(id="M04", grp="fsp", file=F_SIG, marker="FS20a", count=1,
		old=T + 'return t != "" and t.is_valid_float()' + N,
		new=T + 'return true if t == "" else t.is_valid_float()' + N,
		desc="留空不上锁"),
	dict(id="M05", grp="fsp", file=F_SIG, marker="FS20b", count=1,
		old=T + "while dec < 6 and not is_equal_approx(probe, floorf(probe)):" + N,
		new=T + "while dec < 6 and false:" + N,
		desc="小数步长不推小数位（0.5 写回成 0）"),
	dict(id="M06", grp="fsp", file=F_SIG, marker="FS20b", count=1,
		old=T*2 + "return str(int(roundf(v)))" + N,
		new=T*2 + "return str(v)" + N,
		desc="整数步长写回带 .0（2→2.0）"),
	## —— 宿主与真实数据（FMP）——
	dict(id="M07", grp="fmp", file=F_ARENA, marker="I17f", count=1,
		old=T + 'if run.has("ms_idx"):' + N + T*2 + '_ms_fire_chara(ent, "spelltickc", {"idx": int(run["ms_idx"])})' + N,
		new=T + 'if run.has("ms_idx"):' + N + T*2 + '_ms_fire_chara(ent, "spelltickc", {"idx": int(run["ms_idx"])})' + N + T + 'if run.has("r"):' + N + T*2 + '_apply_clean(ent, float(run.get("r", 50.0)))' + N,
		desc="引擎又替数据兜底消弹（_ms_spell_tick 末尾按档位半径武装消弹域）"),
	dict(id="M08", grp="fmp", file=F_ARENA, marker="I17g", count=1,
		old=T + 'run0["steps_tick"] = sp0.steps_tick ## 【m213】每拍步骤只来自符卡数据（引擎不兜底——见 _ms_spell_tick）' + N,
		new=T + 'run0["steps_tick"] = sp0.steps_tick if sp0.steps_tick.size() > 0 else [{"op": "clean", "arg": "", "params": "inspellrange"}] ## 注入：古典兜底' + N,
		desc="挂载符卡时古典 clean|inspellrange 兜底复活（没写每拍步骤也消弹）"),
	dict(id="M09", grp="fmp", file=D_SPELL, marker="I17i", count=1,
		old="spell_classical_n," + '"[{',
		new="spell_classical_nx," + '"[{',
		desc="真实数据：符卡名被改（spell_classical_n 解析不到）"),
	dict(id="M10", grp="fmp", file=D_SPELL, marker="I17i", count=1,
		old=",,spell_classical_s_tick" + N,
		new="," + N,
		desc="真实数据：spell_classical_s 没挂 _tick 脚本（消弹丢失）"),
	dict(id="M11", grp="fmp", file=D_TICKS, marker="I17i", count=1,
		old='"value": "spellrange()"',
		new='"value": "radius(50)"',
		desc="真实数据：挂载脚本里的弹幕选择器不是 spellrange()"),
	## —— 编辑器（EC）——
	dict(id="M12", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T*3 + 'if not FlowSignature.slider_unlocked(str(q.get("value", ""))):' + N,
		new=T*3 + "if false:" + N,
		desc="节点图拖动条不理会锁定（空槽/公式槽也接管拖动）"),
	dict(id="M13", grp="ec", file=F_ED, marker="BE17e", count=1,
		old=T + "## 【m213】m212 的「缺省·符卡每拍（内置）」列表项已撤（作者：符卡消弹=在符卡上挂 spelltick→clean 脚本）" + N,
		new=T + "## 【m213】m212 的「缺省·符卡每拍（内置）」列表项已撤（作者：符卡消弹=在符卡上挂 spelltick→clean 脚本）" + N + T + '_ng_flow_pick.add_item("缺省·符卡每拍（内置）")' + N + T + '_ng_flow_pick.set_item_metadata(_ng_flow_pick.item_count - 1, "spell_tick_default")' + N,
		desc="脚本列表又列出「缺省·符卡每拍（内置）」"),
	dict(id="M14", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T*2 + "if PARAM_RANGES.has(key) and _widgets[key] is LineEdit:" + N,
		new=T*2 + "if false:" + N,
		desc="事件表单不给带上下限的字段挂滑块"),
	dict(id="M15", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T + "var ok := FlowSignature.slider_unlocked(le.text)" + N + T + "sl.editable = ok" + N,
		new=T + "var ok := FlowSignature.slider_unlocked(le.text)" + N + T + "sl.editable = true" + N,
		desc="表单滑块永不上锁（留空/公式时也能拖）"),
	dict(id="M16", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T*2 + "sl.set_value_no_signal(clampf(le.text.strip_edges().to_float(), sl.min_value, sl.max_value))" + N,
		new=T*2 + "sl.value = clampf(le.text.strip_edges().to_float(), sl.min_value, sl.max_value)" + N,
		desc="表单滑块定位时发信号（超范围数字 3 被改写成 1）"),
	dict(id="M17", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T*2 + "le.text = FlowSignature.slider_text(v, rg)" + N + T*2 + "_collect_form())" + N,
		new=T*2 + "le.text = FlowSignature.slider_text(v, rg))" + N,
		desc="表单滑块拖动只改输入框、不收集进事件"),
	dict(id="M18", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T + '"rotate_range": [0.0, 3.1415927, 0.005],' + N,
		new=T + '"rotate_range": [0.0, 6.2831853, 0.005],' + N,
		desc="rotate_range 滑块上限写成 2π（策划案：两侧之和合法最高 π）"),
	dict(id="M19", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T + '"alarm_shader_alpha": [0.0, 1.0, 0.01],' + N,
		new="",
		desc="范围表漏掉 alarm_shader_alpha"),
	dict(id="M20", grp="ec", file=F_NG, marker="BE19", count=1,
		old=T*2 + "hs.editable = FlowSignature.slider_unlocked(le.text)" + N,
		new=T*2 + "hs.editable = true" + N,
		desc="行内编辑器滑条空值不锁"),
	dict(id="M21", grp="ec", file=F_NG, marker="BE19", count=1,
		old=T*4 + "hs.editable = FlowSignature.slider_unlocked(le.text))" + N,
		new=T*4 + "pass)" + N,
		desc="行内编辑器打字时不实时解锁/上锁"),
	dict(id="M22", grp="ec", file=F_ED, marker="BE19", count=1,
		old=T*3 + "hs.editable = FlowSignature.slider_unlocked(e.text)" + N,
		new=T*3 + "hs.editable = true" + N,
		desc="检查器滑条空值不锁"),
	dict(id="M23", grp="ec", file=F_ED, marker="BE19", count=1,
		old=T*6 + "hs.editable = FlowSignature.slider_unlocked(e.text))" + N,
		new=T*6 + "pass)" + N,
		desc="检查器打字时不实时解锁/上锁"),
	dict(id="M24", grp="ec", file=F_ED, marker="BE20", count=1,
		old=T*2 + "_shell_open_blocked.append(target)" + N + T*2 + "return false" + N,
		new=T*2 + "return false" + N,
		desc="headless 下拦下了弹窗但不记账"),
	dict(id="M25", grp="ec", file=F_ED, marker="BE22", count=1,
		old=T + "_shell_open(ProjectSettings.globalize_path(path.get_base_dir()))" + N,
		new=T + 'if DisplayServer.get_name() != "headless":' + N + T*2 + "OS.shell_open(ProjectSettings.globalize_path(path.get_base_dir()))" + N,
		desc="导出后的自动开窗绕过统一出口（自带判断——行为对、出口散）"),
	dict(id="M26", grp="ec", file=F_ED, marker="BE22", count=1,
		old=T + "_shell_open(ProjectSettings.globalize_path(open_dir))) ## 【m213】headless 下不弹" + N,
		new=T + "OS.shell_open(ProjectSettings.globalize_path(open_dir))) ## 【m213】headless 下不弹" + N,
		desc="素材目录「浏览」按钮直调 OS.shell_open（headless 下照弹）"),
	dict(id="M27", grp="ec", file=F_ED, marker="BE22", count=1,
		old=T*3 + '_shell_open("https://docs.godotengine.org/zh-cn/4.5/tutorials/scripting/evaluating_expressions.html"))' + N,
		new=T*3 + 'OS.shell_open("https://docs.godotengine.org/zh-cn/4.5/tutorials/scripting/evaluating_expressions.html"))' + N,
		desc="文档链接直调 OS.shell_open"),
	dict(id="M28", grp="ec", file=F_TM, marker="BE22", count=1,
		old=T*4 + "_shell_open(ProjectSettings.globalize_path(path)))" + N,
		new=T*4 + "OS.shell_open(ProjectSettings.globalize_path(path)))" + N,
		desc="标题画面文档按钮直调 OS.shell_open"),
	dict(id="M29", grp="ec", file=F_TM, marker="BE22", count=1,
		old=T*2 + "_shell_open(ProjectSettings.globalize_path(open_dir)))" + N,
		new=T*2 + "OS.shell_open(ProjectSettings.globalize_path(open_dir)))" + N,
		desc="标题画面「浏览」按钮直调 OS.shell_open"),
	dict(id="M30", grp="ec", file=F_TM, marker="BE22", count=1,
		old=T + 'if DisplayServer.get_name() == "headless":' + N + T*2 + "return false" + N + T + "OS.shell_open(target)" + N,
		new=T + "OS.shell_open(target)" + N,
		desc="标题画面的弹窗出口没有 headless 守卫"),
	dict(id="M31", grp="ec", file=F_ED, marker="BE21", count=1,
		old=T + "sl.set_value_no_signal(t.strip_edges().to_float() if ok else 0.0)" + N,
		new=T + "sl.value = t.strip_edges().to_float() if ok else 0.0" + N,
		desc="色板通道框回车用带信号的赋值（公式被反覆盖成 0——原 bug 复活）"),
	dict(id="M32", grp="ec", file=F_ED, marker="BE21", count=1,
		old=T + "sl.editable = ok" + N + T + "sl.set_value_no_signal",
		new=T + "sl.editable = true" + N + T + "sl.set_value_no_signal",
		desc="色板通道框回车后滑块永不上锁"),
]
ONLY = set(re.findall(r"M\d+", " ".join(a for a in sys.argv[1:] if a.startswith("--only") or re.fullmatch(r"M\d+(,M\d+)*", a))))
PROBE = {"fsp": ("flow_script_probe", "FSP FAIL", 200), "fmp": ("flow_mount_probe", "FLOWMOUNT_FAIL", 240), "ec": ("editor_closure_probe", "EC_FAIL", 300)}
groups = [a for a in sys.argv[1:] if a in ("fsp", "fmp", "ec")] or ["fsp", "fmp", "ec"]
DRY = "--dry" in sys.argv

def sha(b):
	return hashlib.sha256(b).hexdigest()[:16]

def run_probe(key):
	name, failw, to = PROBE[key]
	log = os.path.join(TMP, "m213_mut_last_%s.log" % name)
	t0 = time.time()
	with io.open(log, "wb") as f:
		try:
			r = subprocess.run([EXE, "--headless", "--path", TH75.replace("\\", "/"), "res://Tests/%s.tscn" % name],
				stdout=f, stderr=subprocess.STDOUT, timeout=to)
			code = r.returncode
		except subprocess.TimeoutExpired:
			code = 124
	lines = io.open(log, "r", encoding="utf-8", errors="replace").read().split("\n")
	return code, lines, int(time.time() - t0)

def inject_parses(file):
	## 【协议㉓】注入后的文件必须自身可解析——语法错的注入=探针挂到超时，不算抓到。
	if not file.endswith(".gd"):
		return True
	log = os.path.join(TMP, "m213_mut_check.log")
	try:
		with io.open(log, "wb") as f:
			subprocess.run([EXE, "--headless", "--path", TH75.replace("\\", "/"), "--check-only", "--script",
				"res://addons/thxgamekit/kit/" + file], stdout=f, stderr=subprocess.STDOUT, timeout=150)
	except subprocess.TimeoutExpired:
		return False
	return not any("Parse Error" in l for l in io.open(log, "r", encoding="utf-8", errors="replace").read().split("\n"))

results = []
for g in groups:
	code0, lines0, secs0 = run_probe(g)
	failw0 = PROBE[g][1]
	base_bad = [l for l in lines0 if failw0 in l]
	print("BASE %s exit=%d %ds fails=%d %s" % (g, code0, secs0, len(base_bad), base_bad[0][:160] if base_bad else ""))
	sys.stdout.flush()
	if code0 != 0 or base_bad:
		results.append(["BASE_" + g, g, "-", "BASE_NOT_GREEN"])
		continue
	for m in [x for x in MUTS if x["grp"] == g and (not ONLY or x["id"] in ONLY)]:
		kit_file = m["file"]
		path = kit_file if os.path.isabs(kit_file) else os.path.join(KIT, kit_file.replace("/", os.sep))
		orig = io.open(path, "rb").read()
		crlf = b"\r\n" in orig
		txt = orig.decode("utf-8").replace("\r\n", "\n")
		old, new = m["old"], m["new"]
		n = txt.count(old)
		rec = [m["id"], m["grp"], m["marker"]]
		if n != m["count"]:
			rec += ["ANCHOR_MISS(%d!=%d)" % (n, m["count"]), m["desc"]]
			results.append(rec)
			print(" | ".join(rec))
			continue
		if DRY:
			rec += ["ANCHOR_OK", m["desc"]]
			results.append(rec)
			print(" | ".join(rec))
			continue
		io.open(os.path.join(BK, m["id"] + "_" + os.path.basename(path)), "wb").write(orig)
		mut = txt.replace(old, new)
		io.open(path, "wb").write((mut.replace("\n", "\r\n") if crlf else mut).encode("utf-8"))
		try:
			parses = inject_parses(kit_file if not os.path.isabs(kit_file) else "x.csv")
			if not parses:
				code, lines, secs = -1, [], 0
			else:
				code, lines, secs = run_probe(m["grp"])
		finally:
			io.open(path, "wb").write(orig)
		restored = sha(io.open(path, "rb").read()) == sha(orig)
		failw = PROBE[m["grp"]][1]
		hit = [l for l in lines if failw in l and m["marker"] in l]
		scr = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
		if not parses:
			verdict = "INJECT_SYNTAX_ERROR"
		elif hit:
			verdict = "CAUGHT"
		elif code == 124 or scr:
			verdict = "INCONCLUSIVE" if code == 124 else "CAUGHT_BY_CRASH"
		else:
			verdict = "MISSED"
		rec += [verdict, "exit=%d" % code, "%ds" % secs, "restored=%s" % ("OK" if restored else "BAD"),
			"fails=%d" % len([l for l in lines if failw in l]), m["desc"]]
		if not hit:
			rec.append("scr=%s" % (scr[0][:120] if scr else "none"))
		results.append(rec)
		print(" | ".join(rec))
		sys.stdout.flush()
bad = [r for r in results if r[3] not in ("CAUGHT",) or "restored=OK" not in r[3:]]
print("MUT_DONE total=%d caught=%d bad=%d" % (len(results), len([r for r in results if r[3] == "CAUGHT"]), len(bad)))
for r in bad:
	print("  BAD:", " | ".join(r))
