# -*- coding: utf-8 -*-
## m212：导出预设排除 olds/（隔离区里有 125MB 导出残留与参考工程；.gdignore 不拦 include_filter 的
## txt/csv/json 扫描）。export_presets.cfg 工作树里还有作者自己未提交的改动（export_path 与一段注释）——
## 本脚本：①工作树文件加排除项（保留作者的改动）②另存"HEAD 版本＋仅这一处改动"的副本，提交时只暂存它
## （git hash-object -w --no-filters + git update-index --cacheinfo），不把作者的改动卷进提交。
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
TH75 = r"D:\Hyomumoene\game\th75"
OLD = b'godot-copy-all-errors*"'
NEW = b'godot-copy-all-errors*, olds/*"'
rel = "export_presets.cfg"
head = subprocess.run(["git", "-C", TH75, "show", "HEAD:" + rel], capture_output=True).stdout
assert head.count(OLD) == 1, "HEAD 版本里锚点不唯一/不存在"
io.open(TH75 + r"\Tests\_tmp\m212_ep_head.cfg", "wb").write(head.replace(OLD, NEW))
print("HEAD+exclude 副本已写 Tests/_tmp/m212_ep_head.cfg（%d→%d 字节）" % (len(head), len(head.replace(OLD, NEW))))
p = TH75 + "\\" + rel.replace("/", "\\")
cur = io.open(p, "rb").read()
if OLD in cur:
	io.open(p, "wb").write(cur.replace(OLD, NEW))
	print("工作树 export_presets.cfg：已加 olds/*")
elif NEW in cur:
	print("工作树 export_presets.cfg：已有 olds/*")
else:
	print("!! 工作树 export_presets.cfg 里找不到锚点")
	sys.exit(1)
