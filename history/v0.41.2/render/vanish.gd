extends "res://render/actors.gd"
var run

func _ready():
	super._ready()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://render/vanish.gdshader")
	material = mat

func _draw():
	if not run: return
	for e in run.enemies:
		var flash = e.get("flare_until", 0.0) - run.impact.clock
		if flash <= 0.0 or e.h <= 0: continue
		var anchor = MID + e.pos - run.camera_pos()
		if absf(anchor.x - 576) > 850 or absf(anchor.y - 324) > 555: continue
		unit_sprite(e, anchor.round(), run.boss, -1, Color(0.0, 1.0, 1.0, minf(0.84, flash * 8.2)))
	for d in run.deaths:
		var q = clampf(d.age / d.life, 0.003, 1)
		var pos = MID + d.e.pos - run.camera_pos()
		if absf(pos.x - 576) > 940 or absf(pos.y - 324) > 680: continue
		var kind = d.e.get("ash", "")
		var palette = 0.12 if kind in ["burn", "banner", "forge"] else (0.36 if kind in ["ice", "well", "dial", "katana", "twins"] else (0.63 if kind == "np" else 1.0))
		unit_sprite(d.e, pos - Vector2(0, floori(q * q * 9)), {}, d.frame, Color(1, palette, 1, q))
