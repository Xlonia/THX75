extends Node
## chapter_scope_probe —— m129b 关卡覆盖层（作者裁定"优先关卡"）
func _ready() -> void:
	var fails := 0
	ContentFS.set_chapter_scope("03")
	ContentFS.write_text("chapter_03/gameAssetBase/probe/ov.txt", "关卡版")
	ContentFS.write_text("gameAssetBase/probe/ov.txt", "常规版")
	var hit := ContentFS.resolve("gameAssetBase/probe/ov.txt")
	var txt := FileAccess.get_file_as_string(hit)
	if txt != "关卡版":
		fails += 1
		print("CS_FAIL: 关卡层未优先（读到=%s）" % txt)
	ContentFS.set_chapter_scope("")
	txt = FileAccess.get_file_as_string(ContentFS.resolve("gameAssetBase/probe/ov.txt"))
	if txt != "常规版":
		fails += 1
		print("CS_FAIL: 清作用域后未回常规层（%s）" % txt)
	if fails == 0:
		print("CS_OK")
	else:
		print("CS_FAIL: 共 %d" % fails)
	get_tree().quit()
