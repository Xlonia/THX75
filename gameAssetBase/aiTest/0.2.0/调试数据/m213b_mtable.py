# -*- coding: utf-8 -*-
## m213b：从 th75 与 kit 的 git log 建「提交时间 → m 编号」表（提交说明开头/任意位置的 mNNN，取该提交说明里最大的已完成轮次号；
## 排期类"→m214"不会出现在提交说明开头，用"说明前 40 字内出现的 mNNN"为准）
import datetime, io, os, re, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
HERE = os.path.dirname(os.path.abspath(__file__))
REPOS = [r"D:\Hyomumoene\game\th75", r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"]
rows = []
for repo in REPOS:
	out = subprocess.run(["git", "-C", repo, "log", "--all", "--date=iso-strict", "--pretty=format:%at%x09%s"], capture_output=True).stdout.decode("utf-8", "replace")
	for line in out.split("\n"):
		if "\t" not in line:
			continue
		at, subj = line.split("\t", 1)
		head = subj[:48]
		m = re.search(r"(?<![a-zA-Z0-9_])m(\d{1,3})(?![0-9])", head)
		if not m:
			continue
		rows.append((datetime.datetime.fromtimestamp(int(at)), int(m.group(1)), repo.rsplit("\\", 1)[-1], subj[:70]))
rows.sort()
seen = {}
for when, mn, repo, subj in rows:
	seen.setdefault(mn, when)
xs = sorted(seen)
print("提交说明里带 m 编号的轮次 %d 个：%s … %s" % (len(xs), xs[:8], xs[-8:]))
gaps = [i for i in range(xs[0], xs[-1] + 1) if i not in seen]
print("范围内没有提交的 m 编号 %d 个：%s" % (len(gaps), gaps[:40]))
mono = all(seen[xs[i]] <= seen[xs[i + 1]] for i in range(len(xs) - 1))
print("首次提交时间随编号单调：", mono)
out = io.open(os.path.join(HERE, "_mtable.txt"), "w", encoding="utf-8")
for x in xs:
	out.write("m%d\t%s\n" % (x, seen[x].strftime("%Y-%m-%d %H:%M:%S")))
out.close()
print("written _mtable.txt")
