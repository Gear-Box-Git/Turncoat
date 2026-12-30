class_name BenchReport
extends RefCounted
## The numbers of one Benchmark run: worked out, put in words and saved. The text
## names the hardware and nothing about whoever owns it.

const FILE := "user://benchmark.txt"

static var first_s := 0.0 ## how long the start page showed shaders; Boot fills it in
static var _latest := {}

var load_s := 0.0
var steps := {} ## what the loading went on: name -> seconds
var stutters := 0 ## pipelines a frame had to wait for
var made := 0 ## all pipelines made during the run
var _names: Array[String] = []
var _frames: Array[PackedFloat32Array] = []
var _gpu := PackedFloat32Array()
var _cpu := PackedFloat32Array()


## Empty before the first run. Keys: fps_avg, fps_low, worst_ms, gpu_ms, load_s, first_s, steps, stutters, made,
## gpu, driver, cpu, system, width, height, quality, scale, parts [{name, fps_avg, fps_low, worst_ms}],
## suggest_quality, suggest_scale, suggest_text, version, saved_to (a bare file name).
static func latest() -> Dictionary:
	return _latest


func begin(part: String) -> void:
	_names.append(part)
	_frames.append(PackedFloat32Array())


func add(ms: float, gpu: float, cpu: float) -> void:
	_frames[-1].append(ms)
	_gpu.append(gpu)
	_cpu.append(cpu)


## {fps_avg, fps_low, worst_ms}. fps_low: the slowest hundredth of the frames, on average.
static func sum(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty():
		return {"fps_avg": 0.0, "fps_low": 0.0, "worst_ms": 0.0}
	var s := ms.duplicate()
	s.sort()
	var total := 0.0
	for x in s:
		total += x
	var n := maxi(1, int(s.size() / 100.0))
	var slow := 0.0
	for x in s.slice(s.size() - n):
		slow += x
	return {"fps_avg": 1000.0 * s.size() / maxf(total, 0.001), "fps_low": 1000.0 * n / maxf(slow, 0.001), "worst_ms": s[-1]}


## The time nine frames in ten keep under.
static func busy(ms: PackedFloat32Array) -> float:
	if ms.is_empty():
		return 0.0
	var s := ms.duplicate()
	s.sort()
	return s[int((s.size() - 1) * 0.9)]


func finish(vp: Viewport) -> void:
	var all := PackedFloat32Array()
	var parts: Array[Dictionary] = []
	for i in _names.size():
		all.append_array(_frames[i])
		parts.append(sum(_frames[i]).merged({"name": _names[i]}))
	var driver := OS.get_video_adapter_driver_info()
	var size := (vp as Window).size if vp is Window else Vector2i(vp.get_visible_rect().size)
	var d := sum(all)
	d.merge({"parts": parts, "gpu_ms": busy(_gpu), "load_s": load_s, "first_s": first_s, "steps": steps, "stutters": stutters, "made": made,
		"gpu": RenderingServer.get_video_adapter_name(), "driver": " ".join(driver) if not driver.is_empty() else RenderingServer.get_video_adapter_api_version(),
		"cpu": OS.get_processor_name(), "system": OS.get_name(), "width": size.x, "height": size.y,
		"quality": int(Settings.get_v("quality")), "scale": float(Settings.get_v("render_scale")),
		"version": str(ProjectSettings.get_setting("application/config/version"))})
	advise(d, busy(all), busy(_gpu), busy(_cpu))
	_latest = d
	d.saved_to = FILE.get_file() if _save(text()) else ""


## Adds suggest_quality, suggest_scale and suggest_text.
static func advise(d: Dictionary, frame: float, gpu: float, cpu: float) -> void:
	var s := Quality.suggest(d.quality, d.scale, gpu if gpu > 0.0 else frame, 0.0)
	d.suggest_quality = s.quality
	d.suggest_scale = s.scale
	var n: String = Quality.NAMES[s.quality]
	if gpu > 0.0 and gpu < frame * 0.7 and frame > Quality.TARGET_MS:
		d.suggest_text = "The processor sets the pace here, so a lower quality helps only a little. %s suits the graphics card." % n
	elif s.scale < 1.0:
		d.suggest_text = "%s with sharpness at %d%% should come closest to 60 frames a second." % [n, roundi(s.scale * 100.0)]
	elif s.quality == d.quality and is_equal_approx(d.scale, 1.0):
		d.suggest_text = "%s is right for this computer." % n
	else:
		d.suggest_text = "%s should hold 60 frames a second here." % n


func text() -> String:
	var d := _latest
	if d.is_empty():
		return ""
	var out := PackedStringArray(["Turncoat %s benchmark" % d.version, "",
		"Graphics   %s" % d.gpu, "Driver     %s" % d.driver, "Processor  %s" % d.cpu, "System     %s" % d.system,
		"Picture    %d x %d, sharpness %d%%, quality %s" % [d.width, d.height, roundi(d.scale * 100.0), Quality.NAMES[d.quality]],
		"Start      %.1f s to prepare shaders; long only on the first start" % d.first_s,
		"Loading    %.1f s%s" % [d.load_s, _split(d.steps)], "", "%-20s %8s %8s %10s" % ["", "average", "1% low", "worst"]])
	for p: Dictionary in d.parts + [d.merged({"name": "All"})]:
		out.append("%-20s %8.1f %8.1f %7.1f ms" % [p.name, p.fps_avg, p.fps_low, p.worst_ms])
	out.append_array(["", "Graphics card busy for %.1f ms in a heavy frame" % d.gpu_ms if d.gpu_ms > 0.0 else "The driver does not say how long the graphics card was busy",
		"Shaders made on the way: %d; a frame waited for %d of them" % [d.made, d.stutters], "", d.suggest_text, ""])
	return "\n".join(out)


## ": city 2.1, people 0.4"
static func _split(s: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in s:
		out.append("%s %.1f" % [k, s[k]])
	return "" if out.is_empty() else ": " + ", ".join(out)


func _save(t: String) -> bool:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(t)
	return true
