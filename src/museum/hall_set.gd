# THE FIRST HALL AS A BUILDING (2026-12-19, owner: "the arcade feels genuinely real ... do a further pass with the
# arcade as our quality bar ... keep the utility and general design of the room ... a sense of the space as being
# filled with air and light and sound"). main.gd builds the hall's plan, its screens, its lawn and its light; this
# file adds what makes a big dark box a place someone built and people use:
#   THE STRUCTURE   concrete pilasters up the outer walls between the screens (the teal plaster is infill between
#                   them), a dark skirting round the hall's foot, a steel edge to each aisle's soffit
#   THE FITTINGS    benches down the nave and facing the lawn (walked round: main.solid), an EXIT box over the way
#                   in, the alarm's call point, an extinguisher, a fuse box, cameras
#   THE AIR         dust drifting in the sun's shaft over the lawn
#   THE SOUND       the hall's own reverberation on its bus (the screens' films and the lawn's music ring in 45,000
#                   cubic metres), and the low sound of the air being moved through it
# Tests: --x=noset (none of it), noair (no air sound), noreverb.
extends RefCounted

const Look := preload("res://look.gd")
const Ui := preload("res://ui.gd")

const AIR_DB := -31.0               # the air's sound: just there
const REVERB_WET := 0.2             # in the hall; a trace of it elsewhere (the second room's screens share the bus)

var main: Node3D
var air: AudioStreamPlayer
var reverb: AudioEffectReverb
var motes: CPUParticles3D


func build(m: Node3D) -> void:
	main = m
	_structure()
	_fittings()
	_motes()
	_sound()


func _structure() -> void:
	var hw: float = main.HALL_W / 2
	var hl: float = main.HALL_L / 2
	var concrete := Look.surface("concrete_wall", Color(0.5, 0.52, 0.54), 2.5, true, 1.0, 1.0)
	var dark := Look.paint(Color(0.03, 0.03, 0.035), 0.5)
	var steel := Look.paint(Color(0.085, 0.085, 0.095), 0.5, 0.5)
	# pilasters: between the screens on both outer walls, to the aisles' soffits - and to the roof on the crossing's
	# west wall
	const P_W := 0.7
	const P_OUT := 0.16
	for sx in [-1.0, 1.0]:
		for z in [-29.6, -20.0, -11.0, -2.0, 23.8, 31.2]:
			if sx > 0.0 and z == -2.0: z = -1.2   # (the house's block begins at CROSS_Z0)
			_pilaster(sx, z, P_W, P_OUT, main.AISLE_H - 0.12, concrete, dark)
	for z in [7.4, 15.4]:
		_pilaster(-1.0, z, P_W, P_OUT, main.HALL_H, concrete, dark)
	# the skirting: round the hall's foot (the arch and the door left open)
	const S_H := 0.28
	const S_OUT := 0.025
	for sx in [-1.0, 1.0]:
		var z1: float = hl if sx < 0.0 else main.CROSS_Z0
		Look.trim(main, Vector3(sx * hw, 0, -hl), Vector3(sx * hw, 0, z1), Vector3(-sx, 0, 0), S_H, S_OUT, dark)
		if sx > 0.0: Look.trim(main, Vector3(hw, 0, main.CROSS_Z1), Vector3(hw, 0, hl), Vector3(-1, 0, 0), S_H, S_OUT, dark)
		Look.trim(main, Vector3(sx * main.DOOR_W / 2.0 + sx * 0.09, 0, hl), Vector3(sx * hw, 0, hl), Vector3(0, 0, -1), S_H, S_OUT, dark)
	Look.trim(main, Vector3(main.VAULT_X + main.VAULT_R, 0, -hl), Vector3(hw, 0, -hl), Vector3(0, 0, 1), S_H, S_OUT, dark)
	# the house's block: its two returns into the aisle and the bay
	Look.trim(main, Vector3(main.EAST_WALL[0], 0, main.CROSS_Z0), Vector3(hw, 0, main.CROSS_Z0), Vector3(0, 0, -1), S_H, S_OUT, dark)
	Look.trim(main, Vector3(main.EAST_WALL[0], 0, main.CROSS_Z1), Vector3(hw, 0, main.CROSS_Z1), Vector3(0, 0, 1), S_H, S_OUT, dark)
	# a steel edge to each soffit, on the nave's side: the slab's end is finished, not a paper-thin white line
	for sx in [-1.0, 1.0]:
		for part in [[-hl, main.CROSS_Z0], [main.CROSS_Z1, hl]]:
			Look.box(main, Vector3(sx * (main.NAVE - 0.05), main.AISLE_H - 0.3, part[0]), Vector3(sx * (main.NAVE - 0.01), main.AISLE_H + 0.1, part[1]), steel)


