# -*- coding: utf-8 -*-
"""export_content.py —— 部署侧统一导出游戏数据（作者裁定 20261129：
"部署侧统一导出游戏数据，godot 导出其本体，两个大导出直接解压成为成品"）

产出（dist/ 下）：
  content/                  ← 游戏数据全量（玩家可直接改；直接放 exe 同级）
  content_default.zip       ← 同内容 zip（首启自动解压模板——放 exe 同级）
用法：
  python -I Tools/export_content.py            # 采集→dist/content/ + dist/content_default.zip
  python -I Tools/export_content.py --outdir X # 自定义输出目录
范围（作者批复"外置全部"）：
  gameAssetBase/**（关卡/角色/弹幕/规则/素材——含 csv/gd/txt/json/png/wav/ogg）
  addons/thxgamekit/music/**（音乐——外置批复）
  mods/**（.thx 包——空则建目录）
排除：.import/.godot/调试数据/aiTest（开发态产物）
"""
import io, os, sys, zipfile, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'dist')
INCLUDE = [
    ('gameAssetBase', ['*.csv', '*.gd', '*.txt', '*.json', '*.png', '*.PNG', '*.bmp', '*.BMP', '*.ico', '*.cur', '*.wav', '*.ogg', '*.ogv', '*.mid']),
    ('Players', ['*.png', '*.PNG']),  ## 角色立绘（res://Players/Battle/Chars——CharaTex DATA_BASE）
    ('addons/thxgamekit/music', ['*.ogg', '*.wav', '*.OGG', '*.WAV']),
    ('mods', ['*.thx', '*.thxp', '*.thxe']),
]
EXCLUDE_DIRS = {'.godot', 'aiTest', '调试数据', '__pycache__'}
KEEP_DIRS = ['gameAssetBase', 'Players', 'addons/thxgamekit/music', 'mods']


def collect(out_root):
    n = 0
    for src, pats in INCLUDE:
        s = os.path.join(ROOT, src)
        if not os.path.isdir(s):
            os.makedirs(os.path.join(out_root, src), exist_ok=True)
            continue
        for dirpath, dirnames, filenames in os.walk(s):
            dirnames[:] = [d for d in dirnames if d not in EXCLUDE_DIRS]
            for fn in filenames:
                if any(fn.endswith(p.lstrip('*')) for p in pats):
                    rel = os.path.relpath(os.path.join(dirpath, fn), ROOT)
                    dst = os.path.join(out_root, rel)
                    os.makedirs(os.path.dirname(dst), exist_ok=True)
                    shutil.copy2(os.path.join(dirpath, fn), dst)
                    n += 1
    # 空文件夹占位（作者裁定"空文件夹，方便玩家导入"）
    for k in KEEP_DIRS:
        os.makedirs(os.path.join(out_root, k), exist_ok=True)
    # .keep 标记（ensure_template 判据——但玩家版 content/ 由 zip 解压产生时
    # zip 内含 .keep=已初始化态）
    kp = os.path.join(out_root, '.keep')
    if not os.path.exists(kp):
        io.open(kp, 'w').write('initialized')
        n += 1
    return n


def main():
    out = OUT
    if '--outdir' in sys.argv:
        out = sys.argv[sys.argv.index('--outdir') + 1]
    cdir = os.path.join(out, 'content')
    if os.path.isdir(cdir):
        shutil.rmtree(cdir)
    n = collect(cdir)
    # content_default.zip（首启自动解压源——放 exe 同级）
    zpath = os.path.join(out, 'content_default.zip')
    if os.path.exists(zpath):
        os.remove(zpath)
    with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as z:
        for dirpath, dirnames, filenames in os.walk(cdir):
            for fn in filenames:
                full = os.path.join(dirpath, fn)
                rel = os.path.relpath(full, cdir)
                z.write(full, rel.replace('\\', '/'))
    print('OK 导出 %d 文件 → %s（content/ + content_default.zip）' % (n, out))
    print('部署：解压 godot 导出物后，把 content/ 与 content_default.zip 放 TH75.exe 同级')


if __name__ == '__main__':
    main()
