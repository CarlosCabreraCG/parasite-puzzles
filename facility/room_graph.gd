class_name RoomGraph
extends RefCounted


## Camino con menos puertas entre dos habitaciones. Vacío si son la misma o no hay conexión.
## door_rooms: id de puerta -> [habitación, habitación].
static func find_path(door_rooms: Dictionary, from: StringName, to: StringName) -> Array[StringName]:
	var path: Array[StringName] = []
	var came_from := {from: []}
	var queue: Array[StringName] = [from]
	while not queue.is_empty() and not came_from.has(to):
		var room: StringName = queue.pop_front()
		for door: StringName in door_rooms:
			var rooms: Array = door_rooms[door]
			var index := rooms.find(room)
			if index == -1:
				continue
			var next: StringName = rooms[1 - index]
			if not came_from.has(next):
				came_from[next] = [room, door]
				queue.append(next)
	if not came_from.has(to):
		return path
	var current := to
	while current != from:
		path.push_front(came_from[current][1])
		current = came_from[current][0]
	return path
