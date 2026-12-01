extends RefCounted
## Todos los shaders del juego (procedurales, sin texturas externas).
## Nivel de detalle (0 Bajo, 1 Medio, 2 Alto, 3 Ultra): se aplica al compilar cada shader,
## así que en "Bajo" el shader es barato de verdad y en "Ultra" añade ladrillo, relieve
## (normal map procedural), hojas, hierba con matas, etc.

static var detail_level = 2
static var _registry = []


static func make(code: String) -> Shader:
	var s = Shader.new()
	s.code = _build(code)
	_registry.append([s, code])
	return s


static func _build(code: String) -> String:
	var octs = [1, 2, 4, 5][clampi(detail_level, 0, 3)]
	var norm = 0.9375 / (1.0 - pow(0.5, float(octs)))
	var out = code.replace("@NOISE@", NOISE)
	out = _nm(out, detail_level >= 3)
	out = out.replace("@D@", str(detail_level)).replace("@OCT@", str(octs)).replace("@NORM@", "%.4f" % norm)
	return out


## Los bloques entre //NM{ y //NM} (normal map procedural) solo existen en Ultra.
static func _nm(code: String, keep: bool) -> String:
	while true:
		var a = code.find("//NM{")
		if a < 0:
			break
		var b = code.find("//NM}", a)
		if b < 0:
			break
		if keep:
			code = code.substr(0, a) + code.substr(a + 5, b - a - 5) + code.substr(b + 5)
		else:
			code = code.substr(0, a) + code.substr(b + 5)
	return code


## Cambia el nivel de detalle y recompila todos los shaders ya creados.
static func set_detail(level: int):
	level = clampi(level, 0, 3)
	if level == detail_level:
		return
	detail_level = level
	for e in _registry:
		e[0].code = _build(e[1])


const NOISE = """
const int DETAIL = @D@;
const int OCT = @OCT@;
const float FBM_NORM = @NORM@;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < OCT; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v * FBM_NORM;
}
"""

const SKY = """
shader_type sky;
uniform vec3 top_color : source_color = vec3(0.2, 0.45, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.82, 0.95);
uniform vec3 ground_color : source_color = vec3(0.3, 0.4, 0.3);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
uniform float night = 0.0;
uniform float cover = 0.5;
uniform float cloud_time = 0.0;
uniform vec3 cloud_light : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_dark : source_color = vec3(0.6, 0.66, 0.78);
@NOISE@
void sky() {
	vec3 d = normalize(EYEDIR);
	float up = d.y;
	vec3 col;
	if (up >= 0.0) {
		col = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.45));
	} else {
		col = mix(horizon_color, ground_color, clamp(-up * 6.0, 0.0, 1.0));
	}
	vec3 sd3 = normalize(sun_dir);
	float sd = dot(d, sd3);
	col += sun_color * pow(max(sd, 0.0), 20.0) * 0.28 * (1.0 - night);
	col += sun_color * pow(max(sd, 0.0), 350.0) * 1.4 * (1.0 - night);
	float disc = smoothstep(0.9996, 0.99975, sd);
	col = mix(col, sun_color * 5.0, disc * (1.0 - night));
	float md = dot(d, -sd3);
	col = mix(col, vec3(0.9, 0.93, 1.0) * 1.6, smoothstep(0.9993, 0.9996, md) * night);
	col += vec3(0.4, 0.5, 0.9) * pow(max(md, 0.0), 12.0) * 0.06 * night;
	if (up > 0.0 && night > 0.01) {
		vec3 sp = floor(d * 260.0);
		float h = fract(sin(dot(sp, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float star = step(0.9975, h) * smoothstep(0.0, 0.25, up);
		col += vec3(star) * night * 1.4;
	}
	if (up > 0.02) {
		vec2 uv = d.xz / (up + 0.12) * 0.9 + vec2(cloud_time * 0.012, cloud_time * 0.005);
		float c = fbm(uv * 1.3);
		float dens = smoothstep(1.0 - cover, 1.0 - cover + 0.3, c);
		float shade = fbm(uv * 1.3 + sd3.xz * 0.2);
		vec3 ccol = mix(cloud_light, cloud_dark, clamp((c - shade) * 3.0 + 0.45, 0.0, 1.0));
		float fade = smoothstep(0.02, 0.2, up);
		col = mix(col, ccol, dens * fade * 0.95);
	}
	COLOR = col;
}
"""

