extends RefCounted
## Preparación de partidas avanzadas para pruebas que no evalúan el desbloqueo.
static func intermedias(system):
	for id in system.Data.ORDER:
		system.variant_completions[id+":clasica"]=maxi(5,system.normal_count(id))
		system.completions[id]=system.normal_count(id)+system.intermediate_count(id)

static func fiesta(system):
	intermedias(system)
	for id in system.Data.ORDER:
		system.variant_completions[id+":"+str(system.Data.VARIANTS[id]["id"])]=maxi(5,system.intermediate_count(id))
		system.completions[id]=system.normal_count(id)+system.intermediate_count(id)
