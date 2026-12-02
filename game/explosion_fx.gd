extends Node3D
## Ráfaga de fuego, humo y fragmentos. Recursos compartidos y máximo de ocho efectos vivos.
const Shaders=preload("res://shaders.gd")
const MAX_EFFECTS=8
const DURATION=3.8
const CLOUD="""
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform bool hot = false;
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
varying float noise_seed;
void vertex() {
	// Una lámina orientada hacia la cámara por partícula, conservando su escala.
	mat4 billboard = mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * billboard;
	noise_seed = float(INSTANCE_ID) * 0.731;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.25, 1.0, length(p));
	if (edge < 0.005) discard;
	vec2 flow = vec2(TIME * 0.025, -TIME * 0.042);
	float cloud = texture(cloud_noise, UV * 0.72 + vec2(noise_seed, noise_seed * 0.37) + flow).r;
	float density = smoothstep(0.04, 0.75, edge * (0.62 + cloud * 0.75));
	ALBEDO = COLOR.rgb * (0.7 + cloud * 0.45);
	EMISSION = hot ? ALBEDO * edge * 1.3 : vec3(0.0);
	ALPHA = density * COLOR.a;
}
"""
static var _quad:QuadMesh
static var _fragment:BoxMesh
static var _materials:Dictionary={}
static var _effects:Array=[]
static var _noise:NoiseTexture2D
static var _profiles:Dictionary={}
var age=0.0
var lamp:OmniLight3D
var emitters:Array[CPUParticles3D]=[]
var burst_released=false

static func noise_texture() -> NoiseTexture2D:
	if _noise==null:
		var noise=FastNoiseLite.new();noise.seed=71223;noise.frequency=0.055;noise.fractal_octaves=3
		_noise=NoiseTexture2D.new();_noise.width=128;_noise.height=128
		_noise.seamless=true;_noise.seamless_blend_skirt=0.25;_noise.generate_mipmaps=true;_noise.noise=noise
	return _noise

static func prepare():
	if not _profiles.is_empty():return
	cloud_material(true);cloud_material(false)
	_profiles.fire_scale=_curve([Vector2(0,0.4),Vector2(0.22,1.0),Vector2(1,1.35)])
	_profiles.smoke_scale=_curve([Vector2(0,0.2),Vector2(0.25,0.85),Vector2(1,1.6)])
	_profiles.fire_color=_gradient([Color(1.8,1.45,0.7,0.95),Color(1.2,0.4,0.06,0.8),Color(0.3,0.11,0.04,0.2),Color(0.13,0.11,0.09,0.0)],[0.0,0.25,0.65,1.0])
	_profiles.smoke_color=_gradient([Color(0.1,0.09,0.08,0.5),Color(0.17,0.16,0.14,0.62),Color(0.3,0.29,0.27,0.3),Color(0.4,0.39,0.36,0.0)],[0.0,0.18,0.65,1.0])
	_profiles.spark_color=_gradient([Color(1.0,0.8,0.25,1.0),Color(0.45,0.15,0.04,0.5),Color(0.12,0.1,0.08,0.0)],[0,0.5,1])

static func cloud_mesh() -> QuadMesh:
	if _quad==null:
		_quad=QuadMesh.new();_quad.size=Vector2.ONE
	return _quad

static func cloud_material(hot:bool) -> ShaderMaterial:
	var key="fire" if hot else "smoke"
	if not _materials.has(key):
		var material=ShaderMaterial.new();material.shader=Shaders.make(CLOUD)
		material.set_shader_parameter("hot",hot);material.set_shader_parameter("cloud_noise",noise_texture());_materials[key]=material
	return _materials[key]

static func spawn(world:Node3D,at:Vector3,radius:float,tier:int=2) -> Node3D:
	prepare()
	_effects=_effects.filter(func(ref):return is_instance_valid(ref.get_ref()) and not ref.get_ref().is_queued_for_deletion())
	while _effects.size()>=MAX_EFFECTS:
		var old=_effects.pop_front().get_ref()
		if is_instance_valid(old):old.queue_free()
	var effect=load("res://explosion_fx.gd").new()
	effect.name="ExplosionVisual"
	world.add_child(effect);effect.global_position=at
	effect.build(clampf(radius,0.6,24.0),clampi(tier,0,3))
	_effects.append(weakref(effect))
	return effect

