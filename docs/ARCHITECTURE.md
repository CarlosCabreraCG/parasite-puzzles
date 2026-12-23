# Arquitectura y contratos

Leer junto con `brief.md`. Este documento manda sobre los contratos entre módulos.

## Diseño cerrado del prototipo
- El jugador siempre es el científico. El parásito usa el cuerpo mediante una IA guionizada.
- **Científico despierto:** el parásito está en su sueño persiguiendo a un "falso científico", el
  subconsciente del científico, que huye. Cuando lo alcanza, el parásito toma el control.
- **Parásito despierto:** el jugador está en el mundo onírico. Despierta al resolver un puzle o, en
  algunas ocasiones, al destruir la forma subconsciente del parásito en un duelo sin puzle.
- La IA tarda en cada obstáculo según su dificultad. Si el jugador falla en el sueño, pierde tiempo;
  no hay game over.
- El mundo físico conserva su estado y sigue avanzando mientras el jugador sueña.

## Reglas
- `GameState` es la única fuente de verdad persistente. Los nodos reflejan ese estado y se refrescan con
  `EventBus.state_restored`. Los managers no guardan copias propias de datos persistentes.
- Toda acción sobre el mundo físico pasa por `WorldActions.request(actor, target_id, action, params)`.
  Solo puede actuar quien controla el cuerpo. El jugador y la IA usan los mismos registros.
- Solo `GameDirector` (integración) llama a `ConsciousnessManager.request_switch`. Los demás emiten
  `subconscious_caught` o `dream_finished`.
- La lógica debe funcionar sin escenas ni interfaz, para probarla y para el modo online.
- Ids compartidos en `core/ids.gd`. Tipos estáticos siempre. Textos de juego en español.
- Sin dependencias externas. Modelos propios en `assets/models/`, generados con `tools/blender/`; las
  colisiones son primitivas. Escenas instanciables por separado.
- `ScientistFigure` anima por código las piezas de `scientist.glb` (cuerpo poseído y falso científico).

## Propiedad de carpetas
| Módulo | Carpetas | Autoload |
|---|---|---|
| Núcleo (orquestador) | `core/ docs/ tools/ project.godot tests/run_tests* tests/test_case.gd` | varios |
| Jugador | `player/ ui/ scenes/player/` | `Inventory` |
| Puzles | `puzzles/ scenes/puzzles/ resources/puzzle_components/` | `PuzzleManager` |
| Instalación | `facility/ scenes/facility/ resources/sectors/` | `FacilityManager` |
| Parásito | `parasite/ resources/memories/ resources/parasite_capabilities/` | `ParasiteManager` |
| Sueño | `dream/ scenes/dream/` | `DreamManager` |
| Partida | `game/ scenes/main.tscn` | — |
| Online | `multiplayer/ scenes/multiplayer/` | `NetworkManager`, `SessionManager`, `Synchronization` |

Cada módulo añade `tests/test_<modulo>*.gd`. No se editan carpetas ajenas.

## Contratos públicos
**Inventory** — sección `INVENTORY` (id → int). `get_amount(id) -> int`, `has_items(cost: Dictionary) -> bool`,
`add(id, n) -> void`, `consume(cost: Dictionary) -> bool` (atómico). Emite `item_changed`.

**PuzzleManager** — sección `MECHANISMS`. Grafo de componentes por mecanismo.
`create_mechanism(id, definition: Dictionary) -> bool`, `has_mechanism(id) -> bool`,
`set_input(id, component_id, active: bool) -> bool`, `get_output(id) -> bool`,
`add_component(id, component_id, type: StringName) -> bool`, `remove_component(id, component_id) -> bool`,
`connect_components(id, from, to) -> bool`, `disconnect_components(id, from, to) -> bool`,
`get_difficulty(id) -> int` (0-5, crece con lo que el jugador construye), `advance(delta)` para temporizadores.
Emite `mechanism_output_changed`. Rechaza ciclos y conexiones que excedan los límites.
Al crear un mecanismo que ya existe en `GameState`, conserva el estado guardado.

**FacilityManager** — sección `DOORS`: `{open, locked, powered}`. `register_door(id, config: Dictionary)`,
`is_open(id) -> bool`, `is_locked(id) -> bool`, `can_pass(id) -> bool`, `set_locked(id, bool)`,
`get_rooms_of(id) -> Array[StringName]`, `find_path(from, to) -> Array[StringName]` (puertas que cruzar).
`config`: `rooms: [a, b]`, `mechanism: StringName` (opcional: la puerta queda bloqueada mientras su salida sea
falsa), `difficulty: int`. Registra `open`, `close` y `bypass` en `WorldActions`. `bypass` abre una puerta
bloqueada; su dificultad es la mayor entre la configurada y la de su mecanismo. Los sistemas de seguridad
`system_lockdown` y `system_decon` usan la acción `toggle`.

**ParasiteManager** — sección `PARASITE`. `learn(memory_id)`, `knows(memory_id) -> bool`,
`has_ability(id) -> bool`, `get_max_difficulty() -> int`, `get_room() -> StringName`,
`set_goal(door_id)`, `advance(delta)`. Actúa solo cuando controla el cuerpo y solo mediante `WorldActions`.
Duración de tarea: creciente con la dificultad; mayor si la supera sin la capacidad adecuada. Emite
`parasite_task_started/finished`, `parasite_learned`, `parasite_ability_unlocked`.

