# THE TEMPEST ZONE'S LIGHT SHOW (the overhaul, owner 2026-12-18: "more impressive with lighting effects and
# atmospherics, it should feel like a rave" - and, asked where the light should come from: "light from nowhere"):
# no rig, no hardware - the light comes out of the dark over the plain and moves with the tune.
#   THE BEAT    the stairs' tune goes through a bus of its own with a spectrum analyser on it (bus()); its bass is
#               the beat (hear()): `pulse` jumps to 1 on each and dies away, `beats` counts them. No strobe: nothing
#               here flashes white or cuts to black - the pulses are swells (owner's choice).
#   THE BEAMS   BEAMS shafts from high in the dark (cones of added light: zone_beam.gdshader - soft-edged, fading in
#               from nothing at the top, hazy), a pool where each meets the floor; they move together in figures
#               (FIGURES: the wheel, the wave, the crossing, the columns), a new one every 16 beats, in two colours
#               (PALETTES), new ones every 32.
#   THE LASERS  four fans of thin rays from low on the horizon, over the visitor's head (zone_laser.gdshader: one
#               MultiMesh, each ray a ribbon turned to the eye), opening and closing with the beat.
#   THE WASH    three real lamps high over the stair top, the plinth and the Jaguar: soft coloured light on the
#               things and in the fog, swelling with the beat (shadows on: the overhaul's rule).
#   THE MIST    a low drifting ground mist (a FogVolume, zone_mist.gdshader) and motes of dust in the air round the
#               visitor, both lit by all of the above and by the VLM's own lamp.
#   DRY ICE     (owner 2026-12-19: "this rave could use some dry ice. Can the lightsynths and lasers and spotlights
#               actually light the fog?") a carpet on the plain: the fog volume's own low layer (what real lamps
#               glow in) and two drawn, LIT sheets of rolling cloud over it (zone_ice.gdshader: its shape - the
#               renderer's fog is too coarse for billows). WHAT LIGHTS THE FOG: each BEAM is a real narrow lamp now
#               (its drawn cone stays: the crisp shaft), the wash, the lightsynth's lamp overhead; the LASERS are
#               too thin for the renderer's fog - their haze is drawn round each ray, stronger where the smoke is.
# room4.gd: setup() once, update() every frame with the show's level (0 while a game is played, the panel's "Light
# show" setting) - it also reads `pulse`, `phase`, `tint` for the floor's web (plain.gdshader) and the stairwells' rails.
extends Node3D

const BEAMS := 10
const RING := 30.0                  # the beams' sources: a ring this far from the dome's middle ...
const HIGH := 38.0                  # ... this high over the plain
const BEAM_LONG := 90.0
const FANS := 4
const RAYS := 7
const FAN_OUT := 62.0               # the lasers' sources: this far from the middle, low
const RAY_LONG := 150.0
const FIGURES := 4
const PALETTES := [
	[Color(1.0, 0.1, 0.75), Color(0.1, 0.85, 1.0), Color(0.3, 1.0, 0.3)],     # magenta, cyan; green lasers
	[Color(0.55, 0.2, 1.0), Color(0.2, 1.0, 0.45), Color(1.0, 0.2, 0.7)],     # violet, green; pink lasers
	[Color(0.15, 0.35, 1.0), Color(1.0, 0.35, 0.15), Color(0.2, 0.9, 1.0)],   # blue, orange; cyan lasers
	[Color(1.0, 0.85, 0.2), Color(1.0, 0.1, 0.5), Color(0.55, 0.3, 1.0)],     # yellow, hot pink; violet lasers
]
const BUS := "TempestZone"

