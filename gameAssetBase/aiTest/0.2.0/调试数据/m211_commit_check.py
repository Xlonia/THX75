# -*- coding: utf-8 -*-
## m211 提交说明逐条对码（收尾协议⑱）：标识符检查表在暂存内容里逐条 grep——缺一条即退出 1
## 跑法：python Tests/_tmp/m211_commit_check.py kit|th75
import io, subprocess, sys
sys.stdout.reconfigure(encoding="utf-8")
KIT = r"D:\Hyomumoene\game\th75\addons\thxgamekit\kit"
TH75 = r"D:\Hyomumoene\game\th75"
CHECKS = {
	"kit": (KIT, [
		"_ng_toolbar_sep", "tn_groups", '"h_separation", 3', '(randf())', "history_allowed", "opened_package",
		"_mark_package_opened", "_clean_by_emitters", "_clean_args", "_clean_legacy_shape", "_dsel_event_name",
		"_clear_bullet_list", "split_args", '"argc"', '"argv"', "cloc", "dyn:loot", "dyn:fonts", "dyn:images",
		"dyn:thx_dialog", "list_resource_files", "thx_role", "RESOURCE_SKIP_DIRS", "IMAGE_EXTS", "resource_cache_clear",
		"_ng_dyn_note", "_ng_dyn_cache", "_ext_note", "ext_note", "get_system_fonts", '"spell card"', "由假变真",
		"随机数与阈值触发", "clean＝两个选择器", '["pp", "spell"]', 'kp["角色选择器"]', "VSeparator", "clean_n",
	]),
	"th75": (TH75, [
		"FS18a", "FS18k", "I16a", "I16o", "BE13", "BE16a", "BE16d", "_i16_fill", "m211_工具条竖杠分组",
		"二十九、m211 批", "m211_failtest", "m211_regression", "m211_close_verify",
	]),
}
key = sys.argv[1] if len(sys.argv) > 1 else "kit"
repo, ids = CHECKS[key]
staged = subprocess.run(["git", "-C", repo, "diff", "--cached"], capture_output=True).stdout.decode("utf-8", "replace")
added = "\n".join(l[1:] for l in staged.split("\n") if l.startswith("+") and not l.startswith("+++"))
files = subprocess.run(["git", "-C", repo, "diff", "--cached", "--name-only"], capture_output=True).stdout.decode("utf-8", "replace").split()
miss = [i for i in ids if i not in added]
print("[%s] 暂存文件 %d 个：%s" % (key, len(files), ", ".join(f.split("/")[-1] for f in files)))
print("[%s] 标识符 %d 条：命中 %d 缺 %d %s" % (key, len(ids), len(ids) - len(miss), len(miss), miss))
bad = [f for f in files if f.endswith(".import")]
if bad:
	print("!! 暂存里有 .import 文件（永不提交）：", bad)
sys.exit(1 if (miss or bad) else 0)
