# -*- coding: utf-8 -*-
## m211 diff 体检：逐文件列出「被删除/被替换」的行（- 行）——每一条都必须是本批有意改动的原文；
## 多出来的一条都可能是编辑工具弹性空白匹配造成的缩进挪动
import subprocess, sys, os
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
files = sys.argv[1:] or [
    "addons/thx_gamekit/core/content_fs.gd",
    "addons/thx_gamekit/core/flow/entity_ops.gd",
    "addons/thx_gamekit/core/flow/flow_graph.gd",
    "addons/thx_gamekit/core/flow/flow_signature.gd",
    "addons/thx_gamekit/editor/ui_v2/flow_param_wizard.gd",
    "addons/thx_gamekit/editor/danmaku_editor.gd",
    "addons/keshinozo/game_globals.gd",
    "addons/keshinozo/versus/battle_arena.gd",
    "addons/thx_gamekit/core/danmaku/danmaku_expr.gd",
    "addons/thx_gamekit/core/flow/level_state.gd",
    "addons/thx_gamekit/core/flow/preset_triggers.gd",
    "docs/FLOW-SYNTAX.md",
]
for f in files:
    out = subprocess.run(["git", "-C", KIT, "diff", "-U0", "--", f], capture_output=True).stdout.decode("utf-8", "replace")
    minus = [l for l in out.split("\n") if l.startswith("-") and not l.startswith("---")]
    plus = [l for l in out.split("\n") if l.startswith("+") and not l.startswith("+++")]
    print("=== %s  (-%d / +%d)" % (f, len(minus), len(plus)))
    for l in minus:
        print("   " + l[:170].replace("\t", "·"))
