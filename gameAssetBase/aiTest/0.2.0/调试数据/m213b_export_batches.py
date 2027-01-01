# -*- coding: utf-8 -*-
## m213b 对话存档按批次拆分——切分规则：
##   一个批次 = 从一条"实质作者消息"起，到下一条"实质作者消息"之前（含其间所有助手消息、工具调用摘要、压缩摘要、后台通知）。
##   "请继续／额度中断／继续承接上一轮"类作者消息不是新批次的开头，并入当前批次。
##   批次标签：该段助手文本里出现的最大 m 编号（mNNN）；没有＝早期批。
##   早期批（首次出现 m 编号之前）若单批 > 120 KB，按日期再切（同一批次内按天分段，文件名带日期）。
##   输出：th75_主会话/批次_NNN_<日期>_<mNNN或早期>_<作者首句>.md ＋ 00_索引.md
## 跑法：python m213b_export_batches.py --db <库副本> --out <输出目录>
import argparse, datetime, io, json, os, re, sqlite3, sys
sys.stdout.reconfigure(encoding="utf-8")
ap = argparse.ArgumentParser()
ap.add_argument("--db", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--max-kb", type=int, default=120, help="早期批单文件超过此大小按日期再切")
ap.add_argument("--max-line", type=int, default=160)
A = ap.parse_args()
con = sqlite3.connect("file:%s?mode=ro" % A.db.replace("\\", "/"), uri=True)
sid = "sess_8ffa0a13-3c5d-45b8-9742-6ed52de394bd"
msgs = list(con.execute("select id, time_created, data from message where session_id=? order by time_created, sequence", (sid,)))
parts = {}
for mid, d in con.execute("select message_id, data from part where session_id=? order by sequence", (sid,)):
	parts.setdefault(mid, []).append(json.loads(d))

def ts(ms):
	return datetime.datetime.fromtimestamp(ms / 1000) if ms else None

def clean(s, n):
	s = re.sub(r"\s+", " ", str(s)).strip()
	return s if len(s) <= n else s[:n - 1] + "…"

def tool_line(j):
	st = j.get("state") if isinstance(j.get("state"), dict) else {}
	inp = st.get("input") if isinstance(st.get("input"), dict) else {}
	what = inp.get("description") or inp.get("command") or inp.get("file_path") or inp.get("prompt") or inp.get("pattern") or inp.get("query") or ""
	if not what:
		what = json.dumps(inp, ensure_ascii=False)
	out_len = len(str(st.get("output", "")))
	return "> 🔧 **%s** — %s（%s）" % (j.get("tool", "?"), clean(what, A.max_line), ("输出 %d 字" % out_len) if out_len else "无输出")

CONT = re.compile(r"(继续承接|继续完成上一轮|任务中断|额度.{0,6}(用完|上限|中断)|请继续)")
MN = re.compile(r"(?<![a-zA-Z0-9_])m(\d{1,3})(?![0-9])")
items = []  # (when, kind, lines)
for mid, tc, d in msgs:
	j = json.loads(d)
	sem = j.get("semantics") if isinstance(j.get("semantics"), dict) else {}
	origin = sem.get("origin", "")
	src = str(j.get("source", ""))
	is_summary = bool(j.get("summary"))
	when = ts((j.get("time") or {}).get("created") or tc)
	ps = parts.get(mid, [])
	texts = [str(p.get("text", "")) for p in ps if p.get("type") == "text"]
	tools = [p for p in ps if p.get("type") == "tool"]
	role = j.get("role")
	ws = when.strftime("%Y-%m-%d %H:%M") if when else "?"
	if is_summary:
		items.append((when, "S", ["### 📎 上下文压缩摘要 · %s" % ws, "", "\n\n".join(texts), ""]))
		continue
	if role == "user":
		if origin == "real_user":
			items.append((when, "U", ["### 👤 作者 · %s" % ws, "", "\n\n".join(texts), ""]))
		elif src.startswith("background"):
			items.append((when, "B", ["> 📨 后台任务通知 · %s：%s" % (when.strftime("%m-%d %H:%M") if when else "?", clean("\n".join(texts), 300)), ""]))
		continue
	if role == "assistant":
		lines = []
		if texts:
			lines += ["**🤖 助手 · %s**" % ws, "", "\n\n".join(texts), ""]
		for t in tools:
			lines.append(tool_line(t))
		if tools:
			lines.append("")
		if lines:
			items.append((when, "A", lines))

# ---- 切批 ----
# 规则（作者 20270101："建议把它拆分成每个批次，分 m（数字），以及早期批"）：
#   ① 完全重复的作者消息（同文且 10 分钟内——请求失败重发）只算一条；
#   ② 两条实质作者消息间隔 ≤ GAP 小时＝同一批（作者的一个连续工作时段）；超过＝新批次；
#   ③「请继续／额度中断」类作者消息不开新批。
GAP = datetime.timedelta(hours=12)
batches = []
cur = None
last_u = None
last_text = ""
for when, kind, lines in items:
	if kind == "U":
		text = "\n".join(lines[2:3])
		dup = cur is not None and text == last_text and last_u is not None and when and (when - last_u) <= datetime.timedelta(minutes=10)
		if dup:
			continue
		## 新批条件：没有当前批；或距上一条作者消息超过 GAP（"请继续"类即使超时也不开新批）
		if cur is None:
			new = True
		elif CONT.search(text[:80]):
			new = False
		else:
			new = (last_u is None) or (when is None) or ((when - last_u) > GAP)
		if new:
			cur = {"start": when, "items": [], "first": text}
			batches.append(cur)
		cur["items"].append((when, kind, lines))
		last_u = when
		last_text = text
	else:
		if cur is None:
			cur = {"start": when, "items": [], "first": "（会话开头）"}
			batches.append(cur)
		cur["items"].append((when, kind, lines))
# 标签：按 git 提交表定（确定性锚点，不猜助手文本）。
#   m 提交表 = 两仓 git log 里提交说明开头带 mNNN 的提交（m213b_mtable.py 产出，197 轮）；m14（2026-11-10）之前没有 m 编号。
#   批次区间 [起, 止] 内已提交的 m 轮次 → "m首–m末"（只一轮＝"mNNN"）；区间止于 m14 首次提交之前＝"早期"；否则无提交＝"m?"。
MTABLE = []
_mt = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_mtable.txt")
if os.path.exists(_mt):
	for line in io.open(_mt, encoding="utf-8").read().split("\n"):
		if line.strip():
			mn, ts_ = line.split("\t")
			MTABLE.append((datetime.datetime.strptime(ts_, "%Y-%m-%d %H:%M:%S"), int(mn[1:])))
MTABLE.sort()
FIRST_M_TIME = MTABLE[0][0] if MTABLE else None

def label_for(start, end):
	if FIRST_M_TIME is None or end < FIRST_M_TIME:
		return "早期", []
	ms = sorted(mn for t, mn in MTABLE if start <= t <= end)
	if not ms:
		return "m?", []
	return (("m%d" % ms[0]) if len(ms) == 1 else ("m%d–m%d" % (ms[0], ms[-1]))), ms

for b in batches:
	end = max((w for w, _, _ in b["items"] if w), default=b["start"])
	b["tag"], b["ms"] = label_for(b["start"], end)
	b["m"] = b["ms"][-1] if b["ms"] else 0
first_m_idx = next((i for i, b in enumerate(batches) if b["ms"]), len(batches))
for i, b in enumerate(batches):
	b["early"] = i < first_m_idx
# ---- 大文件按日期再切（早期批阈值 max_kb；m 期批次统一 250 KB）----
final = []
for i, b in enumerate(batches):
	body = "\n".join(l for _, _, ls in b["items"] for l in ls)
	limit = A.max_kb * 1024 if b["early"] else 250 * 1024
	if len(body.encode("utf-8")) <= limit:
		final.append(b)
		continue
	by_day = {}
	for it in b["items"]:
		by_day.setdefault(it[0].date() if it[0] else None, []).append(it)
	for day in sorted(by_day, key=lambda d: (d is None, d)):
		sub_start = datetime.datetime.combine(day, datetime.time()) if day else b["start"]
		sub_items = by_day[day]
		sub_end = max((w for w, _, _ in sub_items if w), default=sub_start)
		sub_tag, sub_ms = label_for(max(sub_start, b["start"]), sub_end) if b["ms"] else (b["tag"], [])
		final.append({"start": sub_start, "items": sub_items, "first": b["first"], "m": (sub_ms[-1] if sub_ms else 0), "tag": sub_tag, "ms": sub_ms, "early": b["early"], "sub": True, "sub_day": day})
final.sort(key=lambda b: b["start"])

# ---- 写文件 ----
outdir = os.path.join(A.out, "th75_主会话_按批次")
os.makedirs(outdir, exist_ok=True)
index = ["# th75 主会话·按批次拆分索引", "",
	"- 切分规则：**两条实质作者消息间隔 ≤ 12 小时＝同一批**（作者的一个连续工作时段）；「请继续／额度中断」类并入当前批；完全重复的作者消息（请求失败重发）只算一条。",
	"- 标签＝该批时间区间内**已提交**的 m 轮次（按两仓 git 提交说明里的 m 编号定，不猜文本）：`m首–m末`；m14（2026-11-10）之前＝早期批；`m?`＝该段工作当时没有形成带 m 编号的提交（如实保留）。",
	"- 单文件超过阈值（早期批 %d KB／其余 250 KB）的大批次按日期拆成子段，文件名与首行标「续·月日」。" % A.max_kb,
	"- 正文口径同月度版：作者消息全文＋助手文本全文＋工具调用一行摘要＋压缩摘要＋后台通知。",
	"", "| 文件 | 起 | 止 | 作者 | 助手 | 工具 | KB | 标签 | 作者首句 |", "|---|---|---|---|---|---|---|---|---|"]
for n, b in enumerate(final, 1):
	first = b["start"]
	last = max((w for w, _, _ in b["items"] if w), default=first)
	nu = sum(1 for _, k, _ in b["items"] if k == "U")
	na = sum(1 for _, k, _ in b["items"] if k == "A")
	nt = sum(1 for _, k, ls in b["items"] for l in ls if l.startswith("> 🔧"))
	tag = b["tag"]
	tag_fs = re.sub(r"[\\/:*?\"<>|\s]", "", tag.replace("?", "无提交")) ## 文件名里的标签：去掉 Windows 非法字符（"m?"→"m无提交"，"–"保留）
	## 按日期再切的子段：文件名与索引里标「续·月日」，首句取该子段里第一条作者消息（大批次按天拆开后各段首句不同）
	first_line = b["first"].split("\n")[0]
	sub_mark = ""
	if b.get("sub"):
		first_u = next((ls[2].split("\n")[0] for _, k, ls in b["items"] if k == "U" and len(ls) > 2), "")
		if first_u:
			first_line = first_u
		sub_mark = "续·%s" % b["sub_day"].strftime("%m%d") if b.get("sub_day") else "续"
	name = "%03d_%s_%s_%s%s.md" % (n, first.strftime("%Y%m%d"), tag_fs, ("_" + sub_mark) if sub_mark else "", re.sub(r"[\\/:*?\"<>|\s（）()「」《》【】，。、；：！？·…—\-\t]", "_", clean(first_line, 24)).strip("_") or "x")
	head = ["# 批次 %d · %s → %s · %s%s" % (n, first.strftime("%Y-%m-%d %H:%M"), last.strftime("%Y-%m-%d %H:%M"), tag, ("（大批次按日期拆开的子段 %s）" % sub_mark) if sub_mark else ""), "",
		"- 作者消息 %d／助手文本 %d／工具调用 %d" % (nu, na, nt),
		"- 上一份／下一份：见同目录 00_索引.md", "", "---", ""]
	body = head + [l for _, _, ls in b["items"] for l in ls]
	s = "\n".join(body) + "\n"
	with io.open(os.path.join(outdir, name), "w", encoding="utf-8", newline="\n") as f:
		f.write(s)
	kb = len(s.encode("utf-8")) / 1024.0
	index.append("| %s | %s | %s | %d | %d | %d | %.0f | %s | %s%s |" % (name, first.strftime("%m-%d %H:%M"), last.strftime("%m-%d %H:%M"), nu, na, nt, kb, tag, clean(first_line, 34).replace("|", "／"), ("（%s）" % sub_mark) if sub_mark else ""))
sizes = sorted(len(("\n".join(l for _, _, ls in b["items"] for l in ls)).encode("utf-8")) / 1024.0 for b in final)
index += ["", "共 %d 个文件；大小：最小 %.0f KB／中位 %.0f KB／最大 %.0f KB；>300 KB 的 %d 个。" % (len(final), sizes[0], sizes[len(sizes) // 2], sizes[-1], sum(1 for s in sizes if s > 300))]
with io.open(os.path.join(outdir, "00_索引.md"), "w", encoding="utf-8", newline="\n") as f:
	f.write("\n".join(index) + "\n")
print("BATCHES_DONE files=%d min=%.0fKB median=%.0fKB max=%.0fKB over300=%d early=%d" % (len(final), sizes[0], sizes[len(sizes) // 2], sizes[-1], sum(1 for s in sizes if s > 300), sum(1 for b in final if b["early"])))
