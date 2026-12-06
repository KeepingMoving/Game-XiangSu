extends RefCounted

const FORMAT_VERSION := 1

var wallet := 0
var ever_cleared := false
var last_error := ""
var ready := false

var _path := ""
var _had_file := false


func load_from(path: String) -> bool:
	ready = false
	last_error = ""
	_path = ProjectSettings.globalize_path(path)
	_had_file = false
	var config := ConfigFile.new()
	if not _read(config):
		return false
	wallet = config.get_value("profile", "wallet")
	ever_cleared = config.get_value("profile", "cleared")
	ready = true
	return true


## Read the latest balance before applying the reward. First clear and settlement
## are independent commits, so falling after the first commit still preserves it.
func commit(deposit: int, record_clear: bool) -> bool:
	if not ready:
		return false
	last_error = ""
	var config := ConfigFile.new()
	if not _read(config):
		return false
	var balance: int = config.get_value("profile", "wallet")
	var cleared: bool = config.get_value("profile", "cleared")
	var next_balance := balance + deposit
	if deposit < 0 or next_balance < balance:
		last_error = "账本金额超出范围。"
		return false
	if deposit > 0 or (record_clear and not cleared):
		config.set_value("profile", "wallet", next_balance)
		config.set_value("profile", "cleared", cleared or record_clear)
		var pending := _path + ".pending"
		var error := config.save(pending)
		if error == OK:
			error = DirAccess.rename_absolute(pending, _path)
		if error != OK:
			last_error = "写入账本失败：%s" % error_string(error)
			return false
		_had_file = true
	wallet = next_balance
	ever_cleared = cleared or record_clear
	return true


func _read(config: ConfigFile) -> bool:
	if _path.is_empty() or not DirAccess.dir_exists_absolute(_path.get_base_dir()) or DirAccess.dir_exists_absolute(_path):
		last_error = "账本路径不可用。"
		return false
	if not FileAccess.file_exists(_path):
		if _had_file:
			last_error = "当前账本已移走，请恢复文件后重试。"
			return false
		config.set_value("profile", "version", FORMAT_VERSION)
		config.set_value("profile", "wallet", 0)
		config.set_value("profile", "cleared", false)
		return true
	var error := config.load(_path)
	if error != OK:
		last_error = "读取账本失败：%s" % error_string(error)
		return false
	var version: Variant = config.get_value("profile", "version", -1)
	if typeof(version) != TYPE_INT or version != FORMAT_VERSION:
		last_error = "账本版本无法识别。"
		return false
	var balance: Variant = config.get_value("profile", "wallet", -1)
	var cleared: Variant = config.get_value("profile", "cleared", -1)
	if typeof(balance) != TYPE_INT or balance < 0 or typeof(cleared) != TYPE_BOOL:
		last_error = "账本中的货款或首通记录无效。"
		return false
	_had_file = true
	return true
