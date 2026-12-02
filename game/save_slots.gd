extends RefCounted
## Partidas independientes. La antigua partida única se copia sin borrar su origen.
const COUNT=5
const DIRECTORY="user://partidas"
const LEGACY_PATH="user://deuda_save.cfg"
const DELETED_SUFFIX=".deleted"
static var active_slot:=1
static var migration_error:=OK

static func path_for(slot:int)->String:
	return DIRECTORY+"/partida_%d.cfg"%clampi(slot,1,COUNT)

static func initialize():
	var err:=DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if err!=OK:
		migration_error=err
		return
	if FileAccess.file_exists(LEGACY_PATH) and not FileAccess.file_exists(path_for(1)+DELETED_SUFFIX) and not FileAccess.file_exists(path_for(1)) and not FileAccess.file_exists(path_for(1)+".bak"):
		var old:=ConfigFile.new()
		if old.load(LEGACY_PATH)==OK:
			migration_error=DirAccess.copy_absolute(LEGACY_PATH,path_for(1))

static func read_config(slot:int)->ConfigFile:
	var cfg:=ConfigFile.new()
	if cfg.load(path_for(slot))==OK and cfg.has_section_key("s","pos"):return cfg
	# Si se interrumpió una escritura, la última copia válida sigue siendo cargable.
	if cfg.load(path_for(slot)+".bak")==OK and cfg.has_section_key("s","pos"):return cfg
	if slot==1 and not FileAccess.file_exists(path_for(slot)+DELETED_SUFFIX) and not FileAccess.file_exists(path_for(slot)) and not FileAccess.file_exists(path_for(slot)+".bak"):
		if cfg.load(LEGACY_PATH)==OK and cfg.has_section_key("s","pos"):return cfg
	return null

static func has_save(slot:int)->bool:
	return read_config(slot)!=null

static func occupied(slot:int)->bool:
	return FileAccess.file_exists(path_for(slot)) or FileAccess.file_exists(path_for(slot)+".bak") or (slot==1 and FileAccess.file_exists(LEGACY_PATH) and not FileAccess.file_exists(path_for(slot)+DELETED_SUFFIX))

static func delete_slot(slot:int)->Error:
	if slot<1 or slot>COUNT:return ERR_INVALID_PARAMETER
	var err:=DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if err!=OK:return err
	var path:=path_for(slot)
	# Registrar el borrado evita que el guardado antiguo reaparezca al reiniciar.
	var marker:=ConfigFile.new()
	marker.set_value("partida","borrada_el",Time.get_unix_time_from_system())
	err=marker.save(path+DELETED_SUFFIX)
	if err!=OK:return err
	for suffix in ["",".bak",".tmp"]:
		if not FileAccess.file_exists(path+suffix):continue
		err=DirAccess.remove_absolute(path+suffix)
		if err!=OK:return err
	return OK

static func first_saved()->int:
	for slot in range(1,COUNT+1):
		if has_save(slot):return slot
	return 0

static func first_empty()->int:
	for slot in range(1,COUNT+1):
		if not occupied(slot):return slot
	return 0

static func write_config(cfg:ConfigFile,slot:int)->Error:
	if slot<1 or slot>COUNT:return ERR_INVALID_PARAMETER
	var err:=DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if err!=OK:return err
	var path:=path_for(slot)
	var temporary:=path+".tmp"
	err=cfg.save(temporary)
	if err!=OK:return err
	# No sustituir una copia válida por un archivo dañado de un cierre previo.
	var old:=ConfigFile.new()
	if old.load(path)==OK and old.has_section_key("s","pos"):
		err=DirAccess.copy_absolute(path,path+".bak")
		if err!=OK:
			DirAccess.remove_absolute(temporary)
			return err
	err=DirAccess.rename_absolute(temporary,path)
	return err

static func describe(slot:int)->String:
	var cfg:=read_config(slot)
	if cfg==null:return "No se pudo leer el guardado" if occupied(slot) else "Espacio vacío"
	var mission:Dictionary=cfg.get_value("misiones","datos",{})
	var total:=0
	for value in mission.get("veces",{}).values():total+=maxi(0,int(value))
	var story:Dictionary=cfg.get_value("historia","fiesta",{})
	var status:="La fiesta completada" if bool(story.get("pagada",false)) else "%d misiones completadas"%total
	var redemption:Dictionary=cfg.get_value("historia","redencion",{})
	if bool(redemption.get("dejo_necios",false)):status="Un nuevo comienzo"
	elif bool(redemption.get("carga",false)):status="La última carga completada"
	elif bool(redemption.get("confesion",false)):status="Sin mentiras completada"
	elif str(redemption.get("fase","")).begins_with("cita_"):status="Cita con Mariana · "+("Regreso a casa" if redemption.get("verdad_en_cita",false) else "Camino al puesto")
	var ending:Dictionary=cfg.get_value("historia","desenlace",{})
	if bool(ending.get("terminada",false)):status="Historia completada"
	elif bool(ending.get("traidores",false)):status="La última deuda"
	if str(ending.get("fase","")) in ["ir_mariana","final_cine"]:status="Empezar de cero · Casa de Mariana"
	return "$%d  ·  %s"%[int(cfg.get_value("s","money",500)),status]
