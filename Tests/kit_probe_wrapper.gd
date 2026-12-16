extends Node
## kit 探针 wrapper（th75 侧）：脚本直实例化内核探针（tscn ext_resource
## 内核绝对路径在宿主失效——历史坑）；探针内部自用 kpath，双工程兼容
## 【m204 探针隔离】kit 冒烟是给独立 kit 工程写的：在 th75 里跑，CharaDB 建档/
## 导入（editor_smoke）写的是作者真实的 characters.csv（测后才按字节还原）。
## 这里把 CharaDB 写目标重定向到工程内临时副本——作者真实表零写入。
## 事件表写回另由内核探针守卫（ContentFS.probe_official_write_guard）短路。
@export var probe_script: GDScript
var _tmp_csv := ""

func _ready() -> void:
	_redirect_chara_csv()
	var n := Node.new()
	n.set_script(probe_script)
	## 挂 root（不在 current_scene 内）——探针做 change_scene 验证时自身
	## 不被连坐（监视器存活到 quit）
	get_tree().root.add_child.call_deferred(n)

func _redirect_chara_csv() -> void:
	if CharaDB.CSV_OVERRIDE != "":
		return
	var real_csv: String = CharaDB.csv_path()
	if real_csv == "" or not FileAccess.file_exists(real_csv):
		return
	var tmp := ProjectSettings.globalize_path("res://Tests/_tmp/_wrap_chara.csv")
	DirAccess.make_dir_recursive_absolute(tmp.get_base_dir())
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("[wrap] CharaDB 临时副本创建失败——探针将按原样写真实表")
		return
	f.store_buffer(FileAccess.get_file_as_bytes(real_csv))
	f.close()
	CharaDB.CSV_OVERRIDE = tmp
	_tmp_csv = tmp

func _exit_tree() -> void:
	if _tmp_csv != "" and FileAccess.file_exists(_tmp_csv):
		DirAccess.remove_absolute(_tmp_csv)
	CharaDB.CSV_OVERRIDE = ""
