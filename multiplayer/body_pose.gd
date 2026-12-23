class_name BodyPose
extends RefCounted
## Dónde está el cuerpo compartido. La última pose conocida vive en GameState.FLAGS.

const KEY := &"player_pose"
const LIFT := 0.05


static func store(pose: Dictionary) -> void:
	GameState.set_value(GameState.FLAGS, KEY, pose)


## Pose en la que aparece quien toma el cuerpo. Si se guardó en otra habitación, usa el centro de la actual.
static func resolve() -> Dictionary:
	var pose: Dictionary = GameState.get_value(GameState.FLAGS, KEY, {})
	var room := ParasiteManager.get_room()
	var target: Vector3 = pose.get("position", FacilityLayout.SPAWN_POSITION)
	if not pose.is_empty() and FacilityLayout.get_room_at(target + Vector3.UP * 0.1) != room:
		target = FacilityLayout.get_room_center(room)
	return {
		"position": target + Vector3.UP * LIFT,
		"yaw": pose.get("yaw", deg_to_rad(FacilityLayout.SPAWN_YAW)),
		"pitch": pose.get("pitch", 0.0),
	}
