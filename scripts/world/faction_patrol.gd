class_name FactionPatrol
extends Node3D
## Moving faction patrol craft. Game animates the orbit and uses its position for mobile scans.

var faction_id: String = "ofa"
var accent_color: Color = Color("#ffb454")


func _ready() -> void:
	var model: Node3D = ShipBuilder.build_player_ship("swift")
	model.name = "PatrolCraftModel"
	model.scale = Vector3(0.78, 0.78, 0.78)
	add_child(model)
	var beacon := OmniLight3D.new()
	beacon.light_color = accent_color
	beacon.light_energy = 2.2
	beacon.omni_range = 38.0
	beacon.position = Vector3(0.0, 1.0, 0.0)
	add_child(beacon)
