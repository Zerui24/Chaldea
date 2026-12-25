extends RefCounted

const LIMIT = 24 * 1024 * 1024
const MAX_PIXELS = 16777216
var archives = {}
var entries = {}
var problems = []
var files_seen = 0
var reads = 0
var stack = []
var regex = RegEx.new()
var numbered = RegEx.new()
var atlas = RegEx.new()
var paths = []

func _init():
	regex.compile("(?i)^(?:svt[_-]?)?([0-9]{5,10})[_-]([0-9]{1,5})(?:[_-](?:full|card))?$")
	numbered.compile("(?i)^(?:no[. _-]*)?([0-9]{1,4})[_-]([0-9]{1,4})(?:[_-]full)?$")
	atlas.compile("(?i)^([0-9]{5,10})([ab])@([12])$")

static func base_dir():
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join("../release/Servants").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("Servants")

func clear():
	for archive in archives.values(): archive.close()
	archives.clear()
	entries.clear()
	problems.clear()
	paths.clear()
	stack.clear()
	files_seen = 0
	reads = 0

func report(why):
	if problems.size() < 4096: problems.append(why)
	if problems.size() <= 6: push_warning("[Servants] " + why)

func directory(path):
	var f = FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 22: return {}
	var size = f.get_length()
	var tail = mini(size, 65557)
	f.seek(size - tail)
	var bytes = f.get_buffer(tail)
	var e = bytes.size() - 22
	while e >= 0:
		if bytes.decode_u32(e) == 101010256 and bytes.decode_u16(e + 20) == bytes.size() - e - 22: break
		e -= 1
	if e < 0 or bytes.decode_u16(e + 4) != 0 or bytes.decode_u16(e + 6) != 0: return {}
	var start = bytes.decode_u32(e + 16)
	var length = bytes.decode_u32(e + 12)
	var count = bytes.decode_u16(e + 10)
	if count == 65535 or start + length > size or length > 32 * 1024 * 1024: return {}
	f.seek(start)
	var index = f.get_buffer(length)
	var cursor = 0
	var lookup = {}
	for i in count:
		if cursor + 46 > index.size() or index.decode_u32(cursor) != 33639248: return {}
		var n = index.decode_u16(cursor + 28)
		var stop = cursor + 46 + n + index.decode_u16(cursor + 30) + index.decode_u16(cursor + 32)
		if stop > index.size(): return {}
		var raw = index.slice(cursor + 46, cursor + 46 + n)
		var name = raw.get_string_from_utf8()
		var flags = index.decode_u16(cursor + 8)
		var method = index.decode_u16(cursor + 10)
		var uncompressed = index.decode_u32(cursor + 24)
		var compressed = index.decode_u32(cursor + 20)
		var safe = not (flags & 1) and method in [0, 8] and uncompressed > 0 and uncompressed <= LIMIT and compressed <= LIMIT + 65536
		if lookup.has(name): safe = false
		lookup[name] = uncompressed if safe else 0
		cursor = stop
	return lookup

func scan(folder, selected = []):
	clear()
	var list = []
	if DirAccess.dir_exists_absolute(folder):
		for name in DirAccess.get_files_at(folder):
			if name.get_extension().to_lower() == "zip": list.append(folder.path_join(name))
	for file in selected:
		if file is String and file.get_extension().to_lower() == "zip" and file not in list: list.append(file)
	list.sort()
	for path in list:
		var info = directory(path)
		if info.is_empty():
			report(path.get_file() + " 无法读取目录，请使用普通 ZIP 或解压到 Servants")
			continue
		var reader = ZIPReader.new()
		if reader.open(path) != OK:
			report(path.get_file() + " 无法打开")
			continue
		archives[path] = reader
		paths.append(path)
		var ordered = reader.get_files()
		ordered.sort()
		for key in ordered:
			if not is_picture(key): continue
			if not info.get(key, 0):
				report(path.get_file() + " / " + key + " 过大、重名、加密或格式不支持")
				continue
			stack.append([key, path])
	if DirAccess.dir_exists_absolute(folder): walk(folder, 0)

func walk(dir, depth):
	if depth > 6: return
	var access = DirAccess.open(dir)
	if not access: return
	for sub in DirAccess.get_directories_at(dir):
		if sub.begins_with(".") or sub == "__MACOSX" or access.is_link(sub): continue
		walk(dir.path_join(sub), depth + 1)
	for key in DirAccess.get_files_at(dir):
		if is_picture(key) and not access.is_link(key): stack.append([dir.path_join(key), ""])

func is_picture(s):
	return not s.contains("__MACOSX/") and not s.get_file().begins_with(".") and s.get_extension().to_lower() in ["png", "webp", "jpg", "jpeg"]

func identify(path, by_number):
	var key = path.replace("\\", "/")
	var stem = key.get_file().get_basename()
	var hit = regex.search(stem)
	if hit: return [hit.get_string(1).to_int(), hit.get_string(2).to_int()]
	hit = atlas.search(stem)
	if hit: return [hit.get_string(1).to_int(), (2 if hit.get_string(2).to_lower() == "b" else 0) + hit.get_string(3).to_int()]
	hit = numbered.search(stem)
	if hit: return [by_number.get(int(hit.get_string(1)), -1), int(hit.get_string(2))]
	var dir = key.get_base_dir().get_file()
	var idx = stem.trim_suffix("_full")
	if dir.is_valid_int() and idx.is_valid_int():
		return [int(dir) if dir.length() >= 5 else by_number.get(int(dir), -1), int(idx)]
	return []

func register(path, archive):
	var tag = "local:" + str(entries.size())
	entries[tag] = [path, archive]
	return tag

func load_image(tag):
	if not entries.has(tag): return null
	var p = entries[tag]
	var raw = PackedByteArray()
	if p[1] != "":
		if not archives.has(p[1]): return null
		raw = archives[p[1]].read_file(p[0])
	else:
		var f = FileAccess.open(p[0], FileAccess.READ)
		if not f or f.get_length() > LIMIT: return null
		raw = f.get_buffer(f.get_length())
	reads += 1
	if raw.size() < 26 or raw.size() > LIMIT: return null
	if raw[0] == 137 and raw[1] == 80:
		var w = 0
		var h = 0
		for i in 4:
			w = (w << 8) + raw[16 + i]
			h = (h << 8) + raw[20 + i]
		if w > 8192 or h > 8192 or w * h > MAX_PIXELS or w * h < 1: return null
	var image = Image.new()
	var err = ERR_INVALID_DATA
	match p[0].get_extension().to_lower():
		"png": err = image.load_png_from_buffer(raw)
		"jpg", "jpeg": err = image.load_jpg_from_buffer(raw)
		"webp": err = image.load_webp_from_buffer(raw)
	if err != OK or image.is_empty() or image.get_width() * image.get_height() > MAX_PIXELS: return null
	if image.get_width() > 1536 or image.get_height() > 2200:
		var factor = minf(1536.0 / image.get_width(), 2200.0 / image.get_height())
		image.resize(maxi(1, int(factor * image.get_width())), maxi(1, int(factor * image.get_height())), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
