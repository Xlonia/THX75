# -*- coding: utf-8 -*-
## m210 失误测试：逐条把本轮修复注坏 → 探针应抓 → 从工程外备份还原并校验哈希
## 协议⑪⑭：按文件备份＋写日志＋每条从备份还原校验＋收尾整体校验；探针带超时并杀进程树；
##           启动先按日志回收未完成条目；注法保持语法等价（解析错=没测到，单列）。
import hashlib, io, os, re, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
EXE = r"D:\Godot\Godot_v4.3-stable_mono_win64\Godot_v4.7.2-stable_win64_console.exe"
BK = r"D:\Hyomumoene\game\_m210_backup\failtest"
JR = os.path.join(BK, "journal.txt")
LOGDIR = os.path.join(TH75, "Tests", "_tmp")
os.makedirs(BK, exist_ok=True)
T = "\t"

FG = "addons/thx_gamekit/core/flow/flow_graph.gd"
FS = "addons/thx_gamekit/core/flow/flow_signature.gd"
ST = "addons/thx_gamekit/core/flow/flow_script_store.gd"
DE = "addons/thx_gamekit/core/danmaku/danmaku_expr.gd"
LS = "addons/thx_gamekit/core/flow/level_state.gd"
CF = "addons/thx_gamekit/core/flow/chapter_flow.gd"
BA = "addons/keshinozo/versus/battle_arena.gd"
NG = "addons/thx_gamekit/editor/ui_v2/node_graph.gd"
ED = "addons/thx_gamekit/editor/danmaku_editor.gd"
WZ = "addons/thx_gamekit/editor/ui_v2/flow_param_wizard.gd"

def sha(t): return hashlib.sha256(t.encode("utf-8")).hexdigest()[:16]
def rd(rel): return io.open(os.path.join(KIT, rel), "r", encoding="utf-8", newline="").read()
def wr(rel, t): io.open(os.path.join(KIT, rel), "w", encoding="utf-8", newline="").write(t)
def jlog(s):
    with io.open(JR, "a", encoding="utf-8") as f:
        f.write(s + "\n")

# ---------- 启动回收：日志里 BEGIN 没有对应 END 的条目 ----------
def recover():
    if not os.path.exists(JR):
        return 0
    L = [l.rstrip("\n") for l in io.open(JR, "r", encoding="utf-8")]
    open_begins = []
    for l in L:
        if l.startswith("BEGIN "):
            open_begins.append(l.split(" "))
        elif l.startswith("END "):
            p = l.split(" ")
            open_begins = [b for b in open_begins if not (b[1] == p[1] and b[2] == p[2])]
    n = 0
    for b in open_begins:
        case, rel, h0 = b[1], b[2], b[3]
        bp = os.path.join(BK, "%s__%s" % (case, os.path.basename(rel)))
        if os.path.exists(bp):
            t = io.open(bp, "r", encoding="utf-8", newline="").read()
            if sha(t) == h0:
                wr(rel, t)
                jlog("RECOVER %s %s -> %s" % (case, rel, h0))
                n += 1
    return n