const WOOD = """
shader_type spatial;
uniform float weathering : hint_range(0.0, 1.0) = 0.18;
varying vec3 lp;
varying vec3 ln;
@NOISE@
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 p = abs(ln.y) > abs(ln.z) ? lp.xz : lp.xy;
	float grain = 0.5;
	float scratch = 0.0;
	float joint = 1.0;
	if (DETAIL >= 1) {
		float warp = vnoise(p * vec2(3.0, 17.0));
		grain = 0.5 + 0.5 * sin(p.y * 215.0 + warp * 9.0 + sin(p.x * 5.0) * 1.2);
		joint = smoothstep(0.008, 0.028, abs(fract(p.y * 3.0 + 0.5) - 0.5));
	}
	if (DETAIL >= 2) {
		scratch = smoothstep(0.68, 0.92, vnoise(p * vec2(5.0, 95.0)));
	}
	vec3 wood = mix(vec3(0.22, 0.105, 0.045), vec3(0.49, 0.31, 0.15), grain * 0.65 + 0.15);
	wood *= mix(0.5, 1.0, joint);
	ALBEDO = mix(wood, vec3(0.48, 0.41, 0.29), scratch * weathering);
	ROUGHNESS = clamp(0.79 + grain * 0.12 - scratch * 0.07, 0.65, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.25;
//NM{
	NORMAL_MAP = normalize(vec3((grain - 0.5) * 0.07, (joint - 1.0) * 0.15, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.4;
//NM}
}
"""

