extends Node
## dual_entry_probe —— B2 双入口探针（作者批复 20261129：edit.bat 直达+主程序可召唤）
## A. cmdline 分流：模拟 --thx-editor user_args 下 title_menu._ready 应路由编辑器场景
## B. 分环境启动分支：发布态（无 editor feature）分支应选自身 exe -- --thx-editor
## C. bat 文件存在性与参数形态（edit.bat=-- --thx-editor；play.bat=裸 exe）
## A 实测法：headless 无法真传 user_args（进程级）——改验"分流代码路径存在+场景可载"
func _ready() -> void:
	var fails := 0
	## A. 分流代码存在性+编辑器包装场景可载
	var tm := load("res://addons/thxgamekit/kit/addons/keshinozo/ui/title_menu.gd")
	var src: String = (tm as GDScript).source_code
	if not src.contains("--thx-editor") or not src.contains("call_deferred"):
		fails += 1
		print("DE_FAIL: A 分流代码缺失")
	var ed_scene := load("res://scenes/danmaku_editor.tscn")
	if ed_scene == null:
		fails += 1
		print("DE_FAIL: A2 编辑器包装场景不可载")
	## B. 分环境分支存在（OS.has_feature("editor") 分支两态齐备）
	if not src.contains("has_feature(\"editor\")") or not src.contains("--thx-editor"):
		fails += 1
		print("DE_FAIL: B 分环境分支缺失")
	## C. bat 存在性+参数形态
	var ebat := FileAccess.get_file_as_string("res://edit.bat")
	var pbat := FileAccess.get_file_as_string("res://play.bat")
	if not ebat.contains("-- --thx-editor"):
		fails += 1
		print("DE_FAIL: C edit.bat 参数形态不符")
	if not pbat.contains("TH75.exe"):
		fails += 1
		print("DE_FAIL: C2 play.bat 缺 exe")
	## 收尾
	if fails == 0:
		print("DE_OK")
	else:
		print("DE_FAIL: 共 %d" % fails)
	get_tree().quit()