# ---------- 条目：(编号, 说明, [(文件, 原串, 注坏串, 期望出现次数)], 要跑的探针, 应抓到的标签) ----------
CASES = [
    ("M01", "倍乘伤害数值形参退回文本型（W 口）",
     [(FS, '{"name": "数值", "type": "float", "hint": "伤害倍乘', '{"name": "数值", "type": "string", "hint": "伤害倍乘', 1)],
     ["fsp", "fmp"], ["FS16a", "I15a"]),
    ("M02", "单数选择器 closest 的输出形状退回列表",
     [(FG, '["closest", "最近的角色", "ent", "",', '["closest", "最近的角色", "list", "",', 1)],
     ["fsp"], ["FS16d", "FS16f"]),
    ("M03", "单实体↔数字互通规则去掉",
     [(FG, T + 'if (a == SHAPE_ENT and b == "num") or (a == "num" and b == SHAPE_ENT):',
           T + 'if false and ((a == SHAPE_ENT and b == "num") or (a == "num" and b == SHAPE_ENT)):', 1)],
     ["fsp"], ["FS16e"]),
    ("M03b", "列表反向接单数口被放行",
     [(FG, T + 'if a == SHAPE_ENT and b == "list":',
           T + 'if (a == SHAPE_ENT and b == "list") or (a == "list" and b == SHAPE_ENT):', 1)],
     ["fsp"], ["FS16e"]),
    ("M05", "否则如果编译顺序写反（自首向末包）",
     [(FG, T*4 + "for ke in range(eif_count(nd), 0, -1):",
           T*4 + "for ke in range(1, eif_count(nd) + 1):", 1)],
     ["fsp"], ["FS16h"]),
    ("M06", "否则如果反编译不展平",
     [(FG, T*4 + "set_eif_count([], blk, chain.size() - 1)",
           T*4 + "set_eif_count([], blk, 0)", 1)],
     ["fsp"], ["FS16i"]),
    ("M07", "向导标记不随图落盘（保存再载入=长下拉复发）",
     [(ST, T*3 + 'if str((p as Dictionary).get("wizard", "")) != "": ## 【m210】wizard',
           T*3 + 'if false and str((p as Dictionary).get("wizard", "")) != "": ## 【m210】wizard', 1)],
     ["fsp"], ["FS16l"]),
    ("M08", "rand() 改写丢词边界（xrand() 也被改）",
     [(DE, T + 're_rand.compile("(?<![A-Za-z0-9_])rand\\\\s*\\\\(\\\\s*\\\\)")',
           T + 're_rand.compile("rand\\\\s*\\\\(\\\\s*\\\\)")', 1)],
     ["fsp"], ["FS17a"]),
    ("M09", "rand() 表达式被当常量折叠",
     [(DE, T + "var random := uses_random(s) ## 【m210】含随机数",
           T + "var random := false ## 【m210】含随机数", 1)],
     ["fsp"], ["FS17b"]),
    ("M10", "到访中的挑战次数不减（含本次）",
     [(LS, T*2 + "tt = maxi(tt - 1, 0)", T*2 + "tt = maxi(tt, 0)", 1)],
     ["fsp"], ["FS17f", "FS17h"]),
    ("M11", "进入章节不记账",
     [(CF, T*2 + 'LevelState.history_visit_enter(str(mem.get("id", "")), history_track) ## 【m210】进入章节记一笔',
           T*2 + "pass ## 【m210】进入章节记一笔", 1)],
     ["fsp"], ["FS17h"]),
    ("M12", "含 rand() 的阈值条件不每拍重掷",
     [(CF, T*3 + '"rand": DanmakuExpr.uses_random(', T*3 + '"rand": false and DanmakuExpr.uses_random(', 1)],
     ["fsp"], ["FS17i"]),
    ("M13", "宿主无条件落盘历史记录（路径改指沙箱——不碰玩家真实记录）",
     [(BA, T + 'LevelState.history_persist = str(GameGlobals.arena_mode) == "versus" and DisplayServer.get_name() != "headless"',
           T + 'LevelState.history_path = "res://Tests/_tmp/m210_hist_sandbox.json" ## 失误测试注坏\n' +
           T + "LevelState.history_persist = true", 1)],
     ["fmp"], ["I15f"]),
    ("M14", "宿主对数值形参不求值",
     [(BA, T*2 + 'if (dt == "int" or dt == "float") and tx != "" and not tx.is_valid_float():',
           T*2 + 'if false and (dt == "int" or dt == "float") and tx != "" and not tx.is_valid_float():', 1)],
     ["fmp"], ["I15a", "I15b", "I15c"]),
    ("M04", "编译不点名接错形状的线",
     [(FG, T*6 + 'and not shape_ok(out_shape(by_id[fa], by_id), str((p_any as Dictionary).get("dtype", "flow"))):',
           T*6 + 'and false and not shape_ok(out_shape(by_id[fa], by_id), str((p_any as Dictionary).get("dtype", "flow"))):', 1)],
     ["ec"], ["BE11"]),
    ("M15", "查询/常量节点退回两行",
     [(FG, T*2 + "return LINE_H" + "\n", T*2 + "return LINE_H + 18.0" + "\n", 1)],
     ["ec"], ["BE1"]),
    ("M16", "端口命中半径缩到字形以内",
     [(NG, "const PORT_HIT := 10.0", "const PORT_HIT := 4.0", 1)],
     ["ec"], ["BE2"]),
    ("M17", "Shift 加选变成单选",
     [(NG, T*2 + "sel_ids.append(id)" + "\n" + T + "_sel_notify()", T*2 + 'sel_ids = [id]' + "\n" + T + "_sel_notify()", 1)],
     ["ec"], ["BE4"]),
    ("M18", "框选落定不选中",
     [(NG, T*2 + "sel_ids = hit_ids" + "\n" + T + "_sel_notify()", T*2 + "pass" + "\n" + T + "_sel_notify()", 1)],
     ["ec"], ["BE3"]),
    ("M19", "多选拖动按相对位移（多次移动事件累积飞走）",
     [(NG, T*2 + 'var base: Vector2 = _drag_snap.get(str(id1), m["pos"])',
           T*2 + 'var base: Vector2 = (m["pos"] as Vector2)', 1)],
     ["ec"], ["BE5"]),
    ("M20", "连线退回直角折线",
     [(NG, T + "if not link_bevel or pts.size() < 3:", T + "if true or not link_bevel or pts.size() < 3:", 1)],
     ["ec"], ["BE7"]),
    ("M21", "交叉点隧道不算交点",
     [(NG, T + "var segs: Array = []" + "\n" + T + "for i1 in ws.size():",
           T + "var segs: Array = []" + "\n" + T + "return out" + "\n" + T + "for i1 in ws.size():", 1)],
     ["ec"], ["BE8"]),
    ("M22", "有向导标记的槽不再呼出向导",
     [(NG, T + 'if wz != "" and wizard_requested.get_connections().size() > 0:',
           T + 'if false and wz != "" and wizard_requested.get_connections().size() > 0:', 1)],
     ["ec"], ["BE9a", "BE10", "BE15a"]),
    ("M23", "工具条按钮间隔归零",
     [(ED, T + 'tools_node.add_theme_constant_override("h_separation", 10)',
           T + 'tools_node.add_theme_constant_override("h_separation", 0)', 1)],
     ["ec"], ["BE13"]),
    ("M24", "语句检查器不建「＋/－否则如果」",
     [(ED, T*3 + "_ng_insp_box.add_child(eif_row)", T*3 + "pass", 1)],
     ["ec"], ["BE12"]),
    ("M25", "向导「或直接填写」兜底失效",
     [(WZ, T + 'if (_free_dirty or _sel < 0) and free != "": ## 「或直接填写」',
           T + 'if false and (_free_dirty or _sel < 0) and free != "": ## 「或直接填写」', 1)],
     ["ec"], ["BE15"]),
    ("M26", "数据源目录恒空（弹幕事件名等又只能打字）",
     [(ED, T + "match src:" + "\n" + T*2 + '"events":', T + 'match "":' + "\n" + T*2 + '"events":', 1)],
     ["ec"], ["BE15"]),
]

