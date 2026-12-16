extends Node
## tex_identity_probe —— 【m204 贴图幂等】弹幕材质解析必须"同材质同实例"的永久回归（20261216）
## 背景：m129c（开发环境内容根=项目根→内置文件解析成磁盘绝对路径）+ m129e（resolve 改走
## ContentFS.load_texture）叠加后，开发环境每颗弹的 setup 都重新解码一张新 ImageTexture。
## 弹幕渲染分组（_by_tex）/DDM 纹理槽（_ddm_tex_slots）/MultiMesh 缓存（_mm_cache）全以
## 贴图对象为键 → 实测 400 弹=400 组、254 槽被同一材质灌满后 146 颗回落圆盘兜底、
## 生成 5.2ms 一发、绘制遍 34ms。kit 自带 Tests/flow_probe C 段（tex 按引用比较）自那时起
## 一直失败，但不在 th75 回归集内——本探针把它钉进常规回归。
## A. resolve 幂等：同材质两次=同一实例；大小写变体同实例；重扫后仍可用；缺材质兜底同实例
## B. 真实 arena 铺弹：N 弹同材质=1 个贴图对象、DDM 槽不逐弹增长、无圆盘兜底、
##    渲染分组=1、MultiMesh 缓存不逐弹增长
## C. inverse 换事件后 tex 与 resolve(新事件材质) 同实例（flow_probe C 段同款断言）
## D. 三种材质=3 个贴图对象/3 组/槽表 +3
## 【跑法】godot --headless --path . res://Tests/tex_identity_probe.tscn → TEXID_DONE fails=N
const N_SAME := 300
var _fails: PackedStringArray = []

func _fail(msg: String) -> void:
	_fails.append(msg)
	print("TEXID_FAIL: ", msg)

