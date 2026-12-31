# -*- coding: utf-8 -*-
## m212 失误测试注入器（收尾协议①）：逐条把本批的实现注坏 → 跑对应探针 → 断言被点名抓到 → 还原并校验哈希。
##   备份放工程外（D:\Hyomumoene\game\_m212_backup\mut）；探针一律串行；判定=日志里带点名编号的 FAIL 行。
##   跑法：python m212_failtest.py [--dry] [组名 fsp/fmp/ec…] [--only M01,M05]
##   运行期间不得改它正在注回的 kit 文件、不得并行跑别的探针（协议⑪）。
import hashlib, io, os, re, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
BK = r"D:\Hyomumoene\game\_m212_backup\mut"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TMP = os.path.join(TH75, "Tests", "_tmp")
os.makedirs(BK, exist_ok=True)
F_CFS = "addons/thx_gamekit/core/content_fs.gd"
F_KIT = "addons/thx_gamekit/core/kit.gd"
F_BOPS = "addons/thx_gamekit/core/flow/bullet_ops.gd"
F_GRAPH = "addons/thx_gamekit/core/flow/flow_graph.gd"
F_STORE = "addons/thx_gamekit/core/flow/flow_script_store.gd"
F_SIG = "addons/thx_gamekit/core/flow/flow_signature.gd"
F_ARENA = "addons/keshinozo/versus/battle_arena.gd"
F_ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
F_NG = "addons/thx_gamekit/editor/ui_v2/node_graph.gd"
F_WZ = "addons/thx_gamekit/editor/ui_v2/flow_param_wizard.gd"
F_AD = "addons/thx_gamekit/editor/ui_v2/asset_dirs_dialog.gd"
T = "\t"
N = "\n"
MUTS = [
	## —— 内核纯函数/目录（FSP）——
	dict(id="M01", grp="fsp", file=F_CFS, marker="FS19e", count=1,
		old=T*3 + "shown = bool((kd as Dictionary)[cur])" + N,
		new=T*3 + "pass" + N,
		desc="文件夹显示设置：路径上祖先的设置不再生效（只剩根的设置）"),
	dict(id="M02", grp="fsp", file=F_CFS, marker="FS19e", count=1,
		old=T*2 + "if bool(memo[d]):" + N,
		new=T*2 + "if true:" + N,
		desc="素材清单不按文件夹显示设置过滤（隐藏的照列）"),
	dict(id="M03", grp="fsp", file=F_CFS, marker="FS19f", count=1,
		old=T + '"olds"] ##',
		new=T + '"olds_x"] ##',
		desc="内容根扫描跳过表漏掉 olds/"),
	dict(id="M04", grp="fsp", file=F_BOPS, marker="FS19b", count=1,
		old=T*2 + 'if ch == "." and depth == 0:' + N,
		new=T*2 + 'if ch == ".":' + N,
		desc="弹幕选择器函数链又按所有点拆段（带小数半径被拆坏）"),
	dict(id="M05", grp="fsp", file=F_STORE, marker="FS19d", count=1,
		old='[{"op": "clean", "args": ["", "spellrange()"]}]',
		new='[{"op": "clean", "args": ["", "radius(50)"]}]',
		desc="内置缺省符卡每拍流程写死 radius(50)（不再是符卡登记范围）"),
	dict(id="M06", grp="fsp", file=F_GRAPH, marker="FS19a", count=1,
		old='["pp", "技力"], ["directc", "运动方向directc"]]',
		new='["pp", "技力"]]',
		desc="取参目录漏掉 directc"), ## 注：首版 new 漏了一个闭括号=语法错（不算数·首跑 INCONCLUSIVE），修正后 --only M06 复跑
	dict(id="M07", grp="fsp", file=F_GRAPH, marker="FS19a", count=1,
		old='["pp", "角色·技力"], ["directc", "角色·运动方向directc"],',
		new='["pp", "角色·技力"],',
		desc="查询目录漏掉 directc"),
	dict(id="M08", grp="fsp", file=F_SIG, marker="FS19c", count=1,
		old='"opt": true, "range": [1, 3, 1]},',
		new='"opt": true},',
		desc="setspell 序号不再声明取值范围（无拖动条）"),
	dict(id="M09", grp="fsp", file=F_GRAPH, marker="FS19c", count=1,
		old=T*2 + 'sd["range"] = spec["range"]' + N,
		new=T*2 + "pass" + N,
		desc="取值范围不透传到槽（签名有、槽里没有）"),
	## —— 宿主（FMP）——
	dict(id="M10", grp="fmp", file=F_ARENA, marker="I17c", count=1,
		old=T + "if side_only and _dsel_pure_radius(dsel):" + N,
		new=T + "if false:" + N,
		desc="纯范围 clean 不再武装持续消弹域（全走一次性）"),
	dict(id="M11", grp="fmp", file=F_ARENA, marker="I17a", count=1,
		old=T*2 + 'return "radius(%s)" % str(_kv(s)["范围"]).strip_edges()' + N,
		new=T*2 + 'return "spellrange()"' + N,
		desc="旧写法 范围=N 不归一成 radius(N)"),
	dict(id="M12", grp="fmp", file=F_ARENA, marker="I17b", count=1,
		old=T + 'var cr := float(svgd.get("r", float(run.get("r", 50.0))))' + N,
		new=T + 'var cr := float(run.get("r", 50.0))' + N,
		desc="符卡登记范围不看 svgresign 注册的半径（只看档位半径）"),
	dict(id="M13", grp="fmp", file=F_ARENA, marker="I17g", count=1,
		old=T + "if sp0.steps_tick.is_empty() and not _ms_spell_has_tick(sp0):" + N,
		new=T + "if sp0.steps_tick.is_empty():" + N,
		desc="挂了 spelltick 脚本的符卡仍叠加缺省每拍流程"),
	dict(id="M14", grp="fmp", file=F_ARENA, marker="I17f", count=1,
		old=T + 'if bool(run.get("tick_default", false)):' + N,
		new=T + "if false:" + N,
		desc="缺省每拍流程不执行（tick_default 形同虚设）"),
	dict(id="M15", grp="fmp", file=F_ARENA, marker="I17h", count=1,
		old="posmod(int(floor((deg + 11.25) / 22.5)), 16)",
		new="posmod(int(floor(deg / 22.5)), 16)",
		desc="directc 分份起点漏掉 -11.25° 偏移（第 0 份边界错位）"),
	dict(id="M16", grp="fmp", file=F_ARENA, marker="I17h", count=1,
		old=T*2 + '"directc": _ct_directc(e), ## 【m212】运动方向（见 _ct_directc_track；从未移动=-1）' + N,
		new="",
		desc="实体命题语境不带 directc"),
	dict(id="M17", grp="fmp", file=F_ARENA, marker="I17h", count=1,
		old='"y", "damage", "uid", "directc"]) ## 【m212】',
		new='"y", "damage", "uid"]) ## 【m212】',
		desc="角色命题编译的变量表漏掉 directc"),
	dict(id="M18", grp="fmp", file=F_ARENA, marker="I17b", count=1,
		old=T + 'if is_equal_approx(v, floorf(v)) and absf(v) < 1.0e15:' + N + T*2 + "return str(int(v))" + N,
		new=T + 'if is_equal_approx(v, floorf(v)) and absf(v) < 1.0e15:' + N + T*2 + "return str(v)" + N,
		desc="整数半径文本带 .0（radius(150.0)）"), ## 注：前两版都注在了不被测试值经过的分支上（整数关掉后通用分支照样得 "80"／通用分支只对小数生效）＝无效注入·MISSED 不算数；第三版注整数分支的 return 后 --only 复跑
	## —— 编辑器（EC）——
	dict(id="M19", grp="ec", file=F_ED, marker="BE17b", count=1,
		old=T + "if not tex_hidden:" + N,
		new=T + "if true:" + N,
		desc="素材库纹理列表不理会文件夹显示设置"),
	dict(id="M20", grp="ec", file=F_ED, marker="BE17b", count=1,
		old='ContentFS.asset_dirs_filter(icfg, "images", ContentFS.list_resource_files(ContentFS.IMAGE_EXTS))',
		new="ContentFS.list_resource_files(ContentFS.IMAGE_EXTS)",
		desc="图像数据源向导目录不按文件夹显示设置过滤"),
	dict(id="M21", grp="ec", file=F_ED, marker="BE17c", count=1,
		old=T*2 + 'return str(p["stype"]) == "danmaku_sel"' + N,
		new=T*2 + "return true" + N,
		desc="所有槽都当成弹幕选择器（事件名槽目录也打头 spellrange()）"),
	dict(id="M22", grp="ec", file=F_ED, marker="BE17e", count=1,
		old=T + "if not FlowScriptStore.exists(FlowScriptStore.SPELL_TICK_DEFAULT):" + N,
		new=T + "if false:" + N,
		desc="脚本列表不列「缺省·符卡每拍（内置）」"),
	dict(id="M23", grp="ec", file=F_ED, marker="BE17e", count=1,
		old=T*2 + "nodes = FlowScriptStore.spell_tick_default_nodes() ##",
		new=T*2 + "nodes = [] ##",
		desc="打开「缺省·符卡每拍」载入空图"),
	dict(id="M24", grp="ec", file=F_ED, marker="BE17c", count=1,
		old='_ng_dyn_items(src_key, src_key == "events" and _ng_slot_is_dsel(n, pi))',
		new="_ng_dyn_items(src_key, false)",
		desc="弹幕选择器槽的目录不打头 spellrange()"),
	dict(id="M25", grp="ec", file=F_KIT, marker="BE17a", count=1,
		old=T*2 + "scenario_cfg.erase(ASSET_DIRS_KEY)" + N,
		new=T*2 + "scenario_cfg[ASSET_DIRS_KEY] = ad" + N,
		desc="清掉设置后留空壳键 asset_dirs"),
	dict(id="M26", grp="ec", file=F_AD, marker="BE17b", count=1,
		old=T*2 + "_build_branch(k, it)" + N,
		new=T*2 + "pass" + N,
		desc="目录树不递归（只列顶层文件夹）"),
	dict(id="M27", grp="ec", file=F_WZ, marker="BE17c", count=1,
		old=T*2 + "db.pressed.connect(func(): dirs_requested.emit(ext_src))" + N,
		new=T*2 + "db.pressed.connect(func(): pass)" + N,
		desc="向导「文件夹…」按钮不接通素材库向导"),
	dict(id="M28", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T + 'return t.trim_suffix(".")' + N,
		new=T + 'return t + "0"' + N,
		desc="拖动条写回的数字多带一个 0（2.5→2.50）"), ## 注：首版 new 把 var 行改成 return=后面用到 t 未声明（语法错·INCONCLUSIVE），改为注 return 行后 --only 复跑
	dict(id="M29", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T + 'q["value"] = _slider_fmt(v, rg)' + N,
		new=T + "pass" + N,
		desc="拖动条拖动不写回槽值"),
	dict(id="M30", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T*2 + 'if str(q.get("from", "")) != "" and _param_slot_rect(hitn, pi).has_point(p):' + N,
		new=T*2 + "if false:" + N,
		desc="双击接了线的槽不追溯来源"),
	dict(id="M31", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T*4 + "_jump_to(tgts[0])" + N,
		new=T*4 + "pass" + N,
		desc="双击返回口不跳到它接到的节点"),
	dict(id="M32", grp="ec", file=F_NG, marker="BE17d", count=1,
		old=T*4 + "_trace_menu_show(tgts)" + N,
		new=T*4 + "_jump_to(tgts[0])" + N,
		desc="返回口接到多个节点时不弹菜单（直接跳第一个）"),
]
ONLY = set(re.findall(r"M\d+", " ".join(a for a in sys.argv[1:] if a.startswith("--only"))))
PROBE = {"fsp": ("flow_script_probe", "FSP FAIL", 200), "fmp": ("flow_mount_probe", "FLOWMOUNT_FAIL", 240), "ec": ("editor_closure_probe", "EC_FAIL", 300)}
groups = [a for a in sys.argv[1:] if a in ("fsp", "fmp", "ec")] or ["fsp", "fmp", "ec"]
DRY = "--dry" in sys.argv

def sha(b):
	return hashlib.sha256(b).hexdigest()[:16]

def run_probe(key):
	name, failw, to = PROBE[key]
	log = os.path.join(TMP, "m212_mut_last_%s.log" % name)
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
	## --check-only 下 autoload 不在会报 Identifier not found 假警报，只认 Parse Error 行。
	if not file.endswith(".gd"):
		return True
	log = os.path.join(TMP, "m212_mut_check.log")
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
			parses = inject_parses(m["file"])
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
