import os, cars, helis, weapons

def fmt(v):
    if isinstance(v, str): return '"%s"' % v
    if isinstance(v, (list, tuple)): return "[" + ",".join(fmt(x) for x in v) + "]"
    if isinstance(v, int): return str(v)
    s = ("%.4f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s

SPECS = {
    "car_sedan": cars.car("sedan"), "car_coupe": cars.car("coupe"), "car_suv": cars.car("suv"),
    "wheel": cars.wheel(1.0), "wheel_suv": cars.wheel(1.12),
    "heli_police": helis.heli("police"), "heli_news": helis.heli("news"), "heli_player": helis.heli("player"),
    "rotor_main": helis.main_rotor(), "rotor_tail": helis.tail_rotor(),
    "launcher": weapons.launcher(), "rocket": weapons.rocket(), "rocket_prop": weapons.rocket(False),
    "hand_r": weapons.hand(1), "hand_l": weapons.hand(-1),
    "forearm_r": weapons.forearm(False), "forearm_l": weapons.forearm(True),
}
out = ["extends RefCounted", "## Piezas de los modelos de vehículos, lanzacohetes y manos (generado por tools/diseno/export_gd.py).",
       "## Cada pieza: [tipo, material, ...números]. Las interpreta vehicle_kit.gd.", "", "const SPECS = {"]
for k, spec in SPECS.items():
    out.append('\t"%s": [' % k)
    for it in spec: out.append("\t\t" + fmt(it) + ",")
    out.append("\t],")
out.append("}")
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "vehicle_specs.gd"), "w", encoding="utf-8").write("\n".join(out) + "\n")
print({k: len(v) for k, v in SPECS.items()})