func _pilaster(sx: float, z: float, wide: float, out: float, top: float, mat: Material, foot: Material) -> void:
	var hw: float = main.HALL_W / 2
	Look.box(main, Vector3(sx * (hw - out), 0, z - wide / 2.0), Vector3(sx * hw, top, z + wide / 2.0), mat)
	Look.box(main, Vector3(sx * (hw - out - 0.02), 0, z - wide / 2.0 - 0.02), Vector3(sx * hw, 0.28, z + wide / 2.0 + 0.02), foot)


# A bench: an oak slab on two steel blades, its middle at `at`, its length along x (or z: along_z).
func _bench(at: Vector3, along_z: bool, long := 2.4) -> void:
	var oak := Look.surface("wood_66", Color(0.85, 0.7, 0.52), 1.2, false, 0.9, 0.8)
	var steel := Look.paint(Color(0.06, 0.06, 0.065), 0.45, 0.6)
	var b := Node3D.new()
	b.position = at
	if along_z: b.rotation.y = PI / 2.0
	main.add_child(b)
	const DEEP := 0.52
	Look.box(b, Vector3(-long / 2.0, 0.39, -DEEP / 2.0), Vector3(long / 2.0, 0.46, DEEP / 2.0), oak)
	for sx in [-1.0, 1.0]:
		Look.box(b, Vector3(sx * (long / 2.0 - 0.32) - 0.02, 0.0, -DEEP / 2.0 + 0.04), Vector3(sx * (long / 2.0 - 0.32) + 0.02, 0.39, DEEP / 2.0 - 0.04), steel)
	Look.box(b, Vector3(-long / 2.0 + 0.3, 0.33, -0.02), Vector3(long / 2.0 - 0.3, 0.39, 0.02), steel)
	var half := Vector2(DEEP / 2.0, long / 2.0) if along_z else Vector2(long / 2.0, DEEP / 2.0)
	main.solid.append(Rect2(at.x - half.x - 0.3, at.z - half.y - 0.3, half.x * 2.0 + 0.6, half.y * 2.0 + 0.6))


func _fittings() -> void:
	var hw: float = main.HALL_W / 2
	var hl: float = main.HALL_L / 2
	# benches: two a side down the nave's edge, backs to the piers' line, facing in; two facing the lawn from the way in
	for sx in [-1.0, 1.0]:
		for z in [-14.0, -6.0]:
			_bench(Vector3(sx * (main.NAVE - 1.4), 0, z), true)
		_bench(Vector3(sx * 6.5, 0, main.CROSS_Z1 + 1.3), false)
	# over the way in: the EXIT box, lit
	var green := Color(0.1, 0.85, 0.35)
	var box_mat := Look.glow(green, 1.6)
	Look.box(main, Vector3(-0.38, main.DOOR_H + 0.22, hl - 0.07), Vector3(0.38, main.DOOR_H + 0.5, hl), Look.paint(Color(0.04, 0.04, 0.045), 0.5))
	Look.box(main, Vector3(-0.36, main.DOOR_H + 0.24, hl - 0.075), Vector3(0.36, main.DOOR_H + 0.48, hl - 0.06), box_mat)
	var word := Label3D.new()
	word.text = "EXIT"
	word.font_size = 96
	word.pixel_size = 0.0019
	word.modulate = Color(1, 1, 1)
	word.outline_size = 0
	word.shaded = false
	word.position = Vector3(0, main.DOOR_H + 0.36, hl - 0.078)
	word.rotation.y = PI
	main.add_child(word)
	var exit_lamp := Look.omni(main, Vector3(0, main.DOOR_H + 0.36, hl - 0.5), green, 0.35, 5.0, 0xFFFFF, false)
	exit_lamp.light_specular = 0.0
	main.accent_neon.append(box_mat)        # (with the hall's accents: down for a game on the wall, out for "only the game")
	main.accent_neon_base.append(1.6)
	main.accent_lamps.append(exit_lamp)
	main.accent_energy.append(0.35)
	# the building's own things on the walls by the way in and at the far corners
	Look.prop(main, "fire_alarm", Vector3(1.55, 1.4, hl - 0.02), PI)
	Look.prop(main, "korean_fire_extinguisher_01", Vector3(2.1, 0, hl - 0.28), PI)
	Look.prop(main, "power_box_01", Vector3(-3.2, 1.5, hl - 0.07), PI)
	Look.prop(main, "korean_fire_extinguisher_01", Vector3(hw - 0.28, 0, -29.0), -PI / 2.0)
	Look.prop(main, "fire_alarm", Vector3(hw - 0.02, 1.4, -28.6), -PI / 2.0)
	Look.prop(main, "korean_fire_extinguisher_01", Vector3(-hw + 0.28, 0, 24.3), PI / 2.0)
	for c in [[-hw + 0.35, 7.0, hl - 0.35, PI * 0.75], [hw - 0.35, 7.0, hl - 0.35, -PI * 0.75], [-hw + 0.35, 7.0, -hl + 0.35, PI * 0.25]]:
		Look.prop(main, "security_camera_01", Vector3(c[0], c[1], c[2]), c[3])


