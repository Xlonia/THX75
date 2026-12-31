# -*- coding: utf-8 -*-
## m212 探针加固补丁（I17b 注册半径优先／I17h 方向边界与角色命题）——按协议⑰用 Write 落盘再运行
import sys
sys.stdout.reconfigure(encoding="utf-8")
p = r'D:\Hyomumoene\game\th75\Tests\flow_mount_probe.gd'
s = open(p, encoding='utf-8').read()
T = '\t'
BS = '\\'  # 单个反斜杠
reps = [
    (T*3 + 'and arena._dsel_run_radius("spellrange()", {}) == "radius(50)" ' + BS + '\n',
     T*3 + 'and arena._dsel_run_radius("spellrange()", {}) == "radius(50)" ' + BS + '\n'
     + T*3 + 'and arena._dsel_run_radius("spellrange()", {"svg": {"r": 66.0}, "r": 80.0}) == "radius(66)" ' + BS + '\n'),
    (T*2 + 'var i17_h4 := int(i17_en.get_meta("_ct_directc", -9)) == 12\n',
     T*2 + 'var i17_h4 := int(i17_en.get_meta("_ct_directc", -9)) == 12\n'
     + T*2 + 'i17_en.set_meta("_ct_last_pos", i17_en.position)\n'
     + T*2 + 'i17_en.position = Vector2(310, 301)\n'
     + T*2 + 'arena._ct_directc_track(i17_en)\n'
     + T*2 + 'var i17_h6: bool = int(i17_en.get_meta("_ct_directc", -9)) == 0 ## 右偏下 5.7°——仍在第 0 份（-11.25°~11.25°）\n'
     + T*2 + 'i17_en.position = Vector2(300, 300)\n'),
    (T*2 + 'var i17_h5: bool = int(i17_en.get_meta("_ct_directc", -9)) == 2 and i17_hv.has("directc")',
     T*2 + 'var i17_h7: bool = arena._ct_cond_ok(i17_en, "directc==2") and not arena._ct_cond_ok(i17_en, "directc==0")\n'
     + T*2 + 'var i17_h5: bool = int(i17_en.get_meta("_ct_directc", -9)) == 2 and i17_hv.has("directc")'),
    (T*2 + '_ck(i17_h1 and i17_h2 and i17_h3 and i17_h4 and i17_h5, "I17h directc 运动方向：右 0·上 4·左 8·下 12·45°=2；进条件语境/取参（%s%s%s%s%s·语境=%s）" % [\n'
     + T*3 + 'str(i17_h1), str(i17_h2), str(i17_h3), str(i17_h4), str(i17_h5), str(i17_hv.get("directc", "?"))])',
     T*2 + '_ck(i17_h1 and i17_h2 and i17_h3 and i17_h4 and i17_h5 and i17_h6 and i17_h7, "I17h directc 运动方向：右 0·上 4·左 8·下 12·45°=2·右偏下 5.7°=0；进条件语境/取参/角色命题（%s%s%s%s%s%s%s·语境=%s）" % [\n'
     + T*3 + 'str(i17_h1), str(i17_h2), str(i17_h3), str(i17_h4), str(i17_h5), str(i17_h6), str(i17_h7), str(i17_hv.get("directc", "?"))])'),
    ('"I17b spellrange()=符卡登记范围（svgresign 注册半径→档位半径→50）；纯范围判据（实得 %s／%s）"',
     '"I17b spellrange()=符卡登记范围（svgresign 注册半径→档位半径→50）；纯范围判据（实得 %s／%s／%s）"'),
    (T*3 + 'arena._dsel_run_radius("spellrange()", {"r": 150.0}), arena._dsel_run_radius("spellrange().older(30)", {"r": 80.0})])',
     T*3 + 'arena._dsel_run_radius("spellrange()", {"r": 150.0}), arena._dsel_run_radius("spellrange().older(30)", {"r": 80.0}), arena._dsel_run_radius("spellrange()", {"svg": {"r": 66.0}, "r": 80.0})])'),
]
for a, b in reps:
    assert s.count(a) == 1, a[:70]
    s = s.replace(a, b)
open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('ok')