var centre := Vector3.ZERO          # the dome's middle, on the plain
var layers := 1
var pulse := 0.0                    # 1 on a beat, dying away
var beats := 0
var phase := 0.0                    # the floor's web: its rings' travel (faster on a beat)
var tint := Color(1.0, 0.1, 0.75)   # the show's first colour now (the rails, the web)
var tint2 := Color(0.1, 0.85, 1.0)
var level := 0.0                    # the show, eased: 0 dark .. 1 full
var figure := 0
var palette := 0
var t := 0.0
var _avg := 0.0
var _since := 9.0                   # seconds since the last beat
var _fig_t := 0.0
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _piv: Array[Node3D] = []
var _beam_mats: Array[ShaderMaterial] = []
var _pool: Array[MeshInstance3D] = []
var _pool_mats: Array[ShaderMaterial] = []
var _aim: Array[Vector3] = []
var _col: Array[Color] = []
var _rays: MultiMesh
var _ray_col := Color(0.3, 1.0, 0.3)
var _wash: Array[SpotLight3D] = []
var _lamps: Array[SpotLight3D] = []   # each beam's real lamp
const BEAM_LIGHT := 16.0            # ... its strength on things, and in the fog
const BEAM_FOG := 3.0
const DRY_ICE := 0.18               # the carpet's thickness (zone_mist.gdshader carpet)
var _mist: FogVolume
var _laser_mat: ShaderMaterial
var _ice_mats: Array[ShaderMaterial] = []
var want_ice := 1.0                 # the panel's switches (room4.gd look: ice, lasers, beams), eased below
var want_lasers := 1.0
var want_beams := 1.0
var _ice := 1.0
var _laser := 1.0
var _beam := 1.0
var heard := -1.0                   # >= 0: the bass comes from outside (the PC's own sound: music.gd listen), not this bus
var real_light := true              # (tests: --x=nobeamlight)
var dry_ice := 1.0                  # (tests: --x=nodryice -> 0)
var _mist_mat: ShaderMaterial
var _motes: GPUParticles3D
var _mote_mat: StandardMaterial3D


# The bus the zone's tune plays through (made once): its spectrum is the beat.
func bus() -> String:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		var fx := AudioEffectSpectrumAnalyzer.new()
		fx.buffer_length = 0.1
		fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(i, fx)
	_spectrum = AudioServer.get_bus_effect_instance(i, 0) as AudioEffectSpectrumAnalyzerInstance
	return BUS


