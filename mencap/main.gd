extends Node
## MenCap · 单位上限解锁（独立版）
##
## 只做一件事：把 Defilade 试玩版的单位上限从默认 120 改成你要的数字。
## 不包含任何第三方代码，只依赖游戏自己的 men_cap.gd。
##
## 原理：
##   res://scripts/logistics/men_cap.gd 里有一个 RefCounted 类 MenCap，
##   默认上限是 const DEMO = 120。
##   它是 RefCounted 而不是 Node —— 所以不在场景树里，遍历永远找不到实例。
##   正确做法是自己 new 一个实例，调 set_limit(n)。
##   上限存在类级位置，写一次之后，游戏自己创建的实例读到的也是新值。
##
## 配置：同目录 mod.cfg 里写 cap=240

const TAG := "[mencap]"
const SCRIPT_PATH := "res://scripts/logistics/men_cap.gd"
const DEFAULT_CAP := 240
const MIN_CAP := 1
const MAX_CAP := 5000

var _cfg := {}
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


func _men_cap_script() -> GDScript:
	if not ResourceLoader.exists(SCRIPT_PATH):
		return null
	return load(SCRIPT_PATH) as GDScript


func _has_method(scr: Script, want: String) -> bool:
	for m in scr.call(&"get_script_method_list"):
		if String(m.get("name", "")) == want:
			return true
	return false


func _apply(why: String) -> void:
	var scr := _men_cap_script()
	if scr == null:
		print("%s 读不到 %s —— 游戏可能改版了" % [TAG, SCRIPT_PATH])
		return
	if not _has_method(scr, "set_limit") or not _has_method(scr, "limit"):
		print("%s men_cap.gd 里没有 limit/set_limit —— 游戏可能改版了" % TAG)
		return

	var want := _cap_value()
	var inst = scr.new()
	if inst == null:
		print("%s 无法实例化 men_cap.gd" % TAG)
		return

	var before := int(inst.call(&"limit"))
	inst.call(&"set_limit", want)

	# 用另一个全新实例回读：能读到新值，说明写进了类级位置，游戏自己也认
	var probe = scr.new()
	var after := int(probe.call(&"limit")) if probe != null else -1

	if after == want:
		_applied += 1
		print("%s %s：%d → %d 已生效（第 %d 次）" % [TAG, why, before, after, _applied])
	else:
		print("%s %s：未能生效。改前 %d，请求 %d，新实例读回 %d" % [TAG, why, before, want, after])
