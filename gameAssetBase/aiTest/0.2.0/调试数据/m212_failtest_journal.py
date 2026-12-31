# -*- coding: utf-8 -*-
## m212 失误测试记录汇总：把 run1（首跑）～run5（最终代码完整重跑）合成一份 journal 存档
import io, sys
sys.stdout.reconfigure(encoding="utf-8")
D = r"D:\Hyomumoene\game\th75\gameAssetBase\aiTest\0.2.0\调试数据"
out = ["m212 失误测试 journal（注入器=m212_failtest.py；判定=带点名编号的 FAIL 行；还原后校验 sha256）", ""]
for run in ["run1", "run2", "run3", "run4", "run5"]:
    p = D + "\\m212_failtest_%s.log" % run
    try:
        L = io.open(p, "r", encoding="utf-8", errors="replace").read().split("\n")
    except IOError:
        continue
    rows = [l for l in L if l.strip()]
    out.append("== %s（%d 行）" % (run, len(rows)))
    out.extend(rows)
    out.append("")
out.append("说明：run1=首跑 32 条（28 抓到；M06/M28=注入串自身语法错→INCONCLUSIVE；M18=注入在测试值不经过的分支=行为不变；M27=断言没落在按钮→信号→窗口的路上）。")
out.append("      run2=M06/M18 修正后复跑（M06 抓到；M18 第二版仍无效）；run3=M27（BE17c 补硬：按下「文件夹…」须弹出素材库向导窗口）/M28 修正后复跑（均抓到）；run4=M18 第三版（注整数分支 return）抓到。")
out.append("      run5=注入器加「注入后先 --check-only」一步、探针与 kit 代码定稿后的完整重跑=正式记录：32/32 抓到、0 条无效、全部 restored=OK。")
io.open(D + "\\m212_failtest_journal.txt", "w", encoding="utf-8").write("\n".join(out) + "\n")
print("journal written", len(out))