static func _gradient(colors:Array,offsets:Array) -> Gradient:
	var gradient=Gradient.new();gradient.colors=PackedColorArray(colors);gradient.offsets=PackedFloat32Array(offsets)
	return gradient

static func _curve(points:Array) -> Curve:
	var curve=Curve.new();curve.min_value=0.0;curve.max_value=3.0
	for point in points:curve.add_point(point)
	return curve

func _emitter(label:String,amount:int,lifetime:float) -> CPUParticles3D:
	var particles=CPUParticles3D.new();particles.name=label;particles.emitting=false
	particles.amount=amount;particles.lifetime=lifetime;particles.one_shot=true
	particles.explosiveness=0.95;particles.randomness=0.65;particles.lifetime_randomness=0.2
	particles.local_coords=false;particles.fixed_fps=30
	particles.draw_order=CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.position.y=0.35
	add_child(particles);emitters.append(particles)
	return particles

func build(radius:float,tier:int):
	var size=radius/12.0
	var fire=_emitter("Fuego",[10,16,20,24][tier],0.85)
	fire.mesh=cloud_mesh();fire.material_override=cloud_material(true)
	fire.emission_sphere_radius=0.5*size;fire.direction=Vector3.UP;fire.spread=150.0
	fire.initial_velocity_min=2.5*size;fire.initial_velocity_max=7.5*size
	fire.gravity=Vector3(0,1.5,0);fire.damping_min=1.5;fire.damping_max=3.0
	fire.scale_amount_min=2.1*size;fire.scale_amount_max=3.1*size
	fire.scale_amount_curve=_profiles.fire_scale
	fire.color_ramp=_profiles.fire_color
	var smoke=_emitter("Humo",[10,14,16,20][tier],3.0)
	smoke.mesh=cloud_mesh();smoke.material_override=cloud_material(false)
	smoke.emission_sphere_radius=1.1*size;smoke.direction=Vector3.UP;smoke.spread=65.0
	smoke.initial_velocity_min=1.0*size;smoke.initial_velocity_max=3.8*size
	smoke.gravity=Vector3(0.15,0.9,0.1);smoke.damping_min=0.4;smoke.damping_max=0.8
	smoke.scale_amount_min=2.3*size;smoke.scale_amount_max=3.8*size
	smoke.scale_amount_curve=_profiles.smoke_scale
	smoke.color_ramp=_profiles.smoke_color
	var sparks=_emitter("Chispas",[8,10,12,14][tier],1.0)
	if _fragment==null:
		_fragment=BoxMesh.new();_fragment.size=Vector3(0.04,0.17,0.04)
	sparks.mesh=_fragment
	if not _materials.has("spark"):
		var material=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.vertex_color_use_as_albedo=true
		material.emission_enabled=true;material.emission=Color(1.0,0.32,0.04);material.emission_energy_multiplier=1.2
		_materials.spark=material
	sparks.material_override=_materials.spark
	sparks.emission_sphere_radius=0.35*size;sparks.direction=Vector3.UP;sparks.spread=90.0
	sparks.initial_velocity_min=4.0*size;sparks.initial_velocity_max=12.0*size;sparks.gravity=Vector3(0,-17,0)
	sparks.particle_flag_align_y=true;sparks.scale_amount_min=0.7;sparks.scale_amount_max=1.6
	sparks.color_ramp=_profiles.spark_color
	lamp=OmniLight3D.new();lamp.name="Destello";lamp.light_color=Color(1.0,0.58,0.22)
	lamp.light_energy=18.0;lamp.omni_range=radius*2.0;lamp.shadow_enabled=false;add_child(lamp)
	for emitter in emitters:emitter.restart()

func _process(delta:float):
	age+=delta
	if lamp!=null:lamp.light_energy=18.0*pow(maxf(0.0,1.0-age/0.32),2.0)
	if age>0.35 and is_instance_valid(lamp):lamp.queue_free();lamp=null
	if age>1.2 and not burst_released:
		burst_released=true
		for emitter in emitters:
			if emitter.name!="Humo":emitter.queue_free()
		emitters=emitters.filter(func(e):return e.name=="Humo")
	if age>=DURATION:queue_free()
