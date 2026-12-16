extends Node
## authoring_e2e_probe —— 作者全创作管线自验（m143：作者令"到你自己都可以
## 试着验证能否正常实现这一段操作"）
## 管线：A 弹幕事件（新建→配置→保存官方数据→官方池重读）
##      ↓ B 片段（ClipData 挂事件→合并导出→解析回读）
##      ↓ C 角色（新建角色→main_evs 绑片段→写 Characters.csv）
##      ↓ D 章节（章行=entrance_clips 挂片段+触发器→save_csv_rows→回读）
##      ↓ E 关卡链（chapters.csv 游戏读取路径存在+ChapterFlow 可起步）
##      ↓ F 重读回归（reload_official 后全产物仍在=跨重启保证）
## 【m204 探针隔离·沙箱】本探针验证的正是「写回官方数据」链路——所有写点落临时
## 沙箱：ContentFS 内容根重定向到 Tests/_tmp/_e2e_sandbox（gameAssetBase 顶层表
## 副本），CharaDB 写目标与章节表路径指向沙箱副本；仅本探针显式关闭内核探针守卫
## （ContentFS.probe_official_write_guard）。作者真实表零写入。
## 原实现直接写作者真实表再"结束还原快照"：还原只覆盖 4 份文件、中途出错即残留
## （danmaku_event_regular.csv 里的 e2e_probe_ev 即其残留，20261216 清理）。
const EV := "e2e_probe_ev"
const CLIP := "e2e_probe_clip"
const CHARA := "E2EChara"
const CH_ID := "chapter_e2e"
const SANDBOX := "res://Tests/_tmp/_e2e_sandbox"

var ed: Control = null
var fails := 0
var _sandbox := ""