func setup(centre_: Vector3, layers_: int, wash_at: Array) -> void:
	centre = centre_
	layers = layers_
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 2.6
	cone.height = 1.0
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var beam_shader := load("res://zone_beam.gdshader") as Shader
	var pool_shader := Shader.new()
	pool_shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;\nuniform vec3 colour : source_color = vec3(1.0);\nuniform float gain = 0.0;\nvoid fragment() {\n\tfloat r = length(UV - vec2(0.5)) * 2.0;\n\tALBEDO = colour * gain * pow(max(0.0, 1.0 - r), 2.2);\n}\n"
	var disc := QuadMesh.new()
	disc.size = Vector2(9.0, 9.0)
	disc.orientation = PlaneMesh.FACE_Y
	for i in BEAMS:
		var piv := Node3D.new()
		add_child(piv)
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.position.y = -0.5
		mi.layers = layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 1, 6))
		var m := ShaderMaterial.new()
		m.shader = beam_shader
		m.render_priority = 20
		mi.material_override = m
		piv.add_child(mi)
		_piv.append(piv)
		_beam_mats.append(m)
		var p := MeshInstance3D.new()
		p.mesh = disc
		p.layers = layers
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ShaderMaterial.new()
		pm.shader = pool_shader
		pm.render_priority = 19
		p.material_override = pm
		add_child(p)
		_pool.append(p)
		_pool_mats.append(pm)
		_aim.append(centre)
		# THE BEAM AS A REAL LAMP (owner 2026-12-19: "can the lightsynths and lasers and spotlights actually light
		# the fog?"): a narrow spot down the cone's own line - it lights the fog it passes through and the dry ice
		# it lands in, and the things it crosses. (No shadows: ten more shadow maps a frame, and nothing on the
		# plain stands in them but the visitor's things; its light is kept to this zone's layer.)
		var lamp := SpotLight3D.new()
		lamp.spot_range = BEAM_LONG + 8.0
		lamp.spot_angle = 2.4
		lamp.spot_angle_attenuation = 0.7
		lamp.spot_attenuation = 0.0
		lamp.light_energy = 0.0
		lamp.light_specular = 0.0
		lamp.light_cull_mask = layers
		lamp.light_volumetric_fog_energy = BEAM_FOG
		add_child(lamp)
		_lamps.append(lamp)
		_col.append(PALETTES[0][i % 2])
	# the lasers: one ribbon (x across, z along, cut in pieces so each turns to the eye along its length), many times
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CUTS := 12
	for k in CUTS:
		var z0 := float(k) / CUTS
		var z1 := float(k + 1) / CUTS
		for v in [[-0.5, z0], [0.5, z0], [0.5, z1], [-0.5, z0], [0.5, z1], [-0.5, z1]]:
			st.set_uv(Vector2(v[0] + 0.5, v[1]))
			st.add_vertex(Vector3(v[0], 0, v[1]))
	var ribbon := st.commit()
	_rays = MultiMesh.new()
	_rays.transform_format = MultiMesh.TRANSFORM_3D
	_rays.use_custom_data = true
	_rays.mesh = ribbon
	_rays.instance_count = FANS * RAYS
	var rm := MultiMeshInstance3D.new()
	rm.multimesh = _rays
	rm.layers = layers
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rm.custom_aabb = AABB(centre + Vector3(-300, -10, -300), Vector3(600, 400, 600))
	var lm := ShaderMaterial.new()
	lm.shader = load("res://zone_laser.gdshader") as Shader
	lm.render_priority = 21
	_laser_mat = lm
	rm.material_override = lm
	add_child(rm)
	# the wash: soft lamps from high up, on the things and in the fog
	for at: Vector3 in wash_at:
		var s := SpotLight3D.new()
		add_child(s)
		s.look_at_from_position(at + Vector3(-2.5, 17.0, 1.5), at, Vector3.UP)
		s.spot_range = 26.0
		s.spot_angle = 24.0
		s.spot_angle_attenuation = 1.4
		s.spot_attenuation = 0.6
		s.light_energy = 0.0
		s.light_cull_mask = layers
		s.shadow_enabled = true
		s.shadow_blur = 2.5
		s.shadow_bias = 0.04
		s.light_volumetric_fog_energy = 2.2
		_wash.append(s)
	# the mist: low over the plain, drifting
	var noise := NoiseTexture3D.new()
	noise.width = 48
	noise.height = 24
	noise.depth = 48
	noise.seamless = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.045
	fn.fractal_octaves = 3
	noise.noise = fn
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = load("res://zone_mist.gdshader") as Shader
	_mist_mat.set_shader_parameter("noise", noise)
	_mist_mat.set_shader_parameter("floor_y", centre.y)
	_laser_mat.set_shader_parameter("noise", noise)
	_mist = FogVolume.new()
	_mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_mist.size = Vector3(190.0, 3.2, 150.0)
	_mist.position = centre + Vector3(0, 1.6, 0)
	_mist.material = _mist_mat
	_mist.layers = layers
	add_child(_mist)
	# the dry ice's billows: two sheets of rolling cloud just over the plain (zone_ice.gdshader)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(190.0, 150.0)
	for k in 2:
		var im := ShaderMaterial.new()
		im.shader = load("res://zone_ice.gdshader") as Shader
		im.set_shader_parameter("noise", noise)
		im.set_shader_parameter("slice", float(k))
		im.set_shader_parameter("strength", [0.8, 0.6][k])
		im.render_priority = 10 + k
		var ice := MeshInstance3D.new()
		ice.mesh = sheet
		ice.material_override = im
		ice.position = centre + Vector3(0, [0.12, 0.4][k], 0)
		ice.layers = layers
		ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ice)
		_ice_mats.append(im)
	# the motes: dust in the air round the visitor, catching the colours
	_motes = GPUParticles3D.new()
	_motes.amount = 420
	_motes.lifetime = 9.0
	_motes.preprocess = 9.0
	_motes.local_coords = false
	_motes.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	var pp := ParticleProcessMaterial.new()
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pp.emission_box_extents = Vector3(16.0, 3.5, 16.0)
	pp.direction = Vector3(0.3, 1.0, 0.1)
	pp.spread = 70.0
	pp.initial_velocity_min = 0.03
	pp.initial_velocity_max = 0.22
	pp.gravity = Vector3.ZERO
	pp.scale_min = 0.5
	pp.scale_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 1))
	fade.add_point(0.75, Color(1, 1, 1, 1))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pp.color_ramp = ramp
	_motes.process_material = pp
	var speck := QuadMesh.new()
	speck.size = Vector2(0.022, 0.022)
	_mote_mat = StandardMaterial3D.new()
	_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mote_mat.vertex_color_use_as_albedo = true
	_mote_mat.disable_fog = true
	speck.material = _mote_mat
	_motes.draw_pass_1 = speck
	_motes.layers = layers
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


