extends RefCounted
## Modelo real de deerKnife.blend, compartido por el jugador y la cinemática.
const ASSET="res://assets/historia/deer_knife.glb"
static var source:PackedScene

static func build() -> Node3D:
	if source==null: source=load(ASSET)
	var knife:Node3D=source.instantiate()
	knife.name="CuchilloDeCaza"
	return knife