# Dust in the sun's shaft: small bright specks drifting over the lawn, seen against the dark beyond.
func _motes() -> void:
	motes = CPUParticles3D.new()
	motes.amount = 420
	motes.lifetime = 16.0
	motes.preprocess = 16.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(9.0, 3.6, 5.5)
	motes.direction = Vector3(0.4, -0.5, -0.2)
	motes.spread = 80.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.02
	motes.initial_velocity_max = 0.1
	var mote := QuadMesh.new()
	mote.size = Vector2(0.014, 0.014)
	motes.mesh = mote
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_color = Color(0.6, 0.55, 0.42)
	mm.disable_fog = true
	motes.material_override = mm
	motes.position = main.LAWN_AT + Vector3(0.5, 4.2, -0.5)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(motes)


func _sound() -> void:
	if not main.tries.has("noreverb"):
		reverb = AudioEffectReverb.new()
		reverb.room_size = 0.86
		reverb.damping = 0.5
		reverb.spread = 1.0
		reverb.hipass = 0.18
		reverb.predelay_msec = 45.0
		reverb.predelay_feedback = 0.15
		reverb.dry = 1.0
		reverb.wet = REVERB_WET
		AudioServer.add_bus_effect(main.hall_bus, reverb)
	if main.tries.has("noair"): return
	# the air: brown noise (each sample a small step from the last), its top rolled off, eight seconds round and round
	const RATE := 22050
	const SECS := 8.0
	var n := int(RATE * SECS)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1982
	var v := 0.0
	var low := 0.0
	for i in n:
		v = clampf(v * 0.997 + rng.randf_range(-1.0, 1.0) * 0.03, -1.0, 1.0)
		low += (v - low) * 0.12
		samples[i] = low + rng.randf_range(-1.0, 1.0) * 0.004   # (and a breath of hiss)
	var fade := RATE / 2   # (the end run into the start: no click at the join)
	var data := PackedByteArray()
	data.resize((n - fade) * 2)
	for i in n - fade:
		var s := samples[i]
		if i < fade:
			var k := float(i) / fade
			s = s * k + samples[n - fade + i] * (1.0 - k)
		data.encode_s16(i * 2, int(clampf(s * 2.2, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n - fade
	air = AudioStreamPlayer.new()
	air.stream = wav
	air.bus = "Hall"
	air.volume_db = AIR_DB
	main.add_child(air)
	air.play()


# Once a frame: the hall's sound fades with the hall (k: 1 in it, 0 away), the dust with the sun.
func update(k: float, sun: float) -> void:
	if air != null:
		air.volume_db = AIR_DB + linear_to_db(maxf(k, 0.0001))
		air.stream_paused = k <= 0.0
	if reverb != null: reverb.wet = lerpf(0.06, REVERB_WET, k)
	if motes != null: (motes.material_override as StandardMaterial3D).albedo_color = Color(0.6, 0.55, 0.42) * sun