func _ck(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _ready() -> void:
	var arena: Node2D = load("res://scenes/battle_arena.tscn").instantiate()
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.set_physics_process(false)
	arena.set_process(false)
	if arena.pause_panel != null:
		arena.pause_panel.visible = false
	## ---------- A resolve 幂等 ----------
	var a: Texture2D = DanmakuTex.resolve("tama0")
	var b: Texture2D = DanmakuTex.resolve("tama0")
	_ck(a != null, "A1 resolve(tama0) 非空")
	_ck(a == b, "A2 同材质两次 resolve=同一实例（逐弹独立贴图回归）")
	_ck(a.get_size() == Vector2(16, 16), "A3 tama0=16×16 真材质（非 8×8 白圆兜底；实测 %s）" % str(a.get_size()))
	_ck(DanmakuTex.resolve("TAMA0") == a, "A4 大小写变体同实例")
	DanmakuTex.invalidate_scan()
	var c: Texture2D = DanmakuTex.resolve("tama0")
	_ck(c != null and c.get_size() == a.get_size(), "A5 重扫后仍解析（大小一致）")
	var f1: Texture2D = DanmakuTex.resolve("__texid_no_such_material__")
	var f2: Texture2D = DanmakuTex.resolve("__texid_no_such_material__")
	_ck(f1 != null and f1 == f2, "A6 缺材质白圆兜底同实例（无材质弹可同组渲染）")
	## ---------- B 真实 arena 铺弹 ----------
	var src: BattleEntity = null
	for e in arena.entities:
		if e is BattleEntity and not (e as BattleEntity).dead and (e as BattleEntity).side != 0:
			src = e
			break
	if src == null:
		for e in arena.entities:
			if e is BattleEntity and not (e as BattleEntity).dead:
				src = e
				break
	_ck(src != null, "B0 探针前提：敌方实体在位")
	var ev: DanmakuEventData = null
	for k in THXKit.official_events:
		var cand: DanmakuEventData = THXKit.official_events[k]
		if cand.tag != DanmakuEventData.TAG_LASER:
			ev = cand
			break
	_ck(ev != null, "B0 探针前提：官方非激光事件在位")
	if src == null or ev == null:
		_finish()
		return
	_ck(DanmakuTex.resolve(ev.texture) == DanmakuTex.resolve(ev.texture), "B0 事件材质 resolve 幂等")
	var slots0: int = arena._ddm_tex_slots.size()
	var mm0: int = arena._mm_cache.size()
	for i in N_SAME:
		arena._spawn_bullet(ev, Vector2(100 + (i % 20) * 8, 100 + int(i / 20.0) * 8), 0, src)
	var distinct: Dictionary = {}
	var mine := 0
	var slot0 := 0
	for b0 in arena.bullets:
		var bl: Bullet = b0
		if bl == null or bl.ev != ev:
			continue
		mine += 1
		distinct[bl.tex] = true
		if bl.tex_slot == 0:
			slot0 += 1
	_ck(mine == N_SAME, "B1 铺弹 %d（实测 %d）" % [N_SAME, mine])
	_ck(distinct.size() == 1, "B2 %d 弹同材质=1 个贴图对象（实测 %d）" % [N_SAME, distinct.size()])
	_ck(distinct.has(DanmakuTex.resolve(ev.texture)), "B3 弹上贴图就是 resolve(材质) 那一个实例")
	_ck(slot0 == 0, "B4 无弹回落圆盘兜底 tex_slot=0（实测 %d 颗——DDM 槽被灌满的症状）" % slot0)
	_ck(arena._ddm_tex_slots.size() - slots0 <= 1, "B5 DDM 纹理槽至多 +1（实测 +%d）" % (arena._ddm_tex_slots.size() - slots0))
	arena.draw_bullet_mm(arena)
	_ck(arena._by_tex.size() == 1, "B6 渲染分组=1（实测 %d 组——逐弹一组=MultiMesh 批渲染失效）" % arena._by_tex.size())
	var grouped := 0
	for t in arena._by_tex:
		grouped += (arena._by_tex[t] as Array).size()
	_ck(grouped == mine, "B7 分组内弹数=铺弹数（全部在场内可见；实测 %d）" % grouped)
	_ck(arena._mm_cache.size() - mm0 <= 1, "B8 MultiMesh 缓存至多 +1（实测 +%d——逐弹增长=只增不减）" % (arena._mm_cache.size() - mm0))
	## ---------- C inverse ----------
	var pick: Bullet = null
	for b0 in arena.bullets:
		if b0 is Bullet and (b0 as Bullet).ev == ev:
			pick = b0
			break
	var ev2 := DanmakuEventData.new()
	ev2.event_name = "texid_inverse"
	ev2.texture = "knife"
	var cerrs: Array[String] = ev2.compile()
	_ck(cerrs.is_empty(), "C0 临时事件 compile 无错（%s）" % str(cerrs))
	var ninv: int = BulletOps.inverse([pick], ev2)
	_ck(ninv == 1, "C1 inverse 作用于 1（得 %d）" % ninv)
	_ck(pick.tex == DanmakuTex.resolve("knife"), "C2 inverse 后 tex 与 resolve(新事件材质) 同实例（flow_probe C 段同款）")
	## ---------- D 多材质 ----------
	var mats: Array[String] = ["tama0", "knife", "ammos0"]
	for mi in mats.size():
		var em := DanmakuEventData.new()
		em.event_name = "texid_m%d" % mi
		em.texture = mats[mi]
		em.compile()
		for i in 40:
			arena._spawn_bullet(em, Vector2(60 + (i % 10) * 14, 280 + (mi * 4 + int(i / 10.0)) * 12), 0, src)
	var dis_all: Dictionary = {}
	for b0 in arena.bullets:
		if b0 is Bullet:
			dis_all[(b0 as Bullet).tex] = true
	arena.draw_bullet_mm(arena)
	_ck(dis_all.size() == 3 and arena._by_tex.size() == 3,
		"D1 三种材质=3 个贴图对象/3 组（实测 对象 %d / 组 %d）" % [dis_all.size(), arena._by_tex.size()])
	_ck(arena._ddm_tex_slots.size() - slots0 <= 3, "D2 DDM 纹理槽至多 +3（实测 +%d）" % (arena._ddm_tex_slots.size() - slots0))
	_finish()

func _finish() -> void:
	print("TEXID_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)