**DreamManager** — sección `DREAM`. `start_dream(dream_id) -> bool`, `finish_dream(success: bool)`,
`get_active_dream() -> StringName`, `start_pursuit(seconds: float)`, `stop_pursuit()`,
`delay_pursuit(seconds: float)`, `get_pursuit_progress() -> float`, `advance(delta)`. La persecución corre
mientras el científico está despierto y emite `pursuit_changed` y `subconscious_caught`.
Escenas oníricas instanciables: `scenes/dream/<dream_id>.tscn`.

`advance(delta)` permite probar el tiempo sin esperar: `_process` lo llama en juego.

## Partida (`game/`)
- `GameDirector`: única pieza que cambia el control. Prepara la partida, marca el objetivo y decide finales.
- `WorldContent`: coloca terminales, fuentes, objetos, documentos y cajas en los marcadores del nivel.
- `GameMain`: une nivel, jugador, interfaz y sueño activo. Avisa a `ParasiteManager.set_room` de dónde está
  el cuerpo y, al despertar, coloca al jugador donde lo dejó el parásito.
- **Sellada:** `door_decon` no se puede cruzar y su mecanismo tiene dificultad 4 o más.
- **Victoria:** el científico despierta y la puerta, sellada al dormirse, sigue sin ser cruzada.
- **Derrota:** el parásito llega a `room_isolation`.

## Ampliaciones de contratos
- `WorldActions`: cada mecanismo registra `edit` con `{method, arguments}`. El panel construye por esa vía,
  así el parásito puede observarlo y hay un único punto de validación.
- `PuzzleManager`: `mechanism_changed`, `get_mechanism`, `is_component_active`, `get_source_target`,
  `get_last_error`. En las fuentes fijas, el fusible se gasta o se recupera y el lector pide tarjeta.
- `FacilityManager.register_door` admite además `power` (mecanismo que alimenta la puerta), `manual`
  (ignora energía y confinamiento) y `airlock` (sujeta al ciclo). Con ciclo activo, `open` devuelve `true`
  pero la puerta se abre 6 s después: comprobar `can_pass`.
- `ParasiteManager`: `set_room`, `get_activity_log`, `clear_activity_log`, `get_task_duration`, `get_status`
  y la señal `destination_reached`. Los tiempos están en `parasite/parasite_timing.gd`.
- `DreamManager`: `choose_dream`, `get_scene_path`, `is_pursuit_running`. `DreamScene` se añade al árbol,
  recibe `setup(player)` y emite `completed`.

## Puzles físicos y de orden
Análisis y motivos en `docs/PUZLES_Y_SALAS.md`.
- `PuzzleTypes.PHYSICAL` (placa, receptor de haz): solo las cambia el mundo; no se registran en `WorldActions`
  ni se instalan. `PressurePlate` y `LightBeam` llaman a `PuzzleManager.set_input`, nunca en el cliente online.
- `set_input` mueve también las fuentes unidas por un engranaje. `turn_dial` gira una rueda y
  `engrave_component` (método de `edit`) fija su clave.
- `PuzzleSolver.find_steps(mechanism)` devuelve qué accionar y en qué orden; `PuzzleValidator` lo usa.
- `LightMirror` guarda su orientación en `OBJECTS[id]["step"]`.
- Calmar `puzzle_core` detiene la persecución una vez (`GameDirector.CORE_CALM_SECONDS`).

## Online (`multiplayer/`)
- El anfitrión es el científico y ejecuta toda la lógica; quien se une es el parásito y sustituye a la IA.
- `NetworkManager`: ENet, puerto 24560 por defecto y saludo con versión. `SessionManager`: roles y validación.
  `Synchronization`: todos los RPC.
- El cliente tiene `GameState.read_only` y recibe instantánea, cambios y eventos. `WorldActions.request` se
  reenvía al anfitrión, que deduce el actor de la conexión. `true` en el cliente significa enviada, no aceptada.
- Científico despierto: el cliente caza al falso científico (`DreamHunt`), con tiempo mínimo y máximo.
  Parásito despierto: maneja el cuerpo; el anfitrión cronometra el `bypass` y valida la posición.
- Solo guarda el anfitrión, en archivos propios. Si el cliente se va, vuelve la IA.
- Al cambiar mensajes o su significado, subir `NetworkManager.PROTOCOL_VERSION`.

## Mapa del prototipo
`room_corridor` conecta con laboratorio, almacén, eléctrica, seguridad y descontaminación mediante
`door_lab`, `door_storage`, `door_electrical`, `door_security` y `door_decon`. `door_isolation` une
`room_decon` con `room_isolation`. Al oeste, `room_test` da a `room_specimens` y `room_cooling`; al sur,
`room_tunnel` da a `room_core`. `room_archive` se abre desde el laboratorio y desde el bioarchivo, y
`room_break` desde seguridad y desde el túnel. Todo el acceso a `room_isolation` pasa por `door_decon`.
`ROOMS` admite `height`, `tile`, `light` y `stand`. El parásito quiere cruzar `door_decon`; el científico quiere sellarla.

## Pruebas
`bash tools/test.sh [suite...]`. `SKIP_IMPORT=1` omite la importación y `JOBS`
fija cuántas van a la vez. En un worktree, definir `GODOT` con la ruta del ejecutable de consola.
`bash tools/test_online.sh` prueba el online con dos procesos reales por 127.0.0.1 (proyecto ya importado).
