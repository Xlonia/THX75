# -*- coding: utf-8 -*-
## m213b 失误测试注入器（收尾协议①）：把本批实现注坏 → 跑探针 → 断言被点名抓到 → 还原并校验哈希。
##   备份放工程外；探针串行；每组先跑未注入基线；注入后先 --check-only。
##   跑法：python m213b_failtest.py [--dry] [--only=M01,M05] [组名 ec/fmp]
import hashlib, io, os, re, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
BK = r"D:\Hyomumoene\game\_m213b_backup\mut"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TMP = os.path.join(TH75, "Tests", "_tmp")
os.makedirs(BK, exist_ok=True)
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_AR = "addons/keshinozo/versus/battle_arena.gd"
F_RT = "addons/thx_gamekit/core/danmaku/bullet_runtime.gd"
T = "\t"
N = "\n"
MUTS = [
	## —— 范围表（数据类型表更正）——
	dict(id="M01", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T + '"rotate_offset": [0.0, 3.1415927, 0.005],' + N,
		new=T + '"rotate_offset": [-3.1415927, 3.1415927, 0.005],' + N,
		desc="rotate_offset 滑块范围退回 AI 自定的 -π~π"),
	dict(id="M02", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T + '"alarm_shader_alpha": [0.0, 256.0, 1.0],' + N,
		new=T + '"alarm_shader_alpha": [0.0, 1.0, 0.01],' + N,
		desc="alarm_shader_alpha 滑块范围退回 0~1"),
	dict(id="M03", grp="ec", file=F_ED, marker="BE21", count=1,
		old="\t\tsl.max_value = 256 ## 【m213b】数据类型一览：color_r/g/b=[0,256]（上版 255）\n",
		new="\t\tsl.max_value = 255\n",
		desc="色板 RGB 上限退回 255"),
	## —— 命题槽小勾选框 ——
	dict(id="M04", grp="ec", file=F_ED, marker="BE18", count=1,
		old=T*3 + "if row[2] == \"gate\":" + N + T*4 + "box.add_child(_attach_gate_check(w as LineEdit))" + N,
		new=T*3 + "if false:" + N + T*4 + "box.add_child(_attach_gate_check(w as LineEdit))" + N,
		desc="命题槽旁不挂勾选框"),
	dict(id="M05", grp="ec", file=F_ED, marker="BE23", count=1,
		old=T + "var v := s.to_float()" + N + T + "return is_equal_approx(v, 0.0) or is_equal_approx(v, 1.0)" + N,
		new=T + "var v := s.to_float()" + N + T + "return true" + N,
		desc="勾选框锁定判据恒为可点（0.85/命题也能被勾选覆盖）"),
	dict(id="M06", grp="ec", file=F_ED, marker="BE23", count=1,
		old="\tif s == \"\":\n\t\treturn true\n\tif not s.is_valid_float():\n",
		new="\tif s == \"\":\n\t\treturn false\n\tif not s.is_valid_float():\n",
		desc="框空时勾选框被锁"),
	dict(id="M07", grp="ec", file=F_ED, marker="BE23", count=1,
		old="\t\tle.text = \"1\" if on else \"0\"\n\t\t_collect_form())\n",
		new="\t\tle.text = \"1\" if on else \"0\"\n\t\t_collect_form)\n",
		desc="勾选后只改输入框、不收集进事件"),
	dict(id="M08", grp="ec", file=F_ED, marker="BE23", count=1,
		old="\t\tle.text = \"1\" if on else \"0\"\n",
		new="\t\tle.text = \"0\" if on else \"1\"\n",
		desc="勾选写反（勾=0、取消=1）"),
	dict(id="M09", grp="ec", file=F_ED, marker="BE23", count=1,
		old=T + "cb.set_pressed_no_signal(ok and s.is_valid_float() and is_equal_approx(s.to_float(), 1.0))" + N,
		new=T + "cb.set_pressed_no_signal(ok)" + N,
		desc="勾选状态不随文本（填 0 也显示已勾）"),
	dict(id="M10", grp="ec", file=F_ED, marker="BE23", count=1,
		old="\tle.text_changed.connect(func(_s: String): _gate_check_sync(cb, le))\n",
		new="\tpass\n",
		desc="打字时不实时解锁/上锁"),
	## —— 激光预警透明度量纲 ——
	dict(id="M11", grp="ec", file=F_AR, marker="BE24", count=1,
		old=T*3 + "## alarm_shader_alpha（0~256 量纲），预警期恒全不透明且 alpha 被乘了两遍；本行删除，不再另乘" + N,
		new=T*3 + "## alarm_shader_alpha（0~256 量纲），预警期恒全不透明且 alpha 被乘了两遍；本行删除，不再另乘" + N + T*3 + "c.a *= bl.ev.alarm_shader_alpha" + N,
		desc="激光绘制又乘了一遍未换算的 alarm_shader_alpha（原缺陷复活）"),
	dict(id="M12", grp="ec", file=F_RT, marker="BE24", count=1,
		old="\t\ta *= asa_now / 256.0 ## 预警期不透明度（0~256 整数量纲——20261019 迁移）\n",
		new="\t\ta *= asa_now\n",
		desc="current_alpha_01 预警期漏换算（0~256 直接乘）"),
	dict(id="M13", grp="ec", file=F_RT, marker="BE24", count=1,
		old="\tif ev.tag == DanmakuEventData.TAG_LASER and t <= alarm_now:\n\t\ta *= asa_now / 256.0 ## 预警期不透明度（0~256 整数量纲——20261019 迁移）\n",
		new="\tif ev.tag == DanmakuEventData.TAG_LASER and t > alarm_now:\n\t\ta *= asa_now / 256.0 ## 预警期不透明度（0~256 整数量纲——20261019 迁移）\n",
		desc="预警期判定反了（预警后才变透明）"),
]
ONLY = set(re.findall(r"M\d+", " ".join(a for a in sys.argv[1:] if a.startswith("--only") or re.fullmatch(r"M\d+(,M\d+)*", a))))
PROBE = {"ec": ("editor_closure_probe", "EC_FAIL", 300)}
groups = [a for a in sys.argv[1:] if a in ("ec",)] or ["ec"]
DRY = "--dry" in sys.argv