const BUILDING = """
shader_type spatial;
instance uniform vec4 wall_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);
instance uniform float seed = 0.0;
uniform float night = 0.0;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying vec3 wpos;
varying vec3 wnorm;
@NOISE@
float brick_h(vec2 p) {
	vec2 b = vec2(p.x / 0.24, p.y / 0.075);
	float row = floor(b.y);
	b.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(b);
	float m = min(min(f.x, 1.0 - f.x) * 0.24, min(f.y, 1.0 - f.y) * 0.075);
	return smoothstep(0.0, 0.012, m);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float walls = step(abs(wnorm.y), 0.5);
	float roofm = step(0.5, wnorm.y);
	float u = abs(wnorm.x) > 0.5 ? wpos.z : wpos.x;
	vec2 cell = vec2(u / 3.2 + seed * 13.0, wpos.y / 3.5);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	float ground = step(wpos.y, 3.6);
	float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.22, f.y) * step(f.y, 0.80);
	float shop = step(0.05, f.x) * step(f.x, 0.95) * step(0.12, f.y) * step(f.y, 0.78);
	win = mix(win, shop, ground) * walls * step(0.3, wpos.y);
	float fr = step(0.11, f.x) * step(f.x, 0.89) * step(0.17, f.y) * step(f.y, 0.85);
	float frs = step(0.02, f.x) * step(f.x, 0.98) * step(0.08, f.y) * step(f.y, 0.84);
	fr = mix(fr, frs, ground) * walls * step(0.3, wpos.y);
	float lit = step(0.52 - night * 0.2, hash21(id + vec2(seed * 7.0, 3.0)));
	float dist = length(VERTEX);
	vec3 wall;
	if (DETAIL <= 0) {
		wall = wall_color.rgb * (0.88 + 0.12 * hash21(vec2(id.y, seed * 5.0)));
	} else {
		float g = fbm(vec2(u * 0.35, wpos.y * 0.12) + seed * 9.0);
		float streak = vnoise(vec2(u * 2.5, wpos.y * 0.04 + seed));
		wall = wall_color.rgb * (0.78 + 0.35 * g) * (0.92 + 0.12 * streak);
	}
	if (DETAIL >= 2) {
		// suciedad cerca del suelo y vetas de lluvia bajo las ventanas
		wall *= mix(0.7, 1.0, smoothstep(0.0, 3.0, wpos.y));
		float drip = vnoise(vec2(u * 6.0 + seed * 3.0, wpos.y * 0.25));
		wall *= 1.0 - 0.12 * smoothstep(0.55, 0.95, drip) * walls * (1.0 - win);
		// Grano fino de estuco/hormigón sólo cerca; no añadir geometría a las fachadas.
		if (dist < 38.0) {
			float pores = vnoise(vec2(u, wpos.y) * 19.0 + seed * 11.0);
			wall *= 0.94 + pores * 0.12;
		}
	}
	float brick = 0.0;
	vec2 bp = vec2(u, wpos.y);
	if (DETAIL >= 2 && dist < 75.0) {
		brick = step(0.6, fract(seed * 37.0)) * walls * (1.0 - win) * (1.0 - fr);
		float bh = brick_h(bp);
		vec2 bid = floor(vec2(bp.x / 0.24 + mod(floor(bp.y / 0.075), 2.0) * 0.5, bp.y / 0.075));
		vec3 bcol = mix(vec3(0.55, 0.27, 0.2), vec3(0.42, 0.2, 0.16), hash21(bid));
		bcol = mix(bcol, wall_color.rgb * 0.9, 0.25);
		vec3 mortar = vec3(0.62, 0.6, 0.56);
		wall = mix(wall, mix(mortar, bcol, bh), brick * (1.0 - smoothstep(30.0, 70.0, dist)));
	}
	wall *= mix(1.0, 0.8, wet);
	float ledge = step(f.y, 0.07);
	wall *= 1.0 - 0.2 * ledge * walls;
	wall = mix(wall, vec3(0.92, 0.94, 0.98), snow * ledge * walls * 0.9);
	vec3 frame_col = wall * 0.55;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 glass = mix(vec3(0.05, 0.09, 0.14), vec3(0.45, 0.62, 0.8), fres * 0.8);
	if (DETAIL >= 2) {
		float curtain = step(0.72, hash21(id + vec2(9.1, seed * 3.0)));
		glass = mix(glass, vec3(0.32, 0.27, 0.22), curtain * 0.65 * (1.0 - lit));
		// reflejo del cielo difuso en el vidrio
		glass += vec3(0.1, 0.14, 0.2) * smoothstep(0.3, 0.8, f.y) * (1.0 - night);
	}
	vec3 col = mix(wall, frame_col, fr * (1.0 - win));
	col = mix(col, glass, win);
	float mul = 0.0;
	if (DETAIL >= 2) {
		// parteluces, repisas, dinteles, juntas de paneles y toldos de los comercios
		mul = clamp(step(abs(f.x - 0.5), 0.026) + step(abs(f.y - 0.52), 0.02), 0.0, 1.0) * win * (1.0 - ground);
		col = mix(col, frame_col * 0.85, mul);
		float sill = step(0.19, f.y) * step(f.y, 0.225) * step(0.13, f.x) * step(f.x, 0.87) * walls * (1.0 - ground) * step(0.3, wpos.y);
		col = mix(col, wall * 1.3, sill);
		float lintel = step(0.82, f.y) * step(f.y, 0.855) * step(0.13, f.x) * step(f.x, 0.87) * walls * (1.0 - ground) * step(0.3, wpos.y);
		col = mix(col, wall * 0.7, lintel);
		float seam = clamp(step(f.x, 0.012) + step(0.988, f.x) + step(f.y, 0.012), 0.0, 1.0) * walls * (1.0 - win);
		col *= 1.0 - 0.12 * seam;
		float awn = ground * step(0.80, f.y) * step(f.y, 0.96) * walls * step(0.3, wpos.y) * step(0.45, hash21(id + vec2(2.3, seed * 5.0)));
		float stripe = step(0.5, fract(u * 1.4));
		vec3 awc = mix(vec3(0.72, 0.12, 0.1), vec3(0.9, 0.86, 0.72), stripe);
		vec3 awb = mix(vec3(0.12, 0.3, 0.5), vec3(0.85, 0.88, 0.92), stripe);
		awc = mix(awc, awb, step(0.5, hash21(id + vec2(8.8, 1.1))));
		col = mix(col, awc, awn);
	}
	float rn = (DETAIL >= 1) ? vnoise(wpos.xz * 1.5) : 0.5;
	vec3 roofc = vec3(0.2, 0.2, 0.22) * (0.8 + 0.4 * rn);
	col = mix(col, roofc, roofm);
	col = mix(col, vec3(0.93, 0.95, 1.0), snow * roofm);
	vec3 warm = mix(vec3(1.0, 0.82, 0.5), vec3(0.7, 0.85, 1.0), step(0.85, hash21(id + vec2(5.1, 1.3))));
	ALBEDO = col;
	EMISSION = warm * win * (1.0 - mul) * lit * night * 1.4 * (0.6 + 0.4 * ground);
	ROUGHNESS = mix(mix(0.88, 0.5, wet), 0.08, win);
	METALLIC = win * 0.5;
	SPECULAR = mix(0.3, 0.8, win);
//NM{
	if (dist < 60.0) {
		// relieve procedural del ladrillo
		vec2 e = vec2(0.01, 0.0);
		float hx = brick_h(bp + e.xy) - brick_h(bp - e.xy);
		float hy = brick_h(bp + e.yx) - brick_h(bp - e.yx);
		float k = brick * (1.0 - smoothstep(25.0, 60.0, dist)) * 14.0;
		vec3 nm = normalize(vec3(-hx * k, -hy * k, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

## Lluvia y nieve: las gotas no se dibujan dentro de las zonas techadas (za = cx, cz, mitad x, mitad z; zb.x = altura del techo).
const PRECIP = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.75, 0.82, 0.95, 0.4);
uniform vec4 za0; uniform vec4 zb0;
uniform vec4 za1; uniform vec4 zb1;
uniform vec4 za2; uniform vec4 zb2;
uniform vec4 za3; uniform vec4 zb3;
uniform vec4 za4; uniform vec4 zb4;
uniform vec4 za5; uniform vec4 zb5;
varying float vis;
float inz(vec3 w, vec4 a, vec4 b) {
	return step(abs(w.x - a.x), a.z) * step(abs(w.z - a.y), a.w) * step(w.y, b.x);
}
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float h = inz(w, za0, zb0);
	h = max(h, inz(w, za1, zb1));
	h = max(h, inz(w, za2, zb2));
	h = max(h, inz(w, za3, zb3));
	h = max(h, inz(w, za4, zb4));
	h = max(h, inz(w, za5, zb5));
	vis = 1.0 - h;
}
void fragment() {
	if (vis < 0.5) {
		discard;
	}
	ALBEDO = col.rgb;
	ALPHA = col.a;
}
"""

