# -*- coding: utf-8 -*-
## m212 diff 体检：逐文件列出「被删除/被替换」的行（- 行）——每一条都必须是本批有意改动的原文；
## 多出来的一条都可能是编辑工具弹性空白匹配造成的缩进挪动（m211 list_dir 事故催生）
## 用法：python m212_diffcheck.py            （kit 侧＋th75 侧全部改动文件）
##       python m212_diffcheck.py <repo> <文件>…（指定仓库路径与其下文件）
import subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
KIT_FILES = [
    "addons/keshinozo/versus/battle_arena.gd",
    "addons/thx_gamekit/core/content_fs.gd",
    "addons/thx_gamekit/core/flow/bullet_ops.gd",
    "addons/thx_gamekit/core/flow/flow_graph.gd",
    "addons/thx_gamekit/core/flow/flow_script_store.gd",
    "addons/thx_gamekit/core/flow/flow_signature.gd",
    "addons/thx_gamekit/core/kit.gd",
    "addons/thx_gamekit/editor/danmaku_editor.gd",
    "addons/thx_gamekit/editor/ui_v2/flow_param_wizard.gd",
    "addons/thx_gamekit/editor/ui_v2/node_graph.gd",
    "docs/FLOW-SYNTAX.md",
]
TH75_FILES = ["Tests/flow_script_probe.gd", "Tests/flow_mount_probe.gd", "Tests/editor_closure_probe.gd"]
total = 0
if len(sys.argv) > 1:
    repos = [(sys.argv[1], sys.argv[2:])]
else:
    repos = [(KIT, KIT_FILES), (TH75, TH75_FILES)]
for repo, files in repos:
    for f in files:
        out = subprocess.run(["git", "-C", repo, "diff", "-U0", "--", f], capture_output=True).stdout.decode("utf-8", "replace")
        minus = [l for l in out.split("\n") if l.startswith("-") and not l.startswith("---")]
        plus = [l for l in out.split("\n") if l.startswith("+") and not l.startswith("+++")]
        total += len(minus)
        print("=== %s  (-%d / +%d)" % (f, len(minus), len(plus)))
        for l in minus:
            print("   " + l[:190].replace("\t", "·"))
print("被删行合计 %d" % total)
