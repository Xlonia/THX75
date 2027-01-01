# -*- coding: utf-8 -*-
## m213b 收尾验证（收尾协议⑧⑩⑦）：双侧编辑器模式验证 → 新克隆冒烟（工程树外）→ 推送后复跑四探针。
## 前置：kit 已提交推送、th75 已提交推送、独立副本已快进。结果汇总写 调试数据/m213b_close_verify.log
## 跑法：python Tests/_tmp/m213b_close_verify.py  （可选：--skip-clone 只做双侧验证与复跑）
import io, os, re, shutil, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TH75 = r"D:\Hyomumoene\game\th75"
KIT = r"D:\Hyomumoene\game\THXGameKit"
FRESH = r"D:\Hyomumoene\game\_m213b_kitfresh"
ARCH = os.path.join(TH75, "gameAssetBase", "aiTest", "0.2.0", "调试数据")
TMP = os.path.join(TH75, "Tests", "_tmp")
SKIP_CLONE = "--skip-clone" in sys.argv
out = []

def say(s):
	print(s)
	sys.stdout.flush()
	out.append(s)

def run(args, log, timeout):
	t0 = time.time()
	with io.open(log, "wb") as f:
		try:
			r = subprocess.run(args, stdout=f, stderr=subprocess.STDOUT, timeout=timeout)
			rc = r.returncode
		except subprocess.TimeoutExpired:
			rc = 124
	L = io.open(log, "r", encoding="utf-8", errors="replace").read().split("\n")
	return rc, L, int(time.time() - t0)

def head(repo):
	return subprocess.run(["git", "-C", repo, "rev-parse", "--short", "HEAD"], capture_output=True).stdout.decode().strip()

def editor_verify(path, tag, log):
	rc, L, secs = run([EXE, "--headless", "--editor", "--quit-after", "200", "--path", path], log, 300)
	scr = [l for l in L if ("SCRIPT ERROR" in l or "Parse Error" in l or "ConfigFile" in l and ("Error" in l or "error" in l))]
	err = [l for l in L if l.startswith("ERROR")]
	## ERROR 行本身不带来源：来源在其后最多 8 行内的第一个 "…gd:行号"（GDScript backtrace 首帧）——
	## 已知环境旧况=第三方插件 addons/godot_ai_workbench/plugin.gd:92 退出时清理运行探针自动加载（两个过期 UID）
	def src_of(i):
		for j in range(1, 9):
			if i + j < len(L) and ".gd:" in L[i + j]:
				return L[i + j].strip()
		return ""
	other = []
	for i, l in enumerate(L):
		if l.startswith("ERROR"):
			s = src_of(i)
			if "godot_ai_workbench" not in s:
				other.append(l[:120] + "  <= " + s[:80])
	ok = rc == 0 and not scr and not other
	say("[%s %s 编辑器模式 --quit-after 200] %s EXIT=%d  SCRIPT/Parse/ConfigFile 错误=%d  ERROR 行=%d（其中非 godot_ai_workbench/plugin.gd:92 的 %d） 行数=%d %ds" % (
		tag, head(path) if os.path.isdir(os.path.join(path, ".git")) else "?", "OK" if ok else "BAD", rc, len(scr), len(err), len(other), len(L), secs))
	for l in scr[:3]:
		say("    " + l[:200])
	for l in other[:3]:
		say("    " + l[:220])
	return ok