const ROAD = """
shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
uniform float road_hw = 6.0;
uniform float total_hw = 9.0;
uniform float lines = 1.0;
varying vec3 wp;
@NOISE@
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX);
	float u = (UV.x * 2.0 - 1.0) * total_hw;
	float s = UV.y;
	float au = abs(u);
	// borde irregular: el hombro de grava termina de forma natural
	float jag = vnoise(vec2(s * 0.45, 3.7));
	if (au > road_hw + 0.9 + 1.9 * jag) {
		discard;
	}
	float n = (DETAIL >= 1) ? fbm(wp.xz * 0.9) : 0.5;
	float grain = (DETAIL >= 2) ? vnoise(wp.xz * 9.0) : 0.5;
	float edge = road_hw + 0.15 * jag;
	float rd = 1.0 - smoothstep(edge - 0.12, edge + 0.12, au);
	vec3 asph = vec3(0.12, 0.12, 0.13) * (0.8 + 0.5 * n) * (0.9 + 0.2 * grain);
	vec3 grav = vec3(0.36, 0.31, 0.25) * (0.75 + 0.5 * n) * (0.82 + 0.36 * grain);
	vec3 col = mix(grav, asph, rd);
	float wear = exp(-pow((au - road_hw * 0.5) / 1.1, 2.0)) * rd;
	col *= 1.0 - 0.18 * wear;
	if (DETAIL >= 2) {
		float crack = step(0.93, vnoise(wp.xz * 1.7)) * step(0.5, vnoise(wp.xz * 0.3));
		col *= 1.0 - 0.35 * crack * rd;
		float repair = step(0.8, vnoise(wp.xz * 0.21 + vec2(3.7, 9.2)));
		col *= 1.0 - 0.1 * repair * rd;
		col *= 1.0 - 0.18 * smoothstep(0.55, 0.9, vnoise(wp.xz * 0.8)) * wear;
		// arena y polvo acumulado hacia los bordes
		col = mix(col, grav * 0.9, smoothstep(road_hw - 1.6, road_hw, au) * 0.35 * rd);
	}
	if (lines > 0.5) {
		float worn = (DETAIL >= 1) ? 0.75 + 0.25 * vnoise(wp.xz * 5.0) : 0.9;
		float dash = step(0.5, fract(s / 8.0));
		vec3 paint_y = vec3(0.85, 0.68, 0.08);
		vec3 paint_w = vec3(0.8, 0.8, 0.78);
		col = mix(col, paint_y * worn, step(au, 0.18) * dash * rd);
		col = mix(col, paint_w * worn, step(abs(au - (road_hw - 0.85)), 0.12) * rd);
	}
	float puddle = 0.0;
	if (wet > 0.01 && DETAIL >= 1) {
		float pn = fbm(wp.xz * 0.12 + vec2(7.3, 2.1));
		puddle = smoothstep(0.52, 0.60, pn) * wet * (1.0 - snow) * rd;
		col *= mix(1.0, 0.72, wet);
		col = mix(col, col * 0.55, puddle);
		if (DETAIL >= 2) {
			vec2 g = wp.xz * 1.6;
			vec2 cid = floor(g);
			vec2 cf = fract(g) - 0.5;
			float ph = fract(TIME * 0.9 + hash21(cid) * 5.0);
			float ring = (1.0 - smoothstep(0.0, 0.035, abs(length(cf) - ph * 0.5))) * (1.0 - ph) * step(0.6, hash21(cid + vec2(3.1, 1.7)));
			col += vec3(ring) * 0.3 * puddle;
		}
	} else if (wet > 0.01) {
		col *= mix(1.0, 0.72, wet);
	}
	col = mix(col, vec3(0.9, 0.92, 0.96) * (0.92 + 0.08 * grain), snow * (0.95 - 0.5 * wear));
	ALBEDO = col;
	float rough = mix(0.82 - 0.2 * n, 0.35, wet);
	rough = mix(rough, 0.04, puddle);
	ROUGHNESS = mix(mix(rough, 1.0, 1.0 - rd), 0.9, snow);
	SPECULAR = mix(0.35, 0.95, max(puddle, wet * 0.4));
	METALLIC = puddle * 0.2;
//NM{
	if (dist < 45.0) {
		vec2 q = wp.xz * 26.0;
		float h0 = vnoise(q);
		float hx = vnoise(q + vec2(0.7, 0.0)) - h0;
		float hy = vnoise(q + vec2(0.0, 0.7)) - h0;
		float fade = (1.0 - smoothstep(15.0, 45.0, dist)) * (1.0 - puddle) * (1.0 - snow);
		vec3 nm = normalize(vec3(-hx * 1.6 * fade, -hy * 1.6 * fade, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

const TERRAIN = """
shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying vec3 wp;
varying vec3 wn;
@NOISE@
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float dist = length(VERTEX);
	float h = wp.y;
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float n1 = (DETAIL >= 1) ? fbm(wp.xz * 0.05) : 0.5;
	float n2 = (DETAIL >= 2) ? fbm(wp.xz * 0.6) : 0.4;
	float n3 = (DETAIL >= 1) ? vnoise(wp.xz * 7.0) : 0.5;
	float n4 = (DETAIL >= 1) ? fbm(wp.xz * 0.012) : 0.5;
	vec3 a = vec3(0.14, 0.38, 0.1);
	vec3 b = vec3(0.32, 0.52, 0.15);
	vec3 dry = vec3(0.46, 0.44, 0.2);
	vec3 grass = mix(a, b, n1);
	grass = mix(grass, dry, smoothstep(0.62, 0.9, n2) * 0.4);
	grass *= 0.82 + 0.34 * n3;
	if (DETAIL >= 3) {
		float nearf = 1.0 - smoothstep(18.0, 70.0, dist);
		float tuft = vnoise(wp.xz * 2.3);
		float blades = vnoise(wp.xz * vec2(46.0, 61.0));
		float blades2 = vnoise(wp.xz * vec2(95.0, 80.0) + 11.0);
		float shade = (0.65 + 0.5 * blades) * (0.8 + 0.3 * blades2) * (0.75 + 0.5 * tuft);
		grass = mix(grass, grass * shade, nearf);
		float fl = step(0.985, hash21(floor(wp.xz * 5.0))) * nearf;
		vec3 fcol = mix(vec3(0.95, 0.9, 0.3), vec3(0.95, 0.95, 0.95), step(0.5, hash21(floor(wp.xz * 5.0) + 3.3)));
		grass = mix(grass, fcol, fl * 0.8);
	}
	// bosque de altura: verde oscuro con la elevacion
	vec3 forest = vec3(0.08, 0.22, 0.10) * (0.8 + 0.5 * n1);
	grass = mix(grass, forest, smoothstep(45.0, 115.0, h + (n4 - 0.5) * 40.0));
	// tierra en laderas suaves
	vec3 dirt = vec3(0.36, 0.27, 0.17) * (0.8 + 0.4 * n2);
	grass = mix(grass, dirt, smoothstep(0.10, 0.30, slope) * 0.8);
	// roca con estratos
	float strata = vnoise(vec2(wp.y * 0.45 + n1 * 3.0, (wp.x + wp.z) * 0.02));
	vec3 rock = mix(vec3(0.30, 0.29, 0.28), vec3(0.52, 0.48, 0.43), strata) * (0.85 + 0.3 * n3);
	float rockw = smoothstep(0.26, 0.46, slope + (n2 - 0.5) * 0.12);
	vec3 col = mix(grass, rock, rockw);
	// nieve en las cumbres
	float cap = smoothstep(135.0, 175.0, h + (n1 - 0.5) * 40.0) * (1.0 - smoothstep(0.45, 0.7, slope));
	col = mix(col, vec3(0.93, 0.95, 0.99) * (0.92 + 0.08 * n3), cap);
	col *= mix(1.0, 0.8, wet);
	col = mix(col, vec3(0.92, 0.94, 0.98) * (0.92 + 0.08 * n3), snow * (1.0 - rockw * 0.6));
	ALBEDO = col;
	ROUGHNESS = mix(mix(1.0, 0.78, rockw), 0.7, wet);