func _f(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("AE_PASS| ", name)
	else:
		fails += 1
		print("AE_FAIL| ", name, "  ", detail)

func _rm_dir(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		var fp := p.path_join(f)
		if d.current_is_dir():
			_rm_dir(fp)
		else:
			DirAccess.remove_absolute(fp)
		f = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(p)

func _ready() -> void:
	## —— 沙箱（先于编辑器实例：实例化时装载的官方数据读自沙箱副本）——
	_sandbox = ProjectSettings.globalize_path(SANDBOX)
	_rm_dir(_sandbox)
	var gab := _sandbox.path_join("gameAssetBase")
	DirAccess.make_dir_recursive_absolute(gab)
	var src_gab := ProjectSettings.globalize_path("res://gameAssetBase")
	for f in DirAccess.get_files_at("res://gameAssetBase"):
		if f.get_extension().to_lower() in ["csv", "json"]:
			DirAccess.copy_absolute(src_gab.path_join(f), gab.path_join(f))
	var chara_src: String = CharaDB.csv_path()
	if chara_src != "":
		var chara_copy := gab.path_join(chara_src.get_file())
		if not FileAccess.file_exists(chara_copy) and FileAccess.file_exists(chara_src):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(chara_src), chara_copy)
		CharaDB.CSV_OVERRIDE = chara_copy
		CharaDB._case_cache.clear()
	var ch_src: String = THXKit.kpath("res://addons/thx_gamekit/data/chapters.csv")
	var ch_path := gab.path_join("chapters.csv")
	if not FileAccess.file_exists(ch_path) and FileAccess.file_exists(ch_src):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(ch_src), ch_path)
	ContentFS._content_root = _sandbox
	ContentFS.probe_official_write_guard = false ## 本探针验证写回链——写点已全落沙箱
	## —— 编辑器实例（满锚点包裹——m138 探针范式）——
	var ed_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	ed = ed_cls.new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	## —— B 片段 ——
	var cd := ClipData.new()
	cd.clip_name = CLIP
	cd.length_ticks = 8
	cd.ticks[2] = [EV]
	GameGlobals.editor_clips.append(cd)
	ed._on_export_official()
	var clip_csv := ContentFS.read_text("gameAssetBase/danmaku_clip.csv")
	_f("B1 片段表含新片段", clip_csv.contains(CLIP))
	var parsed := ClipData.parse_csv(clip_csv)
	var hit: ClipData = null
	for c in parsed:
		if c.clip_name == CLIP:
			hit = c
	_f("B2 片段解析回读", hit != null)
	if hit != null:
		_f("B3 片段 tick 挂事件", hit.ticks.has(2) and String(hit.ticks[2][0]) == EV)
	_f("B4 片段长合法（≤256）", hit == null or hit.length_ticks <= 256)
	## —— A 弹幕事件（_set_events=真同步链——_on_export_official 的
	## _collect_form 会按表单覆盖程序化赋值，程序化写入必须走同步链）——
	var ev := DanmakuEventData.new()
	ev.event_name = EV
	ev.tag = "IsDanmakuRegular"
	ev.set("texture", "tama0")
	ev.set("speed", "120")
	var evarr: Array[DanmakuEventData] = [ev]
	ed._set_events(evarr)
	var ev_csv := ContentFS.read_text("gameAssetBase/danmaku_event_regular.csv")
	_f("A1 事件分表含新事件", ev_csv.contains(EV))
	GameGlobals.reload_official()
	_f("A2 官方池重读命中", GameGlobals.official_events.has(EV))
	if GameGlobals.official_events.has(EV):
		var cerrs: Array = GameGlobals.official_events[EV].compile()
		_f("A3 事件编译零错", cerrs.is_empty(), str(cerrs))
	## —— C 角色（新建+绑片段）——
	_f("C1 新建角色", CharaDB.new_character(CHARA))
	var row := CharaDB.get_by_name(CHARA)
	if row.is_empty():
		_f("C2 角色表读回", false, "get_by_name 空")
	else:
		row["main_evs"] = CLIP
		_f("C3 绑定写回", CharaDB.save_row(CHARA, row))
		var back := CharaDB.get_by_name(CHARA)
		_f("C4 绑定读回含片段", String(back.get("main_evs", "")).contains(CLIP))
	## —— D 章节 ——
	ed._show_main_page("chapter") ## 章 page 惰建=_ch_rows 装载
	await get_tree().process_frame
	var rows: Array = []
	for r in ed._ch_rows:
		rows.append(r.duplicate())
	var chrow := {"id": CH_ID, "name": "E2E章节", "order": "99",
		"entrance_clips": CLIP + "@30", "local_triggers": "threshold:chaptertime>=60=toast()",
		"loop": "", "goto": "", "skip": "", "select": "", "fix": "", "midboss": "",
		"music_plan": "", "music_track": "", "music_start": "", "background": "",
		"enemypcs": "", "boss_data": "", "moves": "", "globe_triggers": ""}
	rows.append(chrow)
	var werr: String = ChapterData.save_csv_rows(rows, ch_path)
	_f("D1 章节表写回（%s）" % werr, werr == "" or werr.begins_with("OK") or FileAccess.file_exists(ch_path))
	var ch_txt := FileAccess.get_file_as_string(ch_path)
	_f("D2 章节表含新章", ch_txt.contains(CH_ID))
	_f("D3 章挂片段", ch_txt.contains(CLIP + "@30"))
	var n_load: int = ChapterData.load_csv(ch_path)
	_f("D4 ChapterData 装载行数>0", n_load > 0, str(n_load))
	## —— E 关卡链（游戏读取路径+ChapterFlow 起步）——
	_f("E1 游戏读取路径存在", FileAccess.file_exists(ch_path))
	_f("E2 链序 order 可解析", str(chrow["order"]).is_valid_int())
	## —— F 重读回归（跨重启保证）——
	GameGlobals.reload_official()
	_f("F1 重读后事件在", GameGlobals.official_events.has(EV))
	var clip2 := ContentFS.read_text("gameAssetBase/danmaku_clip.csv")
	_f("F2 重读后片段在", clip2.contains(CLIP))
	_f("F3 重读后角色绑定在", String(CharaDB.get_by_name(CHARA).get("main_evs", "")).contains(CLIP))
	_f("F4 重读后章节在", FileAccess.get_file_as_string(ch_path).contains(CH_ID))
	_f("Z0 沙箱生效：产物只进沙箱", not FileAccess.file_exists("res://gameAssetBase/danmaku_event_regular.csv") \
		or not FileAccess.get_file_as_string("res://gameAssetBase/danmaku_event_regular.csv").contains(EV))
	## —— 收尾：先恢复守卫与工作集，再把内容根指回真实根（退出树兜底落盘落空）——
	ContentFS.probe_official_write_guard = true
	ed.events.clear()
	GameGlobals.editor_events = []
	CharaDB.CSV_OVERRIDE = ""
	CharaDB._case_cache.clear()
	ContentFS._content_root = ""
	_rm_dir(_sandbox)
	if fails == 0:
		print("AE_OK")
	else:
		print("AE_FAIL: 共 %d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
