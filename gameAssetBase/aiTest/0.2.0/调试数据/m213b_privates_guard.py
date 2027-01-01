# -*- coding: utf-8 -*-
## m213b 收尾核对：官方表「被重写」最小实验——md5 守卫看不见的同内容回写，用修改时间抓。
## 由来：回归 EDT 项（editor_smoke ③ 保存 public.thxe 后装载）经 _load_package→CharaDB.import_csv_text
##       重写真实 privates.csv；包装场景 Tests/kit_probe_wrapper.gd 原先只重定向了角色表。
## 跑法：python m213b_privates_guard.py EDT,KIT,ENT,EXT（缺省 EDT；这些是经包装场景跑的探针）
##       每项跑前后对 gameAssetBase 全量取 md5＋修改时间快照；privates.csv 被重写＝GUARD_CAUGHT（退出 1）。
## 日志：Tests/_tmp/m213b_guard_<项>.log；各次判定追加写 Tests/_tmp/m213b_guard_result.log
import hashlib, io, os, pathlib, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
TH75 = r"D:\Hyomumoene\game\th75"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TMP = os.path.join(TH75, "Tests", "_tmp")
ROOT = os.path.join(TH75, "gameAssetBase")
P75 = pathlib.Path(TH75).as_posix()
SCENES = {"EDT": "wrap_editor_smoke", "KIT": "wrap_kit_smoke", "ENT": "wrap_entity_smoke", "EXT": "wrap_ext_smoke"}
WATCH = ["privates.csv", "characters.csv", "enemy.csv", "thx_kernel_cfg.json"]
names = sys.argv[1].split(",") if len(sys.argv) > 1 else ["EDT"]
out = []

def say(s):
	print(s)
	sys.stdout.flush()
	out.append(s)

def snap():
	d = {}
	for dp, dns, fns in os.walk(ROOT):
		for fn in fns:
			p = os.path.join(dp, fn)
			rel = os.path.relpath(p, ROOT).replace(os.sep, "/").lower()
			with io.open(p, "rb") as f:
				h = hashlib.md5(f.read()).hexdigest()
			d[rel] = (h, os.stat(p).st_mtime_ns)
	return d

any_hit = False
for name in names:
	scene = SCENES[name]
	s0 = snap()
	log = os.path.join(TMP, "m213b_guard_%s.log" % name)
	t_start = time.time()
	with io.open(log, "wb") as f:
		try:
			rc = subprocess.run([EXE, "--headless", "--path", P75, "res://Tests/%s.tscn" % scene],
				stdout=f, stderr=subprocess.STDOUT, timeout=150).returncode
		except subprocess.TimeoutExpired:
			rc = 124
	s1 = snap()
	L = io.open(log, "r", encoding="utf-8", errors="replace").read().split("\n")
	bad = [l for l in L if "SCRIPT ERROR" in l or "Parse Error" in l or ("FAIL" in l and "FAIL=" not in l)]
	touched = sorted(k for k in s1 if k in s0 and s1[k][1] != s0[k][1])
	changed = sorted(k for k in s1 if k not in s0 or s1[k][0] != s0[k][0])
	missing = sorted(k for k in s0 if k not in s1)
	hit = [w for w in WATCH if w in touched or w in changed or w in missing]
	say("[%s %s] rc=%d %ds 脚本错误=%d  全目录 mtime 被重写=%d %s  md5 变化=%d %s  消失=%d" % (
		name, scene, rc, int(time.time() - t_start), len(bad), len(touched), touched[:10], len(changed), changed[:10], len(missing)))
	for l in bad[:3]:
		say("    bad: " + l[:200])
	for w in WATCH:
		state = "被重写" if w in touched else ("内容变化" if (w in changed or w in missing) else "未动")
		say("    %-20s %s" % (w, state))
	verdict = "GUARD_CAUGHT" if hit else "GUARD_CLEAN"
	if rc != 0 or bad:
		verdict = "INCONCLUSIVE"
	any_hit = any_hit or bool(hit)
	say("%s %s %s" % (name, verdict, hit))
io.open(os.path.join(TMP, "m213b_guard_result.log"), "a", encoding="utf-8").write(
	"--- %s\n" % time.strftime("%Y-%m-%d %H:%M:%S") + "\n".join(out) + "\n")
say("GUARD_DONE caught=%d" % (1 if any_hit else 0))
sys.exit(1 if any_hit else 0)
