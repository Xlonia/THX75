# -*- coding: utf-8 -*-
## m211 失误测试注入器（收尾协议①）：逐条把本批的实现注坏 → 跑对应探针 → 断言被点名抓到 → 还原并校验哈希。
##   备份放工程外（D:\Hyomumoene\game\_m211_backup\mut）；探针一律串行；判定=日志里带点名编号的 FAIL 行。
##   跑法：python Tests/_tmp/m211_failtest.py [组名...]（组=fsp/fmp/ec；不带=全跑）
import hashlib, io, os, re, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
BK = r"D:\Hyomumoene\game\_m211_backup\mut"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TMP = os.path.join(TH75, "Tests", "_tmp")
os.makedirs(BK, exist_ok=True)
F_SIG = "addons/thx_gamekit/core/flow/flow_signature.gd"
F_GRAPH = "addons/thx_gamekit/core/flow/flow_graph.gd"
F_ENT = "addons/thx_gamekit/core/flow/entity_ops.gd"
F_ARENA = "addons/keshinozo/versus/battle_arena.gd"
F_EXPR = "addons/thx_gamekit/core/danmaku/danmaku_expr.gd"
F_STATE = "addons/thx_gamekit/core/flow/level_state.gd"
F_PRESET = "addons/thx_gamekit/core/flow/preset_triggers.gd"
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_WZ = "addons/thx_gamekit/editor/ui_v2/flow_param_wizard.gd"
F_CFS = "addons/thx_gamekit/core/content_fs.gd"
T = "\t"
MUTS = [
	dict(id="M01", grp="fsp", file=F_SIG, marker="FS18a", count=1,
		old='"name": "角色选择器", "type": "entity", "wizard": "selector", "hint": "对所有满足它的发射者清除弹幕',
		new='"name": "范围", "type": "string", "wizard": "selector", "hint": "对所有满足它的发射者清除弹幕',
		desc="clean 签名退回旧单形参（名=范围·文本型）"),
	dict(id="M02", grp="fmp", file=F_ARENA, marker="I16c", count=1,
		old=T*3 + "if pb.source_side == ent.side:" + "\n",
		new=T*3 + "if pb.source_side != ent.side:" + "\n",
		desc="clean 留空=敌对一方：阵营判断取反（清成自己一侧）"),
	dict(id="M03", grp="fmp", file=F_ARENA, marker="I16f", count=1,
		old=T + "return EntityOps.split_args(cp)" + "\n",
		new=T + "return [cp]" + "\n",
		desc="clean 文本路径不按顶层逗号拆两个形参"),
	dict(id="M04", grp="fmp", file=F_ARENA, marker="I16i", count=1,
		old='return s == "inspellrange" or s.contains("radius(")',
		new='return s.contains("radius(")',
		desc="旧写法判定漏掉 inspellrange"),
	dict(id="M05", grp="fmp", file=F_ARENA, marker="I16m", count=1,
		old=T + 'if not is_revolt and params.strip_edges() == "" and String(st.get("arg", "")).strip_edges() != "":',
		new=T + "if false:",
		desc="reflex 等选择器操作的弹幕选择器不再从 arg 回取"),
	dict(id="M06", grp="fmp", file=F_ARENA, marker="I16e", count=1,
		old=T*2 + "return seg" + "\n" + T + 'return ""' + "\n",
		new=T*2 + 'return ""' + "\n" + T + 'return ""' + "\n",
		desc="弹幕选择器的裸事件名不再识别"),
	dict(id="M07", grp="fsp", file=F_GRAPH, marker="FS18g", count=1,
		old=T*2 + 'kp["角色选择器"] = str(keep["范围"])',
		new=T*2 + "pass",
		desc="旧节点「范围」槽的值不迁移到角色选择器位"),
	dict(id="M08", grp="fsp", file=F_EXPR, marker="FS17a", count=1,
		old='s = re_rand.sub(s, "(randf())", true)',
		new='s = re_rand.sub(s, "(1.0-randf())", true)',
		desc="rand() 换回 (1.0-randf()) 取补实现"),
	dict(id="M09", grp="fsp", file=F_STATE, marker="FS18d", count=1,
		old='return mode == "versus" and not headless and opened_package == ""',
		new='return mode == "versus" and not headless',
		desc="历史记账不看「直接打开过包」标记"),
	dict(id="M10", grp="ec", file=F_ED, marker="BE16d", count=1,
		old='if path.to_lower().ends_with(".thxp") or path.to_lower().ends_with(".thxe"):',
		new="if true:",
		desc="打开包标记对任何文件都置（含 .thx 单文件）"),
	dict(id="M11", grp="ec", file=F_ED, marker="BE16a", count=1,
		old='out.append(["spell card", "符卡宣言背景（内置画面）"',
		new='out.append(["__no_such__", "符卡宣言背景（内置画面）"',
		desc="图像目录漏掉内置画面 spell card"),
	dict(id="M12", grp="ec", file=F_WZ, marker="BE16c", count=1,
		old='"group": str(e[2]) if e.size() > 2 else "可选取的项",',
		new='"group": "可选取的项",',
		desc="向导忽略外部目录自带的分组"),
	dict(id="M13", grp="ec", file=F_CFS, marker="BE16a", count=1,
		old='if not f.begins_with(".") and not RESOURCE_SKIP_DIRS.has(f.to_lower()) and not (rel_prefix == "" and top_skip.has(f.to_lower())):',
		new='if not f.begins_with(".") and not (rel_prefix == "" and top_skip.has(f.to_lower())):',
		desc="内容根列举不跳过引擎/工具目录（addons 等进图片目录）"),
	dict(id="M14", grp="ec", file=F_ED, marker="BE13", count=1,
		old=T + "sp.custom_minimum_size = Vector2(6, 0)" + "\n" + T + "parent.add_child(sp)" + "\n",
		new=T + "sp.custom_minimum_size = Vector2(6, 0)" + "\n",
		desc="工具条竖杠不挂到工具条（分组消失）"),
	dict(id="M15", grp="fsp", file=F_PRESET, marker="FS18e", count=2,
		old="条件含 rand() 等随机数时每个事件帧重新掷、重新比较，但仍只在由假变真的那一拍触发一次——要每拍掷一次决定做不做，把判断放进「当…时」/「循环」语块里",
		new="",
		desc="阈值触发器说明里去掉随机数上升沿一段"),
	dict(id="M16", grp="fsp", file=F_ENT, marker="FS18f", count=1,
		old='elif (ch == "," or ch == "，") and depth == 0:',
		new='elif (ch == "," or ch == "，"):',
		desc="形参拆分不看括号深度（括号内逗号也拆）"),
	dict(id="M17", grp="fmp", file=F_ARENA, marker="I16c", count=1,
		old=T + "var list: Array = BulletOps.select(owned, ent.position, sel)" + "\n",
		new=T + "var list: Array = owned.duplicate()" + "\n",
		desc="clean 忽略弹幕选择器（全清）"),
	dict(id="M18", grp="fmp", file=F_ARENA, marker="I16o", count=1,
		old=T*3 + 'cloc = String(st.get("arg", "")).strip_edges() ## 【m211】结构化路径的单形参落 arg（目标定位器此前被静默丢弃=敌侧随机）',
		new=T*3 + "pass",
		desc="revolt 的目标定位器不再从 arg 回取"),
	dict(id="M19", grp="fsp", file=F_SIG, marker="FS18k", count=1,
		old='"hint": "表内资源（pp=技力／spell=符卡）", "dflt": "", "choices": ["pp", "spell"]},',
		new='"hint": "表内资源", "dflt": ""},',
		desc="setloot 资源名称的下拉目录被拿掉（退回纯打字）"),
]
ONLY = set(re.findall(r"M\d+", " ".join(a for a in sys.argv[1:] if a.startswith("--only")))) ## --only M12,M19：只跑指定条目（仍先跑基线）
PROBE = {"fsp": ("flow_script_probe", "FSP FAIL", 200), "fmp": ("flow_mount_probe", "FLOWMOUNT_FAIL", 200), "ec": ("editor_closure_probe", "EC_FAIL", 280)}
groups = [a for a in sys.argv[1:] if a in ("fsp", "fmp", "ec")] or ["fsp", "fmp", "ec"]
DRY = "--dry" in sys.argv ## 只核对锚点唯一性（不注入不跑探针）