def run_probe(probe, tag):
    scene = {"fsp": "flow_script_probe", "fmp": "flow_mount_probe", "ec": "editor_closure_probe"}[probe]
    log = os.path.join(LOGDIR, "m210_ft_%s_%s.log" % (tag, probe))
    rc = "?"
    with io.open(log, "w", encoding="utf-8", errors="replace") as f:
        p = subprocess.Popen([EXE, "--headless", "--path", TH75, "res://Tests/%s.tscn" % scene],
                             stdout=f, stderr=subprocess.STDOUT)
        try:
            rc = p.wait(timeout=290)
        except subprocess.TimeoutExpired:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(p.pid)], capture_output=True)
            rc = "TIMEOUT"
    t = io.open(log, "r", encoding="utf-8", errors="replace").read()
    t = re.sub("\x1b\\[[0-9;]*m", "", t)
    return rc, t

def verdict(probe, t, labels):
    L = t.split("\n")
    fails = [l for l in L if "FAIL" in l]
    se = [l for l in L if "SCRIPT ERROR" in l or "Parse Error" in l]
    done = [l for l in L if ("FLOWSCRIPT_DONE" in l or "FLOWMOUNT_DONE" in l or "EC_OK" in l
                             or "EC_FAIL: 共" in l)]
    ## 标签按整词匹配（BE1 不得命中 BE10/BE11…）
    hit = {lb: [l for l in fails if re.search(r"(?<![A-Za-z0-9])" + re.escape(lb) + r"(?![0-9a-z])", l)] for lb in labels}
    return {"fails": len(fails), "se": len(se), "done": done[-1] if done else "(无收尾行)",
            "hit": {lb: len(v) for lb, v in hit.items()}, "first": fails[:3]}

