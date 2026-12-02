extends AudioStreamPlayer
## Una voz por intervención, identificada con el mismo nombre del guion para Loquendo.
const Bank=preload("res://voces/banco_voces.gd")
const MUSIC_DUCK=.22
static var _active:Dictionary={}
var game
var current_id:=""
var current_text:=""
var voiced:=false
var play_count:=0
func _init():process_mode=Node.PROCESS_MODE_ALWAYS
func _ready():finished.connect(_on_finished)
static func line_id(prefix:String,number:int,speaker:String)->String:
	return "%s_%03d_%s"%[prefix,number,"moises" if speaker=="moisex" else speaker]
static func any_playing()->bool:
	for id in _active.keys():
		var player:AudioStreamPlayer=_active[id].get_ref()
		if not is_instance_valid(player) or not player.playing:_active.erase(id)
	return not _active.is_empty()
func play_line(prefix:String,number:int,speaker:String,text:String)->bool:
	if prefix.is_empty():clear();return false
	var id:=line_id(prefix,number,speaker)
	# Un cambio de plano o un repintado del mismo subtítulo no repite la frase.
	if id==current_id and text==current_text:return voiced
	clear()
	current_id=id;current_text=text
	var clip:AudioStream=Bank.CLIPS.get(id)
	if clip==null or Bank.TEXTS.get(id,"")!=text:return false
	# Evitar solapamientos incluso si dos controladores entregan la siguiente línea.
	for key in _active.keys():
		var other:AudioStreamPlayer=_active[key].get_ref()
		if is_instance_valid(other) and other!=self:other.clear()
	stream=clip
	volume_db=-1.0
	pitch_scale=1.0
	voiced=true
	play_count+=1
	play()
	_active[get_instance_id()]=weakref(self)
	_refresh_music()
	return true
func clear():
	stop();stream=null
	_active.erase(get_instance_id())
	current_id="";current_text="";voiced=false
	_refresh_music()
func _on_finished():
	# Una señal pendiente de una reproducción anterior no detiene la nueva.
	if playing:return
	_active.erase(get_instance_id())
	stream=null
	_refresh_music()
func _refresh_music():
	if is_instance_valid(game) and is_instance_valid(game.get("music")) and is_instance_valid(game.get("radio_player")):
		game._update_music(0.0)
func _exit_tree():
	_active.erase(get_instance_id())
	stop();stream=null
