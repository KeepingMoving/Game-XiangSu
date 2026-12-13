extends RefCounted
## 使用独立版本和路径。二进制只反序列化值类型，保留 RNG 整数与向量精度。
const VERSION := "WJ_LIFE/1"
const LIMIT := 4194304

static func _sum(buf: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(buf)
	return h.finish().hex_encode()

static func valid(s: Dictionary, base: Dictionary) -> bool:
	for k in base:
		if not s.has(k) or typeof(s[k])!=typeof(base[k]):
			return false
	if s.day<1 or s.elapsed<0 or s.elapsed>=2160 or not is_finite(s.elapsed): return false
	if not s.position.is_finite() or not is_finite(s.yaw) or not is_finite(s.pitch): return false
	if s.signs.size()!=2 or s.signs[0]==s.signs[1]: return false
	for id in s.signs:
		if not id is int or id<1 or id>8: return false
	var sum := 0
	for r in s.receipts.values():
		if not r is Dictionary or not r.get("gain") is int or r.gain<1 or r.gain>10: return false
		sum += r.gain
	return sum==s.total and s.total>=s.balance and s.balance>=0

static func read_one(path: String, base: Dictionary) -> Dictionary:
	if not FileAccess.file_exists(path): return {"error":ERR_FILE_NOT_FOUND}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file: return {"error":ERR_CANT_OPEN}
	if file.get_length()>LIMIT: return {"error":ERR_FILE_CORRUPT}
	var header := file.get_line()
	if header != VERSION:
		return {"error":ERR_FILE_UNRECOGNIZED if header.begins_with("WJ_LIFE/") else ERR_FILE_CORRUPT}
	var checksum := file.get_line()
	var data := file.get_buffer(file.get_length()-file.get_position())
	file.close()
	if data.is_empty() or _sum(data)!=checksum: return {"error":ERR_FILE_CORRUPT}
	var saved: Variant = bytes_to_var(data)
	if not saved is Dictionary or not valid(saved,base): return {"error":ERR_FILE_CORRUPT}
	return {"error":OK,"state":saved}

static func load_file(path: String, base: Dictionary) -> Dictionary:
	var result := read_one(path,base)
	if not result.error in [ERR_FILE_NOT_FOUND,ERR_FILE_CORRUPT]: return result
	var prev := read_one(path+".bak",base)
	if prev.error==OK:
		prev.backup = true
		return prev
	return prev if result.error==ERR_FILE_NOT_FOUND else result

static func _write(path: String, s: Dictionary, base: Dictionary) -> Error:
	var bytes := var_to_bytes(s)
	if bytes.is_empty() or bytes.size()+100>LIMIT: return ERR_INVALID_DATA
	var f := FileAccess.open(path,FileAccess.WRITE)
	if not f: return FileAccess.get_open_error()
	f.store_line(VERSION)
	f.store_line(_sum(bytes))
	f.store_buffer(bytes)
	f.flush()
	var error := f.get_error()
	f.close()
	if error!=OK: return error
	return read_one(path,base).error

static func commit(path: String, s: Dictionary, base: Dictionary) -> Error:
	if not valid(s,base): return ERR_INVALID_DATA
	var previous := read_one(path,base)
	if previous.error in [ERR_FILE_UNRECOGNIZED,ERR_CANT_OPEN]: return previous.error
	var absolute := ProjectSettings.globalize_path(path)
	var err := DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	if err!=OK: return err
	err = _write(absolute+".new",s,base)
	if err!=OK: return err
	if previous.error==OK:
		err = _write(absolute+".bak.new",previous.state,base)
		if err==OK: err = DirAccess.rename_absolute(absolute+".bak.new",absolute+".bak")
		if err!=OK: return err
	return DirAccess.rename_absolute(absolute+".new",absolute)