res = {}
res["th75_ed"] = editor_verify(TH75, "th75", os.path.join(TMP, "m213b_cv_th75_ed.log"))
res["kit_ed"] = editor_verify(KIT, "独立副本", os.path.join(TMP, "m213b_cv_kit_ed.log"))
if not SKIP_CLONE:
	if os.path.isdir(FRESH):
		shutil.rmtree(FRESH)
	## 网络 Connection reset / early EOF 是本机到 GitHub 的常态：整仓克隆两次 → 浅克隆两次 → 最后从本地独立副本克隆（同一提交·树内容一致）
	attempts = [("整仓", ["git", "clone", "-q", "https://github.com/Xlonia/THXGameKit.git", FRESH]),
		("整仓", ["git", "clone", "-q", "https://github.com/Xlonia/THXGameKit.git", FRESH]),
		("浅克隆 --depth 1", ["git", "clone", "-q", "--depth", "1", "https://github.com/Xlonia/THXGameKit.git", FRESH]),
		("浅克隆 --depth 1", ["git", "clone", "-q", "--depth", "1", "https://github.com/Xlonia/THXGameKit.git", FRESH]),
		("本地独立副本", ["git", "clone", "-q", KIT, FRESH])]
	rc = 128
	for attempt, (how, cmd) in enumerate(attempts):
		if os.path.isdir(FRESH):
			shutil.rmtree(FRESH, ignore_errors=True)
		rc, L, secs = run(cmd, os.path.join(TMP, "m213b_cv_clone.log"), 600)
		say("[新克隆] 第 %d 次（%s）rc=%d %ds%s" % (attempt + 1, how, rc, secs, "" if rc == 0 else "——" + (L[-1][:120] if L else "")))
		if rc == 0:
			break
		time.sleep(8)
	say("[新克隆] clone rc=%d head=%s（远端 origin/main 应=独立副本 HEAD）" % (rc, head(FRESH) if rc == 0 else "?"))
	try:
		shutil.copy2(os.path.join(KIT, "project.godot"), os.path.join(FRESH, "project.godot"))
		shutil.copytree(os.path.join(KIT, "gameAssetBase"), os.path.join(FRESH, "gameAssetBase"), dirs_exist_ok=True)
		res["fresh_ed"] = editor_verify(FRESH, "kit 新克隆", os.path.join(TMP, "m213b_cv_fresh_ed.log"))
		for name, marker in [("kit_smoke", "KIT_OK"), ("editor_smoke", "EDT_OK"), ("entity_smoke", "ENT_OK"), ("ext_smoke", "EXT"), ("flow_probe", "FLOW_")]:
			rc, L, secs = run([EXE, "--headless", "--path", FRESH, "res://Tests/%s.tscn" % name], os.path.join(TMP, "m213b_cv_fresh_%s.log" % name), 300)
			m = [l.strip() for l in L if marker in l]
			passn = len([l for l in L if l.strip().startswith("PASS")])
			failn = len([l for l in L if l.strip().startswith("FAIL")])
			say("[新克隆 %s] rc=%d PASS=%d FAIL=%d %ds  %s" % (name, rc, passn, failn, secs, " | ".join(m)[:120]))
			if name == "ext_smoke" and failn:
				say("    PASS/FAIL 明细: " + " | ".join(l.strip()[:60] for l in L if l.strip().startswith(("PASS", "FAIL")))[:900])
	except Exception as e: ## 克隆/拷贝失败不吞掉后面的复跑
		say("[新克隆] 后续步骤异常：%r" % (e,))
for name, marker in [("flow_script_probe", "FLOWSCRIPT_DONE fails=0"), ("flow_mount_probe", "FLOWMOUNT_DONE fails=0"),
		("flow_runtime_probe", "FLOWRUNTIME_DONE fails=0"), ("editor_closure_probe", "EC_OK")]:
	rc, L, secs = run([EXE, "--headless", "--path", TH75, "res://Tests/%s.tscn" % name], os.path.join(TMP, "m213b_cv_post_%s.log" % name), 300)
	hit = any(marker in l for l in L)
	say("[推送后复跑 %s] EXIT=%d  %s" % (name, rc, marker if hit else "（未见到判定行）"))
say("三仓=%s kit=%s th75=%s 独立副本=%s" % ("", head(os.path.join(TH75, "addons", "thxgamekit", "kit")), head(TH75), head(KIT)))
say("CLOSE_VERIFY_DONE ed_th75=%s ed_kit=%s%s" % (res["th75_ed"], res["kit_ed"], "" if SKIP_CLONE else " ed_fresh=%s" % res.get("fresh_ed")))
io.open(os.path.join(ARCH, "m213b_close_verify.log"), "w", encoding="utf-8").write(
	"m213b 收尾验证汇总（由脚本从日志提取；退出码为运行时记录）\n" + "\n".join(out) + "\n")
