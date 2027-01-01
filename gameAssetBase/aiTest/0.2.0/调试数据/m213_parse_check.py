# -*- coding: utf-8 -*-
## m213 解析检查：全部改动脚本 --check-only --script（只认 Parse Error；autoload 不在导致的 Identifier not found 是假警报）
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
TH75 = "D:/Hyomumoene/game/th75"
FILES = [
	"res://addons/thxgamekit/kit/addons/keshinozo/versus/battle_arena.gd",
	"res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/flow_script_store.gd",
	"res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/flow_signature.gd",
	"res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd",
	"res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd",
	"res://addons/thxgamekit/kit/addons/thx_gamekit/editor/title_menu.gd",
	"res://Tests/flow_script_probe.gd",
	"res://Tests/flow_mount_probe.gd",
	"res://Tests/editor_closure_probe.gd",
	"res://Tests/spell_classical_probe.gd",
]
bad = 0
for f in FILES:
	r = subprocess.run([EXE, "--headless", "--path", TH75, "--check-only", "--script", f], capture_output=True, timeout=200)
	out = (r.stdout + r.stderr).decode("utf-8", "replace")
	pe = [l for l in out.split("\n") if "Parse Error" in l]
	print("%s %s  Parse Error=%d" % ("OK  " if not pe else "BAD ", f.split("/")[-1], len(pe)))
	for l in pe[:3]:
		print("     " + l[:220])
	bad += len(pe)
print("PARSE_CHECK_DONE files=%d bad=%d" % (len(FILES), bad))
sys.exit(1 if bad else 0)
