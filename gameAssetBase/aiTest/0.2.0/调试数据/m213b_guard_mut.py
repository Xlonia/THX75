# -*- coding: utf-8 -*-
## m213b 收尾核对·失误测试：注掉包装场景里 privates.csv 的重定向 → 最小实验应判 GUARD_CAUGHT；还原后 GUARD_CLEAN。
## 范式（协议 11/14/21/23/27）：锚点从文件真实原文取、按文件备份到工程外、注入后先 --check-only、还原后校验 sha256。
## 跑法：python m213b_guard_mut.py   日志追加写 调试数据/m213b_guard_mut.log
import hashlib, io, os, pathlib, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf-8")
TH75 = r"D:\Hyomumoene\game\th75"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
ARCH = os.path.join(TH75, "gameAssetBase", "aiTest", "0.2.0", "调试数据")
TARGET = os.path.join(TH75, "Tests", "kit_probe_wrapper.gd")
BACKUP = r"D:\Hyomumoene\game\_m213b_backup\kit_probe_wrapper.gd.m213b_mut"
NEEDLE = "CharaDB.PRIVATES_OVERRIDE = _tmp_priv"
out = []

def say(s):
	print(s)
	sys.stdout.flush()
	out.append(s)

def sha(b):
	return hashlib.sha256(b).hexdigest()

def guard():
	g = subprocess.run([sys.executable, os.path.join(ARCH, "m213b_privates_guard.py"), "EDT"], capture_output=True)
	t = g.stdout.decode("utf-8", "replace")
	line = " | ".join(l for l in t.split("\n") if l.startswith("EDT "))
	return g.returncode, line, t

orig = io.open(TARGET, "rb").read()
h0 = sha(orig)
os.makedirs(os.path.dirname(BACKUP), exist_ok=True)
io.open(BACKUP, "wb").write(orig)
say("备份 %s sha=%s" % (BACKUP, h0[:12]))
verdict = "INCONCLUSIVE"
try:
	lines = orig.decode("utf-8").split("\n")
	idx = [i for i, l in enumerate(lines) if NEEDLE in l]
	assert len(idx) == 1, "锚点命中 %d 处：%s" % (len(idx), idx)
	i = idx[0]
	say("锚点行（文件真实原文）：%r" % lines[i])
	body = lines[i].rstrip("\r")
	tail = lines[i][len(body):]
	indent = body[:len(body) - len(body.lstrip("\t"))]
	lines[i] = indent + "pass ## 【m213b 注入】privates.csv 重定向断开" + tail
	io.open(TARGET, "wb").write("\n".join(lines).encode("utf-8"))
	plog = os.path.join(TH75, "Tests", "_tmp", "m213b_mut_parse_wrapper.log")
	with io.open(plog, "wb") as f:
		rc = subprocess.run([EXE, "--headless", "--path", pathlib.Path(TH75).as_posix(), "--check-only", "--script", "res://Tests/kit_probe_wrapper.gd"],
			stdout=f, stderr=subprocess.STDOUT, timeout=120).returncode
	ptxt = io.open(plog, "r", encoding="utf-8", errors="replace").read()
	pe = "Parse Error" in ptxt or "SCRIPT ERROR" in ptxt
	say("注入后 --check-only rc=%d 解析错=%s" % (rc, pe))
	if rc == 0 and not pe:
		grc, gline, gtxt = guard()
		say("    注入态 guard: " + gline)
		verdict = "CAUGHT" if (grc == 1 and "GUARD_CAUGHT" in gtxt) else ("MISSED" if grc == 0 else "INCONCLUSIVE")
	say("MUT privates_redirect_removed → %s" % verdict)
finally:
	io.open(TARGET, "wb").write(orig)
	ok = sha(io.open(TARGET, "rb").read()) == h0
	say("RESTORED=%s" % ok)
if ok:
	rc2, line2, _ = guard()
	say("还原态 guard: " + line2 + "  （应 GUARD_CLEAN）")
say("GUARD_MUT_DONE %s" % verdict)
io.open(os.path.join(ARCH, "m213b_guard_mut.log"), "a", encoding="utf-8").write(
	"--- %s\n" % time.strftime("%Y-%m-%d %H:%M:%S") + "\n".join(out) + "\n")
sys.exit(0 if verdict == "CAUGHT" else 1)
