extends Node
## MenCap · 单位上限解锁（独立版 v1.1）
##
## 只做一件事：把 Defilade 试玩版的单位上限从默认 120 改成你要的数字。
## 不包含任何第三方代码，只依赖游戏自己的 men_cap.gd。
##
## 原理：
##   res://scripts/logistics/men_cap.gd 里有一个类 MenCap，默认上限是 const DEMO = 120。
##   limit() / set_limit() 是【静态】方法，上限存在类级位置 —— 不在场景树里，遍历找不到实例。
##   所以直接对脚本对象调用即可，不需要 new()。
##
## 版本适配（v1.1 加的）：
##   1. 启动时做一次身份校验：脚本在不在、两个方法在不在、DEMO 常量在不在。
##   2. 校验不通过只报一次，之后静默 —— 不会每次切场景刷屏。
##   3. 写入后回读确认，读回值不等于请求值就明说没生效。
##   4. 把游戏自带的默认上限（DEMO）打进日志，便于对账。
##
## 配置：同目录 mod.cfg 里写 cap=240

const TAG := "[mencap]"
const SCRIPT_PATH := "res://scripts/logistics/men_cap.gd"
const DEFAULT_CAP := 240
const MIN_CAP := 1
const MAX_CAP := 5000
const METHOD_STATIC := 64        ## Godot 方法标志位：静态方法

var _cfg := {}
var _cap_scr: Script = null      ## 校验通过后的脚本对象
var _broken := ""                ## 非空 = 已停用，原因在此
var _game_default := -1          ## 游戏自带的 const DEMO
var _last_scene := 0
var _applied := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cfg = _load_cfg()
	print("%s 已加载：目标上限 %d" % [TAG, _cap_value()])
	_apply("启动")


func _process(_delta: float) -> void:
	# 场景切换时补一次：从主菜单进对局，或对局重开
	var sc := get_tree().current_scene
	if sc == null:
		return
	var id := sc.get_instance_id()
	if id == _last_scene:
		return
	_last_scene = id
	_apply("进入新场景")


# ---------------------------------------------------------------- 配置
func _load_cfg() -> Dictionary:
	var out := {}
	var base := ""
	var scr := get_script() as Script
	if scr != null:
		base = scr.resource_path.get_base_dir()
	if base.is_empty():
		return out
	var p := base.path_join("mod.cfg")
	if not FileAccess.file_exists(p):
		return out
	for line in FileAccess.get_file_as_string(p).split("\n"):
		var s := line.strip_edges()
		if s.is_empty() or s.begins_with(";") or s.begins_with("#"):
			continue
		var eq := s.find("=")
		if eq < 0:
			continue
		out[s.substr(0, eq).strip_edges()] = s.substr(eq + 1).strip_edges()
	return out


func _cap_value() -> int:
	var n := int(str(_cfg.get("cap", str(DEFAULT_CAP))))
	return clampi(n, MIN_CAP, MAX_CAP)


# ---------------------------------------------------------------- 校验（只做一次）
func _check() -> Script:
	if _cap_scr != null:
		return _cap_scr
	if not _broken.is_empty():
		return null

	if not ResourceLoader.exists(SCRIPT_PATH):
		_stop("读不到 %s —— 游戏可能改版了" % SCRIPT_PATH)
		return null

	var scr := load(SCRIPT_PATH) as Script
	if scr == null:
		_stop("%s 不是可用的脚本" % SCRIPT_PATH)
		return null

	var has_limit := _find_method(scr, "limit") >= 0
	var has_set := _find_method(scr, "set_limit") >= 0
	if not has_limit or not has_set:
		_stop("men_cap.gd 里找不到 limit/set_limit —— 游戏可能改版了")
		return null

	# 身份校验：常量表里应该有 DEMO。缺了只警告，不拦 ——
	# 因为真正决定成败的是 set_limit 能否写进去（下面会回读验证）。
	var cmap: Dictionary = {}
	var raw = scr.call(&"get_script_constant_map")
	if raw is Dictionary:
		cmap = raw
	if cmap.has("DEMO"):
		_game_default = int(cmap["DEMO"])
		print("%s 校验通过：游戏自带默认上限 DEMO = %d，方法 limit/set_limit 都在" % [TAG, _game_default])
	else:
		print("%s 提示：men_cap.gd 里没有 DEMO 常量，但 limit/set_limit 都在，继续尝试" % TAG)

	_cap_scr = scr
	return scr


func _find_method(scr: Script, want: String) -> int:
	# 返回方法标志位；找不到返回 -1
	for m in scr.call(&"get_script_method_list"):
		if String(m.get("name", "")) == want:
			return int(m.get("flags", 0))
	return -1


func _stop(reason: String) -> void:
	_broken = reason
	print("%s 已停用：%s" % [TAG, reason])
	print("%s 之后不再尝试，也不会重复报错。把 cap 改回游戏原值或更新本 mod 即可。" % TAG)


# ---------------------------------------------------------------- 读写
func _read_limit(scr: Script) -> int:
	if (_find_method(scr, "limit") & METHOD_STATIC) != 0:
		return int(scr.call(&"limit"))
	# 不是静态就退回实例调用
	var inst = scr.new()
	if inst == null:
		return -1
	return int(inst.call(&"limit"))


func _write_limit(scr: Script, n: int) -> bool:
	if (_find_method(scr, "set_limit") & METHOD_STATIC) != 0:
		scr.call(&"set_limit", n)
		return true
	var inst = scr.new()
	if inst == null:
		return false
	inst.call(&"set_limit", n)
	return true


# ---------------------------------------------------------------- 应用
func _apply(why: String) -> void:
	var scr := _check()
	if scr == null:
		return

	var want := _cap_value()
	var before := _read_limit(scr)
	if before < 0:
		_stop("读不到当前上限 —— 游戏可能改版了")
		return

	if not _write_limit(scr, want):
		_stop("无法调用 set_limit —— 游戏可能改版了")
		return

	# 回读确认：读回来的就是游戏自己会用的值
	var after := _read_limit(scr)
	if after == want:
		_applied += 1
		print("%s %s：%d → %d 已生效（第 %d 次）" % [TAG, why, before, after, _applied])
	else:
		print("%s %s：未能生效。改前 %d，请求 %d，读回 %d" % [TAG, why, before, want, after])
