class_name Quality
extends RefCounted
## What each quality level spends, in one place. docs/PERFORMANCE.md counts it.
## 0 low and 1 medium are for graphics built into the processor, 2 high for a
## card like a GTX 1660, 3 very high for faster ones.

const LEVELS := [
	{"splits": 2, "reach": 40.0, "roofs": 80.0, "atlas": 2048, "soft": RenderingServer.SHADOW_QUALITY_HARD, "lamps": 0,
		"msaa": Viewport.MSAA_DISABLED, "ssaa": Viewport.SCREEN_SPACE_AA_FXAA, "aniso": Viewport.ANISOTROPY_2X, "lod": 5.0,
		"ssao": false, "glow": false, "ssr": 0, "ultra": false, "streaks": 1600, "rings": false},
	{"splits": 2, "reach": 60.0, "roofs": 110.0, "atlas": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "lamps": 0,
		"msaa": Viewport.MSAA_DISABLED, "ssaa": Viewport.SCREEN_SPACE_AA_FXAA, "aniso": Viewport.ANISOTROPY_4X, "lod": 3.0,
		"ssao": false, "glow": false, "ssr": 0, "ultra": false, "streaks": 2400, "rings": false},
	{"splits": 4, "reach": 110.0, "roofs": 110.0, "atlas": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "lamps": 2048,
		"msaa": Viewport.MSAA_2X, "ssaa": Viewport.SCREEN_SPACE_AA_DISABLED, "aniso": Viewport.ANISOTROPY_8X, "lod": 1.5,
		"ssao": true, "glow": true, "ssr": 28, "ultra": false, "streaks": 5200, "rings": true},
	{"splits": 4, "reach": 160.0, "roofs": 160.0, "atlas": 6144, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "lamps": 4096,
		"msaa": Viewport.MSAA_4X, "ssaa": Viewport.SCREEN_SPACE_AA_DISABLED, "aniso": Viewport.ANISOTROPY_8X, "lod": 1.0,
		"ssao": true, "glow": true, "ssr": 64, "ultra": true, "streaks": 8000, "rings": true},
]
const NAMES := ["Low", "Medium", "High", "Very high"]
const HIGH_UP := 8.0 ## metres above the street from where `roofs` is the reach of the sun's shadows, not `reach`
## A frame's work on the graphics card against level 2. Paper figures; see docs/PERFORMANCE.md.
const COST := [0.35, 0.45, 1.0, 1.9]
const TARGET_MS := 1000.0 / 60.0
const HEADROOM := 0.87 ## aim this far inside the target, so that a busy moment still fits
const MIN_SCALE := 0.5


static func now() -> Dictionary:
	return LEVELS[clampi(int(Settings.get_v("quality")), 0, 3)]


## Everything the picture's viewport and the shadow map are told.
static func apply(vp: Viewport, q: int, scale: float) -> void:
	var l: Dictionary = LEVELS[clampi(q, 0, 3)]
	vp.msaa_3d = l.msaa
	vp.screen_space_aa = l.ssaa
	vp.anisotropic_filtering_level = l.aniso
	vp.mesh_lod_threshold = l.lod
	vp.positional_shadow_atlas_size = l.lamps
	set_scale(vp, q, scale)
	RenderingServer.environment_set_ssr_half_size(not l.ultra)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if l.ultra else RenderingServer.ENV_SSAO_QUALITY_LOW, not l.ultra, 0.5, 2, 50.0, 120.0)
	RenderingServer.directional_shadow_atlas_set_size(l.atlas, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(l.soft)


## Below full size the better levels sharpen what they stretch.
static func set_scale(vp: Viewport, q: int, scale: float) -> void:
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.99 and q >= 2 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale


## The best level that should hold 60, from how long busy frames took at level q and
## a scale: {quality, scale}. gpu and cpu in milliseconds; gpu 0 when the driver won't say.
static func suggest(q: int, scale: float, gpu: float, cpu: float) -> Dictionary:
	var room := TARGET_MS * HEADROOM
	var full: float = (gpu if gpu > 0.0 else cpu) / maxf(scale * scale, 0.1) / COST[clampi(q, 0, 3)]
	for l: int in [3, 2, 1, 0]:
		if full * COST[l] <= room:
			return {"quality": l, "scale": 1.0}
	return {"quality": 0, "scale": clampf(snappedf(sqrt(room / (full * COST[0])) - 0.025, 0.05), MIN_SCALE, 1.0)}
