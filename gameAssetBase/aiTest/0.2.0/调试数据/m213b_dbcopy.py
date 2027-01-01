# -*- coding: utf-8 -*-
## m213：安全拷贝 ZCode 会话库到工程外（原库正被写入，cp 可能拷出截断件——这里拷完比对字节数，不一致就重试）
import io, os, shutil, sqlite3, sys, time
sys.stdout.reconfigure(encoding="utf-8")
SRC = r"C:\Users\LENOVO\.zcode\cli\db"
DST = r"D:\Hyomumoene\game\_m213b_scratch\dbcopy"
os.makedirs(DST, exist_ok=True)
ok = False
for attempt in range(6):
	shutil.rmtree(DST, ignore_errors=True)
	os.makedirs(DST, exist_ok=True)
	for fn in os.listdir(SRC):
		if fn.startswith("db.sqlite"):
			with io.open(os.path.join(SRC, fn), "rb") as fsrc, io.open(os.path.join(DST, fn), "wb") as fdst:
				while True:
					b = fsrc.read(1 << 20)
					if not b:
						break
					fdst.write(b)
	sizes_ok = True
	for fn in os.listdir(SRC):
		if fn.startswith("db.sqlite"):
			a, b = os.path.getsize(os.path.join(SRC, fn)), os.path.getsize(os.path.join(DST, fn))
			print("  %s 原=%d 拷=%d %s" % (fn, a, b, "OK" if a == b else "MISMATCH"))
			sizes_ok = sizes_ok and (abs(a - b) < 1 << 20)  ## wal 在拷贝期间仍可能增长
	main_ok = os.path.getsize(os.path.join(DST, "db.sqlite")) == os.path.getsize(os.path.join(SRC, "db.sqlite"))
	if sizes_ok and main_ok:
		ok = True
		break
	time.sleep(3)
print("COPY_OK" if ok else "COPY_BAD")
if ok:
	con = sqlite3.connect("file:%s?mode=ro" % os.path.join(DST, "db.sqlite").replace("\\", "/"), uri=True)
	n = con.execute("select count(*) from session").fetchone()[0]
	m = con.execute("select count(*) from message where session_id like 'sess_8ffa0a13%'").fetchone()[0]
	print("sessions=%d th75_main_messages=%d" % (n, m))
	con.close()
sys.exit(0 if ok else 1)
