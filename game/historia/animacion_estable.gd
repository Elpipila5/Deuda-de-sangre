extends RefCounted
## Cada actor conserva sus propios clips. El movimiento del mundo lo dirige el guion.
static func prepare(player:AnimationPlayer)->void:
	if player==null:return
	for name in player.get_animation_library_list():
		var source:AnimationLibrary=player.get_animation_library(name)
		var library:=AnimationLibrary.new()
		for key in source.get_animation_list():
			var clip:Animation=source.get_animation(key).duplicate(true)
			var action:String=str(key).to_lower().strip_edges()
			if action in ["idle","walk","reposo"]:
				clip.loop_mode=Animation.LOOP_LINEAR
				for track in clip.get_track_count():
					if clip.track_get_type(track)!=Animation.TYPE_POSITION_3D:continue
					var path:String=str(clip.track_get_path(track)).to_lower()
					if not (path.ends_with("hips") or not ":" in path):continue
					if clip.track_get_key_count(track)==0:continue
					var anchor:Vector3=clip.track_get_key_value(track,0)
					for index in clip.track_get_key_count(track):clip.track_set_key_value(track,index,anchor)
			else:clip.loop_mode=Animation.LOOP_NONE
			library.add_animation(key,clip)
		player.remove_animation_library(name)
		player.add_animation_library(name,library)