def sha(b):
	return hashlib.sha256(b).hexdigest()[:16]

def run_probe(key):
	name, failw, to = PROBE[key]
	log = os.path.join(TMP, "m211_mut_last_%s.log" % name)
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

results = []
for g in groups:
	## 基线：未注入时该探针必须全绿（否则本组的「抓到」不算数）
	code0, lines0, secs0 = run_probe(g)
	failw0 = PROBE[g][1]
	base_bad = [l for l in lines0 if failw0 in l]
	print("BASE %s exit=%d %ds fails=%d %s" % (g, code0, secs0, len(base_bad), base_bad[0][:160] if base_bad else ""))
	if code0 != 0 or base_bad:
		results.append(["BASE_" + g, g, "-", "BASE_NOT_GREEN"])
		continue
	for m in [x for x in MUTS if x["grp"] == g and (not ONLY or x["id"] in ONLY)]:
		path = os.path.join(KIT, m["file"].replace("/", os.sep))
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
			code, lines, secs = run_probe(m["grp"])
		finally:
			io.open(path, "wb").write(orig) ## 还原
		restored = sha(io.open(path, "rb").read()) == sha(orig)
		failw = PROBE[m["grp"]][1]
		hit = [l for l in lines if failw in l and m["marker"] in l]
		scr = [l for l in lines if "SCRIPT ERROR" in l or "Parse Error" in l]
		if hit:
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
bad = [r for r in results if "CAUGHT" not in r[3] or "restored=OK" not in r[3:]]
print("MUT_DONE total=%d caught=%d bad=%d" % (len(results), len([r for r in results if r[3] == "CAUGHT"]), len(bad)))
for r in bad:
	print("  BAD:", " | ".join(r))
