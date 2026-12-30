class_name FrameKeeper
extends Node
## Lowers the sharpness of the city for a moment when the picture falls behind 60
## frames a second, and raises it again when there is room. The setting `hold_60`
## turns it on; `render_scale` stays the most it will use. Weather owns one.

const WINDOW := 24 ## frames looked at before each decision
const STEP := 0.1 ## every change makes new buffers, so few and large ones
const CALM := 4.0 ## seconds without trouble before going up again

var scale := 1.0

var _gpu: Array[float] = []
var _calm := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Settings.changed.connect(_on_setting)
	_on_setting("hold_60")


func _exit_tree() -> void:
	Settings.changed.disconnect(_on_setting)
	if scale < _top():
		Quality.set_scale(get_viewport(), int(Settings.get_v("quality")), _top())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


func _top() -> float:
	return float(Settings.get_v("render_scale"))


func _on_setting(key: String) -> void:
	if key not in ["hold_60", "render_scale", "quality", "fullscreen", "vsync"]:
		return
	var on: bool = Settings.get_v("hold_60") and DisplayServer.get_name() != "headless"
	set_process(on)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), on)
	_gpu.clear()
	_calm = 0.0
	scale = _top()
	Quality.set_scale(get_viewport(), int(Settings.get_v("quality")), scale)


func _process(dt: float) -> void:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_gpu.append(ms if ms > 0.0 else dt * 1000.0)
	_calm += dt
	if _gpu.size() < WINDOW:
		return
	_gpu.sort()
	var busy: float = _gpu[int(WINDOW * 0.8)]
	_gpu.clear()
	var to := next(scale, busy, _top(), _calm)
	if is_equal_approx(to, scale):
		return
	scale = to
	_calm = 0.0
	Quality.set_scale(get_viewport(), int(Settings.get_v("quality")), scale)


## Where the scale goes from here. busy: milliseconds a slow frame took; calm: seconds since the last change.
static func next(from: float, busy: float, top: float, calm: float) -> float:
	var room := Quality.TARGET_MS
	if busy > room * 0.97:
		return maxf(minf(Quality.MIN_SCALE, top), from - STEP * (2.0 if busy > room * 1.3 else 1.0))
	var up := minf(top, from + STEP)
	if calm > CALM and busy * (up * up) / (from * from) < room * 0.85:
		return up
	return from
