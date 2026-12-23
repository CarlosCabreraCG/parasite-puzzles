extends Node
## Eventos entre sistemas. Solo señales: el estado persistente vive en GameState.

@warning_ignore_start("unused_signal")
signal host_change_started(from: StringName, to: StringName, reason: StringName)
signal host_changed(host: StringName, reason: StringName)

signal world_action_performed(actor: StringName, target_id: StringName, action: StringName, params: Dictionary)
signal mechanism_output_changed(mechanism_id: StringName, active: bool)
signal door_changed(door_id: StringName)
signal item_changed(item_id: StringName, amount: int)

signal parasite_learned(memory_id: StringName)
signal parasite_ability_unlocked(ability_id: StringName)
signal parasite_task_started(target_id: StringName, action: StringName, duration: float)
signal parasite_task_finished(target_id: StringName, action: StringName, success: bool)

## Persecución al subconsciente del científico mientras este está despierto (0 = lejos, 1 = alcanzado).
signal pursuit_changed(progress: float)
signal subconscious_caught
signal dream_started(dream_id: StringName)
signal dream_finished(dream_id: StringName, success: bool)

signal objective_changed(objective_id: StringName, status: StringName)
signal notification_requested(text: String, seconds: float)
signal state_restored
@warning_ignore_restore("unused_signal")
