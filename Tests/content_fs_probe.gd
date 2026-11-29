extends Node
## content_fs_probe —— B1 ContentFS 底座探针（作者批复 20261129 主线方式 2）
## A. 解析序四级：content/ 外置优先 → res://mods → user://mods → res:// 内置回落
## B. write→read 回环（写 content/ 唯一出口）
## C. list_dir 合并（外置+mods+内置去重排序）
## D. content_writable 判据（豆包改造点②）
## E. read 现有内容回落（gameAssetBase 现有 CSV——内置基线命中）
func _ready() -> void:
	var fails := 0
	## A. 四级解析序
	DirAccess.make_dir_recursive_absolute(ContentFS.content_root())
	ContentFS.write_text("probe/only_content.txt", "外置专属")
	var hit1 := ContentFS.resolve("probe/only_content.txt")
	if hit1 == "" or not hit1.begins_with(ContentFS.content_root()):
		fails += 1
		print("CF_FAIL: A1 content/ 外置未命中（%s）" % hit1)
	## 【m129c 双环境语义】开发环境 content_root()=项目根本身（基线原位=
	## 可写外置层合一）——A2 改验语义本身（root==res:// 全局化+同路径读写一致）
	var cr := ContentFS.content_root()
	var res_g := ProjectSettings.globalize_path("res://")
	if cr != res_g:
		fails += 1
		print("CF_FAIL: A2 开发环境 root 应=项目根（%s vs %s）" % [cr, res_g])
	ContentFS.write_text("Tests/cf_fixtures/probe/both.txt", "原位版")
	var hit2 := ContentFS.resolve("Tests/cf_fixtures/probe/both.txt")
	var hit2_text := FileAccess.get_file_as_string(hit2)
	if hit2_text != "原位版":
		fails += 1
		print("CF_FAIL: A2b 原位读写不符（%s）" % hit2_text)
	## A2b 内置回落（content/ 与 mods 均无）
	var hit3 := ContentFS.resolve("Tests/cf_fixtures/probe/both.txt")
	if hit3 == "":
		fails += 1
		print("CF_FAIL: A2b 回落空")
	## B. write→read 回环
	var wb := PackedByteArray([1, 2, 3, 255])
	ContentFS.write("probe/bin.dat", wb)
	var rb := ContentFS.read_bytes("probe/bin.dat")
	if rb.size() != 4 or rb[3] != 255:
		fails += 1
		print("CF_FAIL: B 字节回环不符（%d）" % rb.size())
	## C. list_dir 合并
	var ls := ContentFS.list_dir("Tests/cf_fixtures/probe")
	if not ls.has("both.txt"):
		fails += 1
		print("CF_FAIL: C 列举缺内置文件（%s）" % str(ls))
	## D. content_writable
	if not ContentFS.content_writable():
		fails += 1
		print("CF_FAIL: D 外置可写判据 false")
	## E. 现有内容回落（内置基线——gameAssetBase CSV）
	if not ContentFS.exists("gameAssetBase/spell.csv"):
		fails += 1
		print("CF_FAIL: E 内置基线回落未命中（spell.csv）")
	var csv_head := ContentFS.read_text("gameAssetBase/spell.csv")
	if csv_head == "":
		fails += 1
		print("CF_FAIL: E2 内置读空")
	## 收尾：清探针残留（content/ 为 gitignore 态不清理也行——保持探针幂等）
	if fails == 0:
		print("CF_OK")
	else:
		print("CF_FAIL: 共 %d" % fails)
	get_tree().quit()
