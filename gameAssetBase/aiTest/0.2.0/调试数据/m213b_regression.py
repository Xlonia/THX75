# -*- coding: utf-8 -*-
## m213 串行回归 21 项（收尾协议）：逐场景跑 th75 侧探针 → 判定行必须出现且零脚本错误 →
## gameAssetBase 全量 md5 前后对照（官方数据零变化）＋【m213b 收尾核对】修改时间快照（同内容回写也报）。日志：Tests/_tmp/m213b_regression.log
import hashlib, io, os, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
TH75 = r"D:\Hyomumoene\game\th75"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
OUT = os.path.join(TH75, "Tests", "_tmp", "m213b_regression.log")
ITEMS = [
	("EC", "editor_closure_probe", "EC_OK"),
	("FSP", "flow_script_probe", "FLOWSCRIPT_DONE fails=0"),
	("FMP", "flow_mount_probe", "FLOWMOUNT_DONE fails=0"),
	("FRT", "flow_runtime_probe", "FLOWRUNTIME_DONE fails=0"),
	("FC", "full_chain_probe", "FC_OK"),
	("A7", "chapter_preview_probe", "A7_PROBE_OK"),
	("M172", "m172_track_probe", "M172_PROBE_OK"),
	("CLIP", "clip_probe", "CLIP_OK"),
	("EDT", "wrap_editor_smoke", "EDT_OK"),
	("SPCLASS", "spell_classical_probe", "SPCLASS_OK"),
	("TEXID", "tex_identity_probe", "TEXID_DONE fails=0"),
	("CHAP", "chapter_probe", "CHAP_OK"),
	("CT", "char_trig_probe", "CT_OK"),
	("SMOKE", "smoke_test", "SMOKE_OK"),
	("AE", "authoring_e2e_probe", "AE_OK"),
	("KIT", "wrap_kit_smoke", "KIT_OK"),
	("ENT", "wrap_entity_smoke", "ENT_OK"),
	("EXT", "wrap_ext_smoke", "EXT_OK"),
	("tex_scan", "tex_scan_test", "[tex]"),
	("tex_state", "tex_state_test", "[B] ammos0 resolve=true"),
	("FRULE", "field_rules_probe", "FRULE_OK"),
]

def md5_all():
	root = os.path.join(TH75, "gameAssetBase")
	d = {}
	for dp, dns, fns in os.walk(root):
		for fn in fns:
			p = os.path.join(dp, fn)
			rel = os.path.relpath(p, root).replace("\\", "/")
			h = hashlib.md5()
			with io.open(p, "rb") as f:
				h.update(f.read())
			d[rel] = h.hexdigest()
	return d

def mtime_all():
	root = os.path.join(TH75, "gameAssetBase")
	d = {}
	for dp, dns, fns in os.walk(root):
		for fn in fns:
			p = os.path.join(dp, fn)
			rel = os.path.relpath(p, root).replace(os.sep, "/")
			d[rel] = os.stat(p).st_mtime_ns
	return d

lines = []
def say(s):
	print(s)
	lines.append(s)

m0 = md5_all()
mt0 = mtime_all()  ## 【m213b 收尾核对】修改时间快照：回归期间被重写的官方文件逐个报出（md5 守卫看不见同内容回写）
say("MD5_BEFORE files=%d" % len(m0))
npass = 0
for name, scene, marker in ITEMS:
	log = os.path.join(TH75, "Tests", "_tmp", "m213b_reg_%s.log" % name)
	t0 = time.time()
	with io.open(log, "wb") as f:
		try:
			r = subprocess.run([EXE, "--headless", "--path", TH75.replace("\\", "/"), "res://Tests/%s.tscn" % scene],
				stdout=f, stderr=subprocess.STDOUT, timeout=150)
			rc = r.returncode
		except subprocess.TimeoutExpired:
			rc = 124
	txt = io.open(log, "r", encoding="utf-8", errors="replace").read()
	L = txt.split("\n")
	hits = [l for l in L if marker in l]
	bad = [l for l in L if ("SCRIPT ERROR" in l or "Parse Error" in l or ("FAIL" in l and "FAIL=" not in l))]
	ok = rc == 0 and len(hits) > 0 and not bad
	if name == "tex_scan":
		ok = ok and len(hits) >= 3
	npass += 1 if ok else 0
	say("%-9s %s rc=%d %4ds bad=%d" % (name, "PASS " if ok else "FAIL ", rc, int(time.time() - t0), len(bad)))
	if not ok:
		for l in bad[:3]:
			say("    bad: " + l[:200])
		for l in L[-4:]:
			say("    tail: " + l[:200])
		sys.stdout.flush()
m1 = md5_all()
changed = [k for k in m0 if m1.get(k) != m0[k]] + [k for k in m1 if k not in m0]
agg = hashlib.md5()
for k in sorted(m1):
	agg.update((k + ":" + m1[k]).encode("utf-8"))
say("MD5_AFTER files=%d changed=%d aggregate=%s" % (len(m1), len(changed), agg.hexdigest()[:12]))
for k in changed[:20]:
	say("    changed: " + k)
mt1 = mtime_all()
touched = [k for k in mt0 if k in mt1 and mt1[k] != mt0[k]] + [k for k in mt1 if k not in mt0]
say("MTIME_AFTER touched=%d（回归期间被重写的官方文件——同内容回写也算；报告项，不参与判定）" % len(touched))
for k in touched[:20]:
	say("    touched: " + k)
say("REGRESSION_DONE items=%d pass=%d fail=%d md5_changed=%d mtime_touched=%d" % (len(ITEMS), npass, len(ITEMS) - npass, len(changed), len(touched)))
io.open(OUT, "w", encoding="utf-8").write("\n".join(lines) + "\n")