def main():
    only = sys.argv[1:]  # 可选：只跑指定编号；--dry=只核对锚点不跑探针
    all_rel = sorted({e[0] for c in CASES for e in c[2]})
    if only == ["--dry"]:
        badn = 0
        for case, desc, edits, probes, labels in CASES:
            for rel, old, new, cnt in edits:
                n = rd(rel).count(old)
                if n != cnt:
                    badn += 1
                    print("ANCHOR %s %d!=%d @ %s" % (case, n, cnt, rel))
        print("DRY cases=%d files=%d bad_anchors=%d" % (len(CASES), len(all_rel), badn))
        return
    n_rec = recover()
    print("RECOVERED", n_rec)
    all_rel = sorted({e[0] for c in CASES for e in c[2]})
    h0 = {rel: sha(rd(rel)) for rel in all_rel}
    results = []
    for case, desc, edits, probes, labels in CASES:
        if only and case not in only:
            continue
        for rel, old, new, cnt in edits:
            t = rd(rel)
            n = t.count(old)
            if n != cnt:
                print("ABORT %s 锚点 %d!=%d @ %s" % (case, n, cnt, rel))
                results.append((case, "ABORT-ANCHOR %d!=%d" % (n, cnt)))
                break
            bp = os.path.join(BK, "%s__%s" % (case, os.path.basename(rel)))
            io.open(bp, "w", encoding="utf-8", newline="").write(t)
            jlog("BEGIN %s %s %s" % (case, rel, sha(t)))
            wr(rel, t.replace(old, new))
        else:
            outs = []
            for probe in probes:
                rc, t = run_probe(probe, case)
                v = verdict(probe, t, labels)
                outs.append((probe, rc, v))
            for rel, old, new, cnt in edits:
                bp = os.path.join(BK, "%s__%s" % (case, os.path.basename(rel)))
                t0 = io.open(bp, "r", encoding="utf-8", newline="").read()
                wr(rel, t0)
                ok = sha(rd(rel)) == h0[rel]
                jlog("END %s %s %s %s" % (case, rel, sha(rd(rel)), "RESTORED" if ok else "MISMATCH"))
            caught = all(any(v["hit"][lb] > 0 for lb in labels) for _, _, v in outs)
            clean_se = all(v["se"] == 0 for _, _, v in outs)
            tag = "CAUGHT" if (caught and clean_se) else ("CAUGHT-但探针有脚本错误" if caught else "MISSED")
            results.append((case, tag))
            print("----", case, desc, "=>", tag)
            for probe, rc, v in outs:
                print("   %s rc=%s fails=%d se=%d hit=%s | %s" % (probe, rc, v["fails"], v["se"], v["hit"], v["done"]))
                for l in v["first"]:
                    print("      ", l[:200])
            continue
        for rel, old, new, cnt in edits:
            pass
    bad = [rel for rel in all_rel if sha(rd(rel)) != h0[rel]]
    print("SUMMARY total=%d caught=%d missed=%d aborted=%d final_mismatch=%s" % (
        len(results), sum(1 for r in results if r[1].startswith("CAUGHT")),
        sum(1 for r in results if r[1] == "MISSED"), sum(1 for r in results if r[1].startswith("ABORT")), bad))
    for r in results:
        print("  ", r[0], r[1])
    sandbox = os.path.join(TH75, "Tests", "_tmp", "m210_hist_sandbox.json")
    if os.path.exists(sandbox):
        os.remove(sandbox)
        print("SANDBOX_REMOVED", sandbox)

main()