def sha(b):
	return hashlib.sha256(b).hexdigest()[:16]

def run_probe(key):
	name, failw, to = PROBE[key]
	log = os.path.join(TMP, "m213b_mut_last_%s.log" % name)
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
	log = os.path.join(TMP, "m213b_mut_check.log")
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
	for m in [x for x in MUTS if (not ONLY or x["id"] in ONLY)]:
		path = os.path.join(KIT, m["file"].replace("/", os.sep))
		orig = io.open(path, "rb").read()
		crlf = b"\r\n" in orig
		txt = orig.decode("utf-8").replace("\r\n", "\n")
		n = txt.count(m["old"])
		rec = [m["id"], m["grp"], m["marker"]]
		if n != m["count"]:
			rec += ["ANCHOR_MISS(%d!=%d)" % (n, m["count"]), m["desc"]]
			results.append(rec); print(" | ".join(rec)); continue
		if DRY:
			rec += ["ANCHOR_OK", m["desc"]]; results.append(rec); print(" | ".join(rec)); continue
		io.open(os.path.join(BK, m["id"] + "_" + os.path.basename(path)), "wb").write(orig)
		mut = txt.replace(m["old"], m["new"])
		io.open(path, "wb").write((mut.replace("\n", "\r\n") if crlf else mut).encode("utf-8"))
		try:
			parses = inject_parses(m["file"])
			code, lines, secs = run_probe(m["grp"]) if parses else (-1, [], 0)
		finally:
			io.open(path, "wb").write(orig)
		restored = sha(io.open(path, "rb").read()) == sha(orig)
		failw = PROBE[m["grp"]][1]
		hit = [l for l in lines if failw in l and m["marker"] in l]
		scr = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
		verdict = "INJECT_SYNTAX_ERROR" if not parses else "CAUGHT" if hit else ("INCONCLUSIVE" if code == 124 else "CAUGHT_BY_CRASH" if scr else "MISSED")
		rec += [verdict, "exit=%d" % code, "%ds" % secs, "restored=%s" % ("OK" if restored else "BAD"), "fails=%d" % len([l for l in lines if failw in l]), m["desc"]]
		if not hit:
			rec.append("scr=%s" % (scr[0][:120] if scr else "none"))
		results.append(rec); print(" | ".join(rec)); sys.stdout.flush()
bad = [r for r in results if r[3] not in ("CAUGHT",) or "restored=OK" not in r[3:]]
print("MUT_DONE total=%d caught=%d bad=%d" % (len(results), len([r for r in results if r[3] == "CAUGHT"]), len(bad)))
for r in bad:
	print("  BAD:", " | ".join(r))
