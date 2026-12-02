extends RefCounted
## Las únicas cuatro pistas de radio de V1.32. El tema de apertura se conserva.
const STATIONS=[
	["Radio Libre · Tema 1", "res://music/radio_wa0015.mp3"],
	["Radio Libre · Tema 2", "res://music/radio_wa0012.mp3"],
	["Radio Libre · Tema 3", "res://music/radio_wa0013.mp3"],
	["Barrio Royalty", "res://music/radio_barrio_royalty.mp3"],
]
const OBSOLETE=["radio_syntek_diva.mp3","radio_videoplayback.mp3","radio_fernanfloo.mp3","radio_gfunk.ogg","radio_lowrider.ogg","radio_trap.ogg","radio_boombap.ogg"]
static func remove_obsolete(directory:="res://music")->Array:
	var removed:Array=[]
	# Al aplicar un ZIP sobre un proyecto, los archivos retirados siguen en disco.
	# El editor puede limpiar esta lista cerrada; un juego exportado no modifica su PCK.
	if not OS.has_feature("editor"):return removed
	var root:String=ProjectSettings.globalize_path(directory)
	for name in OBSOLETE:
		for suffix in ["",".import"]:
			var path:String=root.path_join(name+suffix)
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)==OK:removed.append(name+suffix)
	return removed