//NM{
	if (dist < 55.0) {
		vec2 q = wp.xz * vec2(30.0, 38.0);
		float h0 = vnoise(q) * 0.6 + vnoise(wp.xz * 2.3) * 0.5;
		float hx = vnoise(q + vec2(0.5, 0.0)) * 0.6 + vnoise(wp.xz * 2.3 + vec2(0.02, 0.0)) * 0.5 - h0;
		float hy = vnoise(q + vec2(0.0, 0.5)) * 0.6 + vnoise(wp.xz * 2.3 + vec2(0.0, 0.02)) * 0.5 - h0;
		float fade = (1.0 - smoothstep(15.0, 55.0, dist)) * (1.0 - snow);
		vec3 nm = normalize(vec3(-hx * 1.8 * fade, -hy * 1.8 * fade, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

const ASPHALT = """
shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying vec3 wp;
@NOISE@
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float P = @P@;
	float R = @R@;
	float off = @OFF@;
	float dist = length(VERTEX);
	float lx = mod(wp.x + off, P) - P * 0.5;
	float lz = mod(wp.z + off, P) - P * 0.5;
	float n = (DETAIL >= 1) ? fbm(wp.xz * 0.9) : 0.5;
	float grain = (DETAIL >= 2) ? vnoise(wp.xz * 9.0) : 0.5;
	vec3 col = vec3(0.12, 0.12, 0.13) * (0.8 + 0.5 * n) * (0.9 + 0.2 * grain);
	float inx = step(abs(lx), R * 0.5);
	float inz = step(abs(lz), R * 0.5);
	float xr = inx * (1.0 - inz);
	float zr = inz * (1.0 - inx);
	float wearx = exp(-pow((abs(lx) - 3.6) / 1.1, 2.0)) * xr;
	float wearz = exp(-pow((abs(lz) - 3.6) / 1.1, 2.0)) * zr;
	col *= 1.0 - 0.18 * max(wearx, wearz);
	if (DETAIL >= 2) {
		float crack = step(0.93, vnoise(wp.xz * 1.7)) * step(0.5, vnoise(wp.xz * 0.3));
		col *= 1.0 - 0.35 * crack;
		// parches de asfalto reparado y manchas de aceite en las huellas
		float repair = step(0.8, vnoise(wp.xz * 0.21 + vec2(3.7, 9.2)));
		col *= 1.0 - 0.1 * repair;
		col *= 1.0 - 0.18 * smoothstep(0.55, 0.9, vnoise(wp.xz * 0.8)) * max(wearx, wearz);
	}
	float dz = step(0.5, fract(wp.z / 8.0));
	float dx = step(0.5, fract(wp.x / 8.0));
	vec3 paint_y = vec3(0.85, 0.68, 0.08);
	vec3 paint_w = vec3(0.8, 0.8, 0.78);
	float worn = (DETAIL >= 1) ? 0.75 + 0.25 * vnoise(wp.xz * 5.0) : 0.9;
	col = mix(col, paint_y * worn, xr * step(abs(lx), 0.18) * dz);
	col = mix(col, paint_y * worn, zr * step(abs(lz), 0.18) * dx);
	col = mix(col, paint_w * worn, xr * step(abs(abs(lx) - 7.2), 0.12));
	col = mix(col, paint_w * worn, zr * step(abs(abs(lz) - 7.2), 0.12));
	float cwx = xr * step(8.6, abs(lz)) * step(abs(lz), 11.0) * step(0.5, fract(wp.x / 1.4));
	float cwz = zr * step(8.6, abs(lx)) * step(abs(lx), 11.0) * step(0.5, fract(wp.z / 1.4));
	col = mix(col, paint_w * worn, max(cwx, cwz));
	float puddle = 0.0;
	if (wet > 0.01 && DETAIL >= 1) {
		float pn = fbm(wp.xz * 0.12 + vec2(7.3, 2.1));
		puddle = smoothstep(0.52, 0.60, pn) * wet * (1.0 - snow);
		col *= mix(1.0, 0.72, wet);
		col = mix(col, col * 0.55, puddle);
		if (DETAIL >= 2) {
			vec2 g = wp.xz * 1.6;
			vec2 cid = floor(g);
			vec2 cf = fract(g) - 0.5;
			float ph = fract(TIME * 0.9 + hash21(cid) * 5.0);
			float ring = (1.0 - smoothstep(0.0, 0.035, abs(length(cf) - ph * 0.5))) * (1.0 - ph) * step(0.6, hash21(cid + vec2(3.1, 1.7)));
			col += vec3(ring) * 0.3 * puddle;
		}
	} else if (wet > 0.01) {
		col *= mix(1.0, 0.72, wet);
	}
	float tracks = max(wearx, wearz);
	col = mix(col, vec3(0.9, 0.92, 0.96) * (0.92 + 0.08 * grain), snow * (0.95 - 0.5 * tracks));
	ALBEDO = col;
	float rough = mix(0.82 - 0.2 * n, 0.35, wet);
	rough = mix(rough, 0.04, puddle);
	ROUGHNESS = mix(rough, 0.9, snow);
	SPECULAR = mix(0.35, 0.95, max(puddle, wet * 0.4));
	METALLIC = puddle * 0.2;
//NM{
	if (dist < 45.0) {
		// grano del asfalto con relieve (solo cerca de la cámara)
		vec2 q = wp.xz * 26.0;
		float h0 = vnoise(q);
		float hx = vnoise(q + vec2(0.7, 0.0)) - h0;
		float hy = vnoise(q + vec2(0.0, 0.7)) - h0;
		float fade = (1.0 - smoothstep(15.0, 45.0, dist)) * (1.0 - puddle) * (1.0 - snow);
		vec3 nm = normalize(vec3(-hx * 1.6 * fade, -hy * 1.6 * fade, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

const SIDEWALK = """
shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying vec3 wp;
@NOISE@
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX);
	vec2 uv = wp.xz / 2.0;
	vec2 f = fract(uv);
	float grout = 1.0 - step(0.025, f.x) * step(0.025, f.y);
	float n = (DETAIL >= 1) ? fbm(wp.xz * 0.6) : 0.5;
	vec3 col = vec3(0.62, 0.61, 0.58) * (0.82 + 0.3 * n);
	col *= 1.0 - 0.28 * grout;
	col *= 0.94 + 0.12 * hash21(floor(uv));
	if (DETAIL >= 2) {
		// desportillado y manchas en las losas
		float chip = smoothstep(0.78, 0.95, vnoise(wp.xz * 3.1));
		col *= 1.0 - 0.14 * chip;
		col = mix(col, col * vec3(0.9, 0.95, 0.85), smoothstep(0.6, 0.9, vnoise(wp.xz * 0.45)) * 0.5);
	}
	col *= mix(1.0, 0.75, wet);
	col = mix(col, vec3(0.92, 0.94, 0.98) * (0.93 + 0.07 * n), snow);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.92, 0.5, wet), 0.9, snow);
