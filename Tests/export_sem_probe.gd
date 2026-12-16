extends Node
## export_sem_probe —— m129d 导出语义修正探针（4.7 pck 重映射+大小写反查+ContentFS 收口）
## A. CharaDB：ContentFS 优先解析（宿主 DATA_BASE 覆盖模拟→绝对路径命中）+ 全表非空
## B. CharaDB 内核路径解析（enemy.csv 经 _resolve_csv 新序）
## C. DanmakuTex：resolve("tama0") 命中 + list_names 含 tama0（list_dir 侧车补名）
## D. ContentFS.list_dir：danmaku16pxs 含 tama0.PNG + gameAssetBase 含 Characters.csv
## E. ContentFS.exists 基线（thx_kernel_cfg.json）
## F. write→read 回环（write_text→read_text→清理）
func _ready() -> void:
	var fails := 0
	## A
	CharaDB.DATA_BASE = "res://gameAssetBase"
	CharaDB._case_cache.clear()
	var cp: String = CharaDB.csv_path()
	if cp == "" or not FileAccess.file_exists(cp):
		fails += 1
		print("ES_FAIL: A1 csv_path 解析失败（%s）" % cp)
	var rows := CharaDB.load_all()
	if rows.is_empty():
		fails += 1
		print("ES_FAIL: A2 load_all 空")
	## B（内核 data 目录全链）
	CharaDB.DATA_BASE = "res://addons/thxgamekit/kit/addons/thx_gamekit/data"
	CharaDB._case_cache.clear()
	var ep := CharaDB.enemy_path()
	if not FileAccess.file_exists(ep):
		fails += 1
		print("ES_FAIL: B enemy_path 解析失败（%s）" % ep)
	CharaDB.DATA_BASE = "res://gameAssetBase" ## 复位（后续断言用宿主基址）
	## C
	DanmakuTex.DATA_BASE = "res://gameAssetBase/shooting/danmaku16pxs"
	DanmakuTex.invalidate_scan()
	var tex := DanmakuTex.resolve("tama0")
	if tex == null:
		fails += 1
		print("ES_FAIL: C1 resolve(tama0) null")
	if not DanmakuTex.list_names().has("tama0"):
		fails += 1
		print("ES_FAIL: C2 list_names 缺 tama0")
	## C3【m204 贴图幂等】同材质两次 resolve 必须是同一实例（旧实现逐次解码=逐弹独立贴图）
	if tex == null or DanmakuTex.resolve("tama0") != tex:
		fails += 1
		print("ES_FAIL: C3 resolve(tama0) 两次不是同一实例（贴图不幂等——见 tex_identity_probe）")
	## D
	var ls := ContentFS.list_dir("gameAssetBase/shooting/danmaku16pxs")
	if not ls.has("tama0.PNG"):
		fails += 1
		print("ES_FAIL: D1 list_dir 缺 tama0.PNG")
	if not ContentFS.list_dir("gameAssetBase").has("Characters.csv"):
		fails += 1
		print("ES_FAIL: D2 list_dir 缺 Characters.csv")
	## E
	if not ContentFS.exists("gameAssetBase/thx_kernel_cfg.json"):
		fails += 1
		print("ES_FAIL: E 基线 cfg 不存在")
	## F
	if not ContentFS.write_text("Tests/es_probe_tmp.txt", "hello"):
		fails += 1
		print("ES_FAIL: F1 写失败")
	elif ContentFS.read_text("Tests/es_probe_tmp.txt") != "hello":
		fails += 1
		print("ES_FAIL: F2 读回不符")
	DirAccess.remove_absolute(ContentFS.content_root().path_join("Tests/es_probe_tmp.txt"))
	## G【m129e】角色贴图链：ContentFS 列举+CharaTex 扫描命中+load_texture 装载
	var pls := ContentFS.list_dir("Players/Battle/Chars")
	if pls.size() < 1:
		fails += 1
		print("ES_FAIL: G1 Players 列举空")
	CharaTex.DATA_BASE = "res://Players/Battle/Chars"
	CharaTex.invalidate_all()
	CharaTex.get_chara("__probe__", "") ## 触发扫描
	if CharaTex._stem_map.size() < 1:
		fails += 1
		print("ES_FAIL: G2 CharaTex 扫描空（导出侧车盲区未修？）")
	else:
		var first: String = CharaTex._stem_map.values()[0]
		if ContentFS.load_texture(first) == null:
			fails += 1
			print("ES_FAIL: G3 load_texture(%s) null" % first)
	## H【m129e】battle_arena 原生类解析容错（字符串构造=扩展缺席可编译）
	var ba_src: String = (load("res://addons/thxgamekit/kit/addons/keshinozo/versus/battle_arena.gd") as GDScript).source_code
	if ba_src.contains("Th75BulletHashCpp.new()") or ba_src.contains("Th75MotionHot.new()"):
		fails += 1
		print("ES_FAIL: H1 裸标识符构造残留（扩展缺席解析炸）")
	if not ba_src.contains("ClassDB.instantiate(\"Th75BulletHashCpp\")"):
		fails += 1
		print("ES_FAIL: H2 instantiate 范式未落")
	## I【m129e】音乐外置命中（content/addons/thxgamekit/music 首个 .ogg 可达）
	var mls := ContentFS.list_dir("addons/thxgamekit/music")
	var mhit := false
	for mf in mls:
		if mf.to_lower().ends_with(".ogg"):
			var mrp := ContentFS.rpath("addons/thxgamekit/music/" + mf)
			if mrp != "" and not mrp.begins_with("res://") and FileAccess.file_exists(mrp):
				mhit = true
			break
	if not mhit:
		fails += 1
		print("ES_FAIL: I 音乐外置 rpath 未命中（%d 项）" % mls.size())
	if fails == 0:
		print("ES_OK")
	else:
		print("ES_FAIL: 共 %d" % fails)
	get_tree().quit()
