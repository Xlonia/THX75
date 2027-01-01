# -*- coding: utf-8 -*-
## m213 对话存档导出：ZCode 本地会话库（sqlite，只读打开）→ markdown。
## 正文＝作者消息全文＋助手文本全文＋每次工具调用一行摘要（输出只记字数）＋上下文压缩摘要＋后台任务通知；
## 不进正文＝推理段（reasoning）、只给模型看的注入消息（todo 提醒/系统提醒）、工具输出本体。
## 跑法：python m213_export_chat.py --db <db.sqlite 路径> --out <输出目录> [--session <id>] [--since 2026-10-01]
##       主会话按月份分文件；子代理会话每个一个文件；别的工程的会话单独放一个子目录。
import argparse, collections, datetime, io, json, os, re, sqlite3, sys
sys.stdout.reconfigure(encoding="utf-8")

ap = argparse.ArgumentParser()
ap.add_argument("--db", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--since", default="")
ap.add_argument("--session", default="")
ap.add_argument("--max-line", type=int, default=160, help="工具调用一行的最大字符数")
A = ap.parse_args()

con = sqlite3.connect("file:%s?mode=ro" % A.db.replace("\\", "/"), uri=True)
c1, c2 = con.cursor(), con.cursor()

def ts(ms):
    return datetime.datetime.fromtimestamp(ms / 1000) if ms else None

def clean(s, n):
    s = re.sub(r"\s+", " ", str(s)).strip()
    return s if len(s) <= n else s[:n - 1] + "…"

def tool_line(j):
    st = j.get("state") if isinstance(j.get("state"), dict) else {}
    inp = st.get("input") if isinstance(st.get("input"), dict) else {}
    name = j.get("tool", "?")
    what = inp.get("description") or inp.get("command") or inp.get("file_path") or inp.get("prompt") or inp.get("pattern") or inp.get("query") or ""
    if not what:
        what = json.dumps(inp, ensure_ascii=False)
    out_len = len(str(st.get("output", "")))
    stat = str(st.get("status", ""))
    tail = "输出 %d 字" % out_len if out_len else "无输出"
    if stat and stat != "completed":
        tail = "%s·%s" % (stat, tail)
    return "> 🔧 **%s** — %s（%s）" % (name, clean(what, A.max_line), tail)

def render_session(sid, title, out_path, is_main):
    msgs = list(c1.execute("select id, time_created, data from message where session_id=? order by time_created, sequence", (sid,)))
    parts = collections.defaultdict(list)
    for mid, d in c2.execute("select message_id, data from part where session_id=? order by sequence", (sid,)):
        parts[mid].append(json.loads(d))
    out, n_user, n_asst, n_tool, n_summ, n_bg = [], 0, 0, 0, 0, 0
    month_files = {}
    cur_month = None
    def emit(lines, when):
        nonlocal cur_month
        if is_main:
            mk = when.strftime("%Y-%m") if when else "unknown"
            if mk != cur_month:
                cur_month = mk
            month_files.setdefault(mk, []).append((when, lines))
        else:
            month_files.setdefault("all", []).append((when, lines))
    for mid, tc, d in msgs:
        j = json.loads(d)
        role = j.get("role")
        sem = j.get("semantics") if isinstance(j.get("semantics"), dict) else {}
        origin = sem.get("origin", "")
        is_summary = bool(j.get("summary"))
        src = str(j.get("source", ""))
        synthetic = bool(j.get("synthetic"))
        when = ts((j.get("time") or {}).get("created") or tc)
        ps = parts.get(mid, [])
        texts = [str(p.get("text", "")) for p in ps if p.get("type") == "text"]
        tools = [p for p in ps if p.get("type") == "tool"]
        if role == "user":
            if is_summary:
                n_summ += 1
                emit(["### 📎 上下文压缩摘要 · %s" % (when.strftime("%Y-%m-%d %H:%M") if when else "?"), "", "\n\n".join(texts), ""], when)
                continue
            if origin == "real_user":
                n_user += 1
                emit(["### 👤 作者 · %s" % (when.strftime("%Y-%m-%d %H:%M") if when else "?"), "", "\n\n".join(texts), ""], when)
                continue
            if src.startswith("background"):
                n_bg += 1
                emit(["> 📨 后台任务通知 · %s：%s" % (when.strftime("%m-%d %H:%M") if when else "?", clean("\n".join(texts), 300)), ""], when)
                continue
            continue  ## 只给模型看的注入消息（todo 提醒/系统提醒）不进正文
        if role == "assistant":
            if is_summary:
                n_summ += 1
                emit(["### 📎 上下文压缩摘要 · %s" % (when.strftime("%Y-%m-%d %H:%M") if when else "?"), "", "\n\n".join(texts), ""], when)
                continue
            lines = []
            if texts:
                n_asst += 1
                lines.append("**🤖 助手 · %s**" % (when.strftime("%Y-%m-%d %H:%M") if when else "?"))
                lines.append("")
                lines.append("\n\n".join(texts))
                lines.append("")
            for t in tools:
                n_tool += 1
                lines.append(tool_line(t))
            if tools:
                lines.append("")
            if lines:
                emit(lines, when)
    # 写文件
    total_bytes = 0
    for mk, items in month_files.items():
        p = out_path(mk)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        first = min((w for w, _ in items if w), default=None)
        last = max((w for w, _ in items if w), default=None)
        head = ["# 对话存档 · %s" % title, "",
                "- 会话：`%s`" % sid,
                "- 本文件覆盖：%s → %s" % (first.strftime("%Y-%m-%d %H:%M") if first else "?", last.strftime("%Y-%m-%d %H:%M") if last else "?"),
                "- 正文＝作者消息全文＋助手文本全文＋工具调用一行摘要（输出只记字数）＋上下文压缩摘要＋后台任务通知；不含推理段、只给模型看的注入消息、工具输出本体",
                "- 导出时间：%s（m213_export_chat.py）" % datetime.datetime.now().strftime("%Y-%m-%d %H:%M"), "", "---", ""]
        body = head + [l for _, ls in items for l in ls]
        s = "\n".join(body) + "\n"
        with io.open(p, "w", encoding="utf-8", newline="\n") as f:
            f.write(s)
        total_bytes += len(s.encode("utf-8"))
        print("  写出 %s（%.1f MB）" % (p, len(s.encode("utf-8")) / 1048576.0))
    return n_user, n_asst, n_tool, n_summ, n_bg, total_bytes

sessions = list(c1.execute("select id, parent_id, directory, title, time_created, task_type from session order by time_created"))
since = datetime.datetime.strptime(A.since, "%Y-%m-%d") if A.since else None
grand = 0
for sid, parent, directory, title, tc, task in sessions:
    if A.session and sid != A.session:
        continue
    created = ts(tc)
    if since and created and created < since:
        continue
    is_child = str(parent or "").startswith("sess_")
    kind = "subagent" if "subagent" in sid or task == "subagent_child" else ("side" if task != "interactive" else "main")
    label = clean(title or sid, 40)
    if kind == "main":
        proj = "th75" if "th75" in str(directory) else re.sub(r"[^A-Za-z0-9_\-]+", "_", os.path.basename(str(directory)))
        base = os.path.join(A.out, "%s_主会话" % proj)
        print("[主会话] %s | %s | %s" % (sid, proj, label))
        r = render_session(sid, label, lambda mk, b=base: os.path.join(b, "%s_主会话_%s.md" % (proj, mk)), True)
    else:
        base = os.path.join(A.out, "th75_子代理与其他会话")
        print("[%s] %s | %s" % (kind, sid[:40], label))
        r = render_session(sid, label, lambda mk, b=base, s=sid: os.path.join(b, "%s_%s.md" % (kind, re.sub(r"[^A-Za-z0-9_]+", "_", s)[:48])), False)
    grand += r[5]
    print("  作者消息 %d·助手文本 %d·工具调用 %d·压缩摘要 %d·后台通知 %d" % r[:5])
print("EXPORT_DONE files_bytes=%d out=%s" % (grand, A.out))