//NM{
	if (dist < 40.0) {
		float h = grout * -1.0 + vnoise(wp.xz * 22.0) * 0.35;
		float hx = (1.0 - step(0.025, fract(uv.x + 0.012))) - (1.0 - step(0.025, fract(uv.x - 0.012)));
		float hy = (1.0 - step(0.025, fract(uv.y + 0.012))) - (1.0 - step(0.025, fract(uv.y - 0.012)));
		float gx = vnoise(wp.xz * 22.0 + vec2(0.6, 0.0)) - vnoise(wp.xz * 22.0 - vec2(0.6, 0.0));
		float gy = vnoise(wp.xz * 22.0 + vec2(0.0, 0.6)) - vnoise(wp.xz * 22.0 - vec2(0.0, 0.6));
		float fade = 1.0 - smoothstep(12.0, 40.0, dist);
		vec3 nm = normalize(vec3((-hx * 0.8 - gx * 0.5) * fade, (-hy * 0.8 - gy * 0.5) * fade, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

const GRASS = """
shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying vec3 wp;
@NOISE@
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX);
	float n1 = (DETAIL >= 1) ? fbm(wp.xz * 0.05) : 0.5;
	float n2 = (DETAIL >= 2) ? fbm(wp.xz * 0.6) : 0.4;
	float n3 = (DETAIL >= 1) ? vnoise(wp.xz * 7.0) : 0.5;
	vec3 a = vec3(0.14, 0.38, 0.1);
	vec3 b = vec3(0.32, 0.52, 0.15);
	vec3 dry = vec3(0.46, 0.44, 0.2);
	vec3 col = mix(a, b, n1);
	col = mix(col, dry, smoothstep(0.62, 0.9, n2) * 0.4);
	col *= 0.82 + 0.34 * n3;
	if (DETAIL >= 3) {
		// hierba con matas, briznas finas y florecillas (se funde con el color medio a lo lejos)
		float nearf = 1.0 - smoothstep(18.0, 70.0, dist);
		float tuft = vnoise(wp.xz * 2.3);
		float blades = vnoise(wp.xz * vec2(46.0, 61.0));
		float blades2 = vnoise(wp.xz * vec2(95.0, 80.0) + 11.0);
		float shade = (0.65 + 0.5 * blades) * (0.8 + 0.3 * blades2) * (0.75 + 0.5 * tuft);
		col = mix(col, col * shade, nearf);
		float fl = step(0.985, hash21(floor(wp.xz * 5.0))) * nearf;
		vec3 fcol = mix(vec3(0.95, 0.9, 0.3), vec3(0.95, 0.95, 0.95), step(0.5, hash21(floor(wp.xz * 5.0) + 3.3)));
		col = mix(col, fcol, fl * 0.8);
	}
	col *= mix(1.0, 0.8, wet);
	col = mix(col, vec3(0.92, 0.94, 0.98) * (0.92 + 0.08 * n3), snow);
	ALBEDO = col;
	ROUGHNESS = mix(1.0, 0.7, wet);
//NM{
	if (dist < 55.0) {
		vec2 q = wp.xz * vec2(30.0, 38.0);
		float h0 = vnoise(q) * 0.6 + vnoise(wp.xz * 2.3) * 0.5;
		float hx = vnoise(q + vec2(0.5, 0.0)) * 0.6 + vnoise(wp.xz * 2.3 + vec2(0.02, 0.0)) * 0.5 - h0;
		float hy = vnoise(q + vec2(0.0, 0.5)) * 0.6 + vnoise(wp.xz * 2.3 + vec2(0.0, 0.02)) * 0.5 - h0;
		float fade = (1.0 - smoothstep(15.0, 55.0, dist)) * (1.0 - snow);
		vec3 nm = normalize(vec3(-hx * 1.8 * fade, -hy * 1.8 * fade, 1.0));
		NORMAL_MAP = nm * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
//NM}
}
"""

const FOLIAGE = """
shader_type spatial;
uniform float snow = 0.0;
uniform float wet = 0.0;
varying float upn;
@NOISE@
void vertex() {
	upn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (DETAIL >= 1) {
		float ph = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.51;
		float s = sin(TIME * 1.4 + ph) * 0.05 + sin(TIME * 2.7 + ph * 1.7) * 0.02;
		VERTEX.x += s * (VERTEX.y + 2.0);
		VERTEX.z += s * 0.6 * (VERTEX.y + 2.0);
	}
}
void fragment() {
	vec3 c;
	if (DETAIL <= 0) {
		c = COLOR.rgb * 0.95;
	} else {
		float n = vnoise(UV * 28.0);
		c = COLOR.rgb * (0.7 + 0.5 * n);
		if (DETAIL >= 2) {
			// grupos de hojas: claro arriba, oscuro en el interior
			float leaf = vnoise(UV * 70.0 + vec2(3.0, 7.0));
			c *= 0.85 + 0.3 * leaf;
			c *= mix(0.78, 1.08, smoothstep(-0.2, 0.9, upn));
		}
	}
	c *= mix(1.0, 0.82, wet);
	c = mix(c, vec3(0.92, 0.94, 0.98), snow * smoothstep(0.0, 0.5, upn));
	ALBEDO = c;
	ROUGHNESS = 0.85;
	BACKLIGHT = c * ((DETAIL >= 2) ? 0.45 : 0.35);
}
"""

const WATER = """
shader_type spatial;
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.32);
uniform vec3 shallow : source_color = vec3(0.2, 0.5, 0.6);
varying vec3 wp;
@NOISE@
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.7;
	float w1 = fbm(p + vec2(TIME * 0.15, TIME * 0.1));
	float w2 = (DETAIL >= 1) ? fbm(p * 1.7 - vec2(TIME * 0.12, TIME * 0.2)) : w1;
	float w = w1 * 0.6 + w2 * 0.4;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, w);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	NORMAL = normalize(NORMAL + vec3(w1 - 0.5, 0.0, w2 - 0.5) * ((DETAIL >= 3) ? 0.4 : 0.25));
	ALPHA = mix(0.8, 0.96, fres);
}
"""

const POST = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vignette = 0.38;
uniform float grain = 0.03;
uniform float blur = 0.0;
uniform float t = 0.0;
void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	float edge = smoothstep(0.05, 0.6, length(q));
	float lod = blur * (0.35 + 0.65 * edge);
	vec3 c = textureLod(screen_tex, SCREEN_UV, lod).rgb;
	float v = 1.0 - smoothstep(0.25, 0.85, length(q));
	c *= mix(1.0, v, vignette);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(lum), c, 1.08);
	c = mix(c, c * vec3(1.03, 1.0, 0.96), 0.5);
	float g = fract(sin(dot(SCREEN_UV * vec2(1920.0, 1080.0) + vec2(t * 60.0, t * 17.0), vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
"""
