extends Node
## kit 探针 wrapper（th75 侧）：脚本直实例化内核探针（tscn ext_resource
## 内核绝对路径在宿主失效——历史坑）；探针内部自用 kpath，双工程兼容
## 【m204 探针隔离】kit 冒烟是给独立 kit 工程写的：在 th75 里跑，CharaDB 建档/
## 导入（editor_smoke）写的是作者真实的 characters.csv（测后才按字节还原）。
## 这里把 CharaDB 写目标重定向到工程内临时副本——作者真实表零写入。
## 事件表写回另由内核探针守卫（ContentFS.probe_official_write_guard）短路。
## 【m213b 收尾核对】privates.csv 同样重定向：editor_smoke ③ 保存 public.thxe 后
## 装载，_load_package 把包内 privates.csv 经 CharaDB.import_csv_text 写进真实表
## （同名行同内容重写——内容不变但文件被重写；包内多出的杂兵行还会被追加进来）。
## 此前只重定向了角色表，每轮回归的 EDT 项都碰一次作者真实的 privates.csv。
@export var probe_script: GDScript
var _tmp_csv := ""
var _tmp_priv := ""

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
	_tmp_csv = _redirect_table(CharaDB.csv_path(), "res://Tests/_tmp/_wrap_chara.csv")
	if _tmp_csv != "":
		CharaDB.CSV_OVERRIDE = _tmp_csv
	if CharaDB.PRIVATES_OVERRIDE == "":
		_tmp_priv = _redirect_table(CharaDB.privates_path(), "res://Tests/_tmp/_wrap_privates.csv")
		if _tmp_priv != "":
			CharaDB.PRIVATES_OVERRIDE = _tmp_priv

## 把一张官方表拷成工程内临时副本，返回副本的绝对路径（原表不存在／拷贝失败＝""，探针按原样跑）
func _redirect_table(real_path: String, tmp_path: String) -> String:
	if real_path == "" or not FileAccess.file_exists(real_path):
		return ""
	var tmp := ProjectSettings.globalize_path(tmp_path)
	DirAccess.make_dir_recursive_absolute(tmp.get_base_dir())
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("[wrap] CharaDB 临时副本创建失败（%s）——探针将按原样写真实表" % real_path.get_file())
		return ""
	f.store_buffer(FileAccess.get_file_as_bytes(real_path))
	f.close()
	return tmp

func _exit_tree() -> void:
	for p in [_tmp_csv, _tmp_priv]:
		if p != "" and FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	CharaDB.CSV_OVERRIDE = ""
	CharaDB.PRIVATES_OVERRIDE = ""
