extends SceneTree
## La reflexión de uniformes compila el programa con el validador nativo de Godot, incluso sin GPU.
const Shaders=preload("res://shaders.gd")
const Fx=preload("res://explosion_fx.gd")
func _init():
	var checks=0
	var failures=[]
	for tier in 4:
		Shaders.set_detail(tier)
		for sample in [["fachada",Shaders.BUILDING,"night"],["madera",Shaders.WOOD,"weathering"],["explosion",Fx.CLOUD,"hot"]]:
			var shader=Shaders.make(sample[1])
			var uniforms=shader.get_shader_uniform_list()
			var valid=uniforms.any(func(u):return u.name==sample[2])
			checks+=1
			var label="%s calidad %d"%[sample[0],tier]
			if not valid:failures.append(label)
			print("SHADERS ","OK " if valid else "FALLO ",label)
	print("RESULTADO_SHADERS ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"validador":"compilador nativo Godot; sin imagen GPU"}))
	quit(0 if failures.is_empty() else 1)