# The tune's bass now, against its own running level: a beat when it stands well clear of it. gain = the tune's own
# volume (the stairs fade it in): taken out, so a quiet tune beats as a loud one does.
func _hear(delta: float, gain: float) -> void:
	_since += delta
	var bass := heard
	if heard < 0.0:
		if _spectrum == null or gain < 0.02: return
		bass = _spectrum.get_magnitude_for_frequency_range(35.0, 140.0).length() / gain
	_avg = lerpf(_avg, bass, 1.0 - exp(-delta * 1.2))
	if bass > _avg * 1.45 and bass > 0.004 and _since > 0.24:
		_since = 0.0
		pulse = 1.0
		beats += 1
		if beats % 16 == 0: _next_figure()
		if beats % 32 == 0: palette = (palette + 1) % PALETTES.size()


func _next_figure() -> void:
	figure = (figure + 1) % FIGURES
	_fig_t = 0.0


# Each frame. want: the show's level asked for (0 .. 1); music_gain: the tune's volume now (0: silent); p: the
# visitor; vlm: the VLM's own light (the motes take a little of it).
func update(delta: float, want: float, music_gain: float, p: Vector3, vlm: Color) -> void:
	t += delta
	level = move_toward(level, want, delta / 1.5)
	visible = level > 0.001
	_ice = move_toward(_ice, want_ice, delta / 1.2)
	_laser = move_toward(_laser, want_lasers, delta / 0.6)
	_beam = move_toward(_beam, want_beams, delta / 0.6)
	_hear(delta, music_gain)
	pulse *= exp(-delta * 5.0)
	_fig_t += delta
	if _since > 3.0 and _fig_t > 14.0:   # (no beat to go by - a quiet passage, no tune: by the clock)
		_next_figure()
		if figure == 0: palette = (palette + 1) % PALETTES.size()
	phase += delta * (0.12 + 0.9 * pulse)
	var pal: Array = PALETTES[palette]
	var ease := 1.0 - exp(-delta * 1.5)
	tint = tint.lerp(pal[0], ease)
	tint2 = tint2.lerp(pal[1], ease)
	_ray_col = _ray_col.lerp(pal[2], ease)
	if not visible: return
	var glide := 1.0 - exp(-delta * 2.2)
	for i in BEAMS:
		var a := TAU * i / BEAMS
		var out := Vector3(cos(a), 0, sin(a))
		var src := centre + out * RING + Vector3(0, HIGH, 0)
		var to := centre
		match figure:
			0:   # the wheel: every beam to one place, which circles the middle
				to = centre + Vector3(cos(t * 0.45), 0, sin(t * 0.45)) * 10.0
			1:   # the wave: each in and out along its own line, one after the other
				to = centre + out * RING * (0.5 + 0.42 * sin(t * 0.8 + a * 2.0))
			2:   # the crossing: each to the far side, swinging
				var b := a + PI + sin(t * 0.35 + i) * 0.9
				to = centre + Vector3(cos(b), 0, sin(b)) * 15.0
			3:   # the columns: nearly straight down, turning slowly
				var c := a + 0.25 * sin(t * 0.3)
				to = centre + Vector3(cos(c), 0, sin(c)) * (RING - 5.0 + 4.0 * sin(t * 0.6 + i * 1.7))
		_aim[i] = _aim[i].lerp(to, glide)
		_col[i] = _col[i].lerp(pal[i % 2], ease)
		var up := (src - _aim[i]).normalized()
		var side := up.cross(Vector3(0, 0, 1)).normalized()
		_piv[i].transform = Transform3D(Basis(side, up * BEAM_LONG, side.cross(up)), src)
		var g := level * _beam * (0.34 + 0.5 * pulse) * (0.75 + 0.25 * sin(t * 1.3 + i * 2.1))
		_beam_mats[i].set_shader_parameter("colour", _col[i])
		_beam_mats[i].set_shader_parameter("gain", g)
		_beam_mats[i].set_shader_parameter("time", t)
		_pool[i].position = Vector3(_aim[i].x, centre.y + 0.03, _aim[i].z)
		_pool_mats[i].set_shader_parameter("colour", _col[i])
		_pool_mats[i].set_shader_parameter("gain", g * 0.3)
		_lamps[i].look_at_from_position(src, _aim[i], Vector3(0, 0, 1))
		_lamps[i].light_color = _col[i]
		_lamps[i].light_energy = g * BEAM_LIGHT
		_lamps[i].visible = real_light and _beam > 0.001
	# the lasers: each fan's middle ray to the dome's middle, raised; the fan opens on the beat
	var n := 0
	for f in FANS:
		var a := TAU * (f + 0.5) / FANS
		var src := centre + Vector3(cos(a), 0, sin(a)) * FAN_OUT + Vector3(0, 2.0, 0)
		var rise := deg_to_rad(16.0 + 13.0 * sin(t * 0.27 + f * 1.9))
		var open := deg_to_rad(4.0 + 22.0 * (0.5 + 0.5 * sin(t * 0.41 + f * 1.3)) + 9.0 * pulse)
		var tilt := 0.6 * sin(t * 0.19 + f)   # (the fan's plane leans)
		for r in RAYS:
			var k := (float(r) / (RAYS - 1) - 0.5) * 2.0
			var yaw := a + PI + open * k
			var el := rise + open * k * tilt
			var dir := Vector3(cos(yaw) * cos(el), sin(el), sin(yaw) * cos(el))
			var x := dir.cross(Vector3.UP).normalized()
			_rays.set_instance_transform(n, Transform3D(Basis(x, x.cross(dir), dir * RAY_LONG), src))
			_rays.set_instance_custom_data(n, Color(_ray_col.r, _ray_col.g, _ray_col.b, level * _laser * (0.5 + 0.6 * pulse)))
			n += 1
	for i in _wash.size():
		_wash[i].light_color = tint.lerp(tint2, 0.5 + 0.5 * sin(t * 0.5 + i * 2.0))
		_wash[i].light_energy = level * (2.2 + 5.0 * pulse)
	_mist_mat.set_shader_parameter("density", 0.05 * level)
	_mist_mat.set_shader_parameter("carpet", DRY_ICE * level * dry_ice * _ice)
	for im in _ice_mats: im.set_shader_parameter("level", level * dry_ice * _ice)
	_motes.global_position = p + Vector3(0, 3.0, 0)
	_motes.emitting = level > 0.2
	var mc := tint.lerp(Color(vlm.r, vlm.g, vlm.b), 0.5).lerp(Color(1, 1, 1), 0.25)
	_mote_mat.albedo_color = mc * (level * (0.5 + 0.8 * pulse))
