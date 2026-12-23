# Game Design & Technical Brief — Proyecto Científico / Parásito

> Documento de referencia para desarrollo con Claude Code y Godot.  
> Estado: propuesta conceptual y técnica inicial; los elementos marcados como **por definir** no deben tratarse como decisiones cerradas.

## 1. Visión general

### Género y formato
- Videojuego 3D de ciencia ficción, terror psicológico, exploración y puzles.
- Perspectiva principal: **primera persona**.
- Experiencia individual como base; modo multijugador asimétrico para dos jugadores como objetivo posterior.
- Motor elegido: **Godot 4.7.1**.
- Lenguaje recomendado: **GDScript**.
- Herramientas: Claude Code para programación asistida y Blender para modelado 3D.

### Premisa
El protagonista es un científico que trabaja en una instalación de investigación dedicada al estudio de restos y organismos extraterrestres recuperados después del impacto de un meteorito.

Un incidente compromete la instalación y activa el protocolo de aislamiento. Una muestra parasitaria escapa e infecta al protagonista. El organismo se integra rápidamente con su sistema nervioso y comparte su cuerpo con él.

El científico comprende que el parásito podría acabar con su vida y utilizar otros cuerpos como huéspedes. Por eso, su objetivo no es simplemente sobrevivir: quiere impedir que el organismo escape, comunicarse con el exterior y conseguir aislarlo.

El parásito tiene un objetivo opuesto: tomar el control, superar las defensas y escapar de la instalación para encontrar otros huéspedes.

Ambas consciencias alternan el control del mismo cuerpo. Cuando una controla el cuerpo en el mundo físico, la otra queda relegada a un espacio onírico donde debe luchar por recuperar el control.

### Fantasía central del jugador
El jugador no solo resuelve puzles: **prepara puzles, trampas y problemas para una inteligencia enemiga que aprende a partir de sus recuerdos, conocimientos y acciones**.

La tensión debe proceder de la anticipación, la preparación, la exploración y las consecuencias de cada decisión, no de depender exclusivamente del combate o de enemigos que persiguen constantemente al jugador.

## 2. Pilares de diseño

1. **Dualidad:** científico y parásito comparten cuerpo, pero persiguen objetivos incompatibles.
2. **Construcción y resolución:** el jugador crea obstáculos para el adversario y también debe superar los que este prepara.
3. **Conocimiento compartido:** el parásito puede acceder progresivamente a recuerdos del científico; esconder información no siempre es una solución.
4. **Adaptación narrativa:** el parásito adquiere nuevas capacidades conforme comprende al huésped y la instalación.
5. **Mundo persistente:** puertas, circuitos, trampas, recursos y cambios ambientales conservan su estado entre cambios de consciencia.
6. **Consecuencias:** una acción puede facilitar o dificultar las posibilidades de la otra consciencia.
7. **Exploración con propósito:** la instalación debe sentirse como un centro de investigación funcional, no como una sucesión arbitraria de salas de escape.

## 3. Bucle principal de juego

1. Explorar la instalación y conocer sus sistemas.
2. Identificar el siguiente objetivo de la consciencia activa.
3. Conseguir herramientas, componentes, energía o información.
4. Manipular físicamente el entorno y/o configurar mecanismos.
5. Preparar una defensa, una ruta o un puzle para la otra consciencia.
6. Resolver los obstáculos que la otra consciencia haya dejado.
7. Afrontar un cambio de control y entrar en el espacio onírico.
8. Resolver el conflicto onírico para recuperar el control.
9. Descubrir nuevas capacidades del parásito y adaptar la estrategia.
10. Avanzar hacia la contención, la comunicación exterior y la resolución narrativa.

El juego debe evitar que los puzles importantes se reduzcan a encontrar una llave escondida. El desafío debe surgir de comprender sistemas, obtener recursos, configurar condiciones y crear rutas o dependencias.

## 4. Las dos consciencias

### 4.1 Científico
Objetivos principales:
- Impedir que el parásito escape de la instalación.
- Reactivar y modificar sistemas de seguridad.
- Preparar trampas y puzles para dificultar el avance del parásito.
- Comunicarse con el exterior para informar del incidente.
- Intentar aislar al organismo en una cámara o sector de contención.
- Recuperar el control del cuerpo cuando el parásito domina.

Limitaciones y tensión:
- Es un científico, no un soldado: el combate convencional no debe ser el eje del juego.
- Tiene recursos limitados y debe desplazarse físicamente para manipular mecanismos.
- No puede modificar todos los sistemas ni proteger todas las rutas.
- Debe considerar que el parásito puede conocer sus recuerdos y procedimientos.

### 4.2 Parásito
Objetivos principales:
- Tomar el control del cuerpo.
- Explorar la instalación y descubrir rutas de escape.
- Aprender a manipular mecanismos y superar defensas.
- Acceder progresivamente a recuerdos y conocimientos del científico.
- Interrumpir la comunicación con el exterior.
- Impedir que el científico consiga aislarlo.
- Superar al científico en el espacio onírico cuando este controla el cuerpo.

El parásito no debe ser simplemente un monstruo que ataca. Su inteligencia debe expresarse en su capacidad progresiva para comprender objetos, sistemas, recuerdos, procedimientos y estrategias humanas.

## 5. Alternancia de consciencia

### Mundo físico
El cuerpo está controlado por una sola consciencia a la vez:
- Si controla el científico, el jugador actúa para contener al parásito.
- Si controla el parásito, el jugador actúa para escapar y frustrar la contención.

### Mundo onírico
La consciencia que no controla el cuerpo entra en un espacio onírico:
- Cuando el parásito controla el cuerpo, el científico debe resolver puzles para recuperar el control.
- Cuando el científico controla el cuerpo, el parásito persigue una representación onírica del científico. Esta representación huye y deja obstáculos, pero no puede escapar indefinidamente: eventualmente se desconcentra y el parásito puede alcanzarla.

### Reglas técnicas y de diseño
- El cambio de consciencia no debe reiniciar el escenario físico.
- Los estados de puertas, circuitos, objetos, recursos, trampas y sectores deben persistir.
- La transición debe estar controlada por un sistema central, no dispersa entre scripts.
- El momento y las condiciones exactas de los cambios de consciencia están **por definir**; no asumir un temporizador fijo.
- El mundo onírico debe tener puzles propios y, cuando sea posible, reflejar cambios del mundo físico.

### Conexión entre ambos mundos
Ideas posibles:
- Una puerta abierta o destruida en el laboratorio altera su representación onírica.
- Los recuerdos recuperados modifican la geometría del sueño.
- Los conocimientos científicos se convierten en herramientas o reglas para resolver puzles oníricos.
- El estado de ciertos mecanismos físicos afecta rutas, obstáculos o estructuras del espacio onírico.

Estas conexiones deben ser selectivas y legibles; no es necesario que todo cambio físico se replique literalmente en el sueño.

## 6. Construcción híbrida de puzles

**Decisión confirmada:** sistema híbrido que combina manipulación física del entorno y construcción/configuración de mecanismos lógicos.

La construcción ocurre dentro de la instalación mediante objetos, herramientas y componentes encontrados o preparados. No es un editor de niveles libre.

### 6.1 Manipulación física
Acciones posibles:
- Mover o reubicar mobiliario y equipos.
- Bloquear o dificultar pasillos.
- Crear rutas alternativas.
- Manipular tuberías y válvulas.
- Colocar objetos para obstaculizar accesos o líneas de visión.
- Modificar el acceso físico a paneles y mecanismos.

### 6.2 Construcción lógica
Componentes iniciales posibles:

| Categoría | Componentes | Función |
|---|---|---|
| Eléctricos | Cables, relés, fusibles, interruptores | Alimentación y control de circuitos |
| Mecánicos | Engranajes, válvulas, pistones, compuertas | Movimiento, presión y bloqueo |
| Electrónicos | Sensores, terminales, lectores | Detección, autorización e interacción |
| Estructurales | Barreras, cajas, soportes, mobiliario | Modificación del espacio |
| Temporales | Temporizadores y secuenciadores | Condiciones dependientes del tiempo |

Los componentes pueden conectarse mediante entradas y salidas. Algunos mecanismos podrían admitir reglas lógicas:
- AND: todas las condiciones deben cumplirse.
- OR: basta con una condición.
- NOT: invierte una señal.
- XOR: exactamente una condición debe cumplirse.
- TIMER: activa una salida tras un intervalo.

No todos los componentes deben estar disponibles desde el principio. Su disponibilidad puede depender del progreso y del sector.

### 6.3 Restricciones de construcción
Para evitar soluciones absurdas o imposibles:
- Cada habitación puede tener puntos de conexión y superficies utilizables.
- Los componentes requieren recursos, alimentación o herramientas.
- Las conexiones tienen límites físicos.
- Algunos mecanismos requieren herramientas especializadas.
- Determinados sistemas no pueden modificarse por completo.
- El jugador no debe poder bloquear permanentemente toda progresión sin una salida recuperable.

### 6.4 Diseño de puzles por capas
Un buen puzle puede combinar:
- **Información:** qué sabe o puede descubrir el parásito.
- **Accesibilidad:** qué recursos y rutas tiene disponibles.
- **Dependencias:** qué condiciones debe cumplir antes de actuar.
- **Tiempo:** qué procesos requieren una ventana temporal, si aplica.
- **Estado físico:** qué objetos o mecanismos han sido modificados.

Ejemplo: una puerta de descontaminación requiere alimentación eléctrica, presurización y autorización electrónica. El científico puede redistribuir un fusible, configurar un relé, mover un equipo para dificultar el acceso a un panel y activar el sistema de seguridad. El parásito puede conocer el funcionamiento original de la puerta, pero debe descubrir las modificaciones y encontrar una forma de superarlas.

### 6.5 Principio de diseño
**Conocer la solución no debe equivaler a poder ejecutarla.**

El parásito puede recordar dónde está una tarjeta o cómo funcionaba un circuito, pero el científico puede cambiar las condiciones materiales, retirar recursos, alterar dependencias o modificar rutas.

Los puzles deben tener soluciones justas, legibles y comprobables. Evitar depender de que el parásito “olvide” información arbitrariamente.

## 7. Inteligencia del parásito

**Decisión confirmada:** inteligencia principalmente guionizada, con progresión de capacidades. No se requiere aprendizaje autónomo ni IA generativa dentro del juego.

La sensación de adaptación se consigue mediante:
- Máquinas de estados finitos.
- Árboles de comportamiento.
- Eventos narrativos.
- Capacidades desbloqueables.
- Registro persistente de conocimientos.
- Condiciones de transición y comportamientos específicos por sector.

### 7.1 Progresión conceptual

| Fase | Capacidades | Consecuencia jugable |
|---|---|---|
| Instintiva | Percibe objetos y explora | No comprende mecanismos complejos |
| Aprendizaje | Reconoce objetos y habitaciones | Puede interactuar con dispositivos sencillos |
| Acceso a recuerdos | Recupera información del científico | Conoce procedimientos y ubicaciones recordadas |
| Comprensión técnica | Comprende circuitos y sistemas | Puede manipular mecanismos más complejos |
| Adaptación | Reconoce patrones y defensas anteriores | Identifica estrategias recurrentes |
| Anticipación | Puede preparar contramedidas guionizadas | Frustra planes complejos y el aislamiento |

Las fases son una propuesta conceptual, no una obligación de tener seis capítulos o niveles.

### 7.2 Sistema de memoria
Mantener un registro estructurado de lo que el parásito ha aprendido:

```text
PARASITE_MEMORY
├── KNOWLEDGE
│   ├── Access card purpose
│   ├── Security terminal operation
│   └── Electrical circuit basics
├── LOCATIONS
│   ├── Laboratory 01
│   ├── Storage room
│   └── Security corridor
├── DISCOVERED
│   ├── Emergency power system
│   └── Secondary access route
└── UNRESOLVED
    ├── Communication terminal
    └── Isolation chamber
```

Tipos de memoria posibles:
- Episódica: lugares visitados y acontecimientos.
- Procedimental: cómo funcionan mecanismos y procedimientos.
- Semántica: conocimientos científicos y técnicos.
- Emocional/asociativa: personas, acontecimientos y asociaciones relevantes.

El jugador debe poder inferir qué está aprendiendo el parásito mediante sus diálogos, acciones, anomalías y cambios de comportamiento. No es necesario mostrar una barra de inteligencia.

### 7.3 Equilibrio
- El parásito nunca debe saber algo que no haya aprendido, percibido o recibido mediante un evento narrativo justificado.
- Sus capacidades nuevas deben comunicarse al jugador.
- Las contramedidas deben tener pistas y reglas comprensibles.
- La dificultad debe crecer por nuevas capacidades, no solo por aumentar velocidad, fuerza o estadísticas.
- La adaptación debe ser principalmente guionizada y comprobable por diseño y pruebas.

## 8. Comunicación exterior e aislamiento

Son dos objetivos narrativos y jugables centrales.

### 8.1 Comunicación
El científico intenta informar al exterior antes de que el parásito escape.

Posible cadena de objetivos:
1. Encontrar el terminal de comunicaciones.
2. Restaurar su alimentación.
3. Recuperar o reparar un enlace de transmisión.
4. Preparar el mensaje o seleccionar la información crítica.
5. Conseguir transmitirlo.
6. Defender el sistema frente a la interferencia del parásito.

El parásito puede interrumpir la operación mediante acciones físicas y sistémicas: cortar energía, bloquear accesos, alterar mecanismos o forzar al científico a atender otra emergencia.

### 8.2 Aislamiento
El científico cree que aislar al organismo es preferible a permitir que escape. Su muerte no garantiza que el parásito desaparezca: podría adherirse a otro cuerpo.

Por tanto, el objetivo es conseguir una contención efectiva, no simplemente morir o cerrar una puerta.

El parásito debe frustrar ese intento porque quedar confinado podría significar su derrota.

El aislamiento debe ser un objetivo difícil y de varias etapas, con defensas redundantes y consecuencias persistentes. Las condiciones exactas de victoria y derrota están **por definir**.

## 9. Perspectiva, movimiento e interacción

**Decisión confirmada:** primera persona en el mundo físico.

Controlador inicial:
- Caminar y correr.
- Agacharse.
- Interactuar con objetos.
- Inspeccionar documentos y terminales.
- Recoger y utilizar herramientas.
- Manipular objetos físicos.
- Acceder al inventario.
- Configurar mecanismos.

No priorizar combate convencional. El protagonista es un científico y la tensión debe proceder de vulnerabilidad, preparación, pérdida de control y resolución de problemas.

### Interfaz de interacción
Usar una interfaz común para objetos interactivos. Ejemplo conceptual:

```gdscript
class_name Interactable
extends Node3D

func interact(actor: Node) -> void:
    pass

func get_interaction_text() -> String:
    return "Interactuar"
```

Tipos de objetos posibles:
- `PickupItem`
- `DoorInteractable`
- `TerminalInteractable`
- `PuzzleComponent`
- `MovableObject`
- `DocumentInteractable`

La interfaz debe separar la detección de interacción del comportamiento específico del objeto.

## 10. Instalación y progresión por sectores

Propuesta inicial de cinco sectores:

| Sector | Identidad | Mecánicas principales |
|---|---|---|
| Investigación | Laboratorios limpios y áreas de análisis | Introducción, muestras, objetos y conocimientos básicos |
| Contención | Cámaras y sistemas de seguridad | Cerraduras, trampas y aislamiento |
| Ingeniería | Generadores y maquinaria | Energía, circuitos y mecanismos |
| Comunicaciones | Servidores y enlaces exteriores | Terminales, transmisión y sabotaje |
| Sector restringido | Área comprometida por el organismo | Revelaciones, capacidades avanzadas y resolución |

La instalación debe tener conexiones y rutas entre sectores. El jugador puede regresar a zonas anteriores y encontrar cambios producidos por sus acciones o por el parásito.

Cada sector debería introducir al menos una mecánica nueva, no limitarse a cambiar la decoración.

La cantidad definitiva de sectores, habitaciones y duración de campaña queda por definir.

## 11. Modo multijugador asimétrico

Objetivo posterior al prototipo individual.

Un jugador interpreta al científico y el otro al parásito. Ambos controlan consciencias opuestas y pueden estar en espacios distintos:

| Estado | Jugador científico | Jugador parásito |
|---|---|---|
| Científico controla el cuerpo | Mundo físico | Espacio onírico |
| Parásito controla el cuerpo | Espacio onírico | Mundo físico |
| Cambio de consciencia | Cambia de espacio | Cambia de espacio |

El jugador activo en el mundo físico modifica la instalación, mientras el otro resuelve o participa en el conflicto onírico.

Posibles interacciones cruzadas:
- Un mecanismo físico modifica una estructura onírica.
- Una acción en el sueño altera una pista o condición del mundo físico.
- El científico prepara trampas físicas y oníricas.
- El parásito aprende a superar ambos tipos de obstáculos.

### Arquitectura de red
Usar un modelo cliente-servidor con autoridad del servidor para:
- Cambios de consciencia.
- Estado de puertas y mecanismos.
- Componentes y conexiones de puzles.
- Inventario y recursos.
- Progresión de capacidades y recuerdos.
- Estado de sectores y objetivos.

La sincronización de movimiento puede manejarse separadamente. Las acciones que alteran el estado compartido deben validarse desde la autoridad del servidor.

No implementar una segunda versión de los puzles para multijugador: ambos modos deben reutilizar la misma lógica de juego.

## 12. Arquitectura técnica recomendada

### Motor y herramientas
| Elemento | Decisión |
|---|---|
| Motor | Godot 4.7.1 |
| Lenguaje | GDScript |
| Asistente de programación | Claude Code |
| Modelado | Blender |
| Perspectiva | Primera persona |
| Construcción de puzles | Híbrida |
| Inteligencia | Guionizada y progresiva |
| Multijugador | Cliente-servidor, etapa posterior |
| Control de versiones | Git |

### Estructura inicial de carpetas

```text
PROJECT/
├── project.godot
├── core/
│   ├── game_manager.gd
│   ├── game_state.gd
│   ├── consciousness_manager.gd
│   ├── event_bus.gd
│   └── save_manager.gd
├── player/
│   ├── first_person_controller.gd
│   ├── interaction_system.gd
│   ├── inventory.gd
│   └── manipulation_system.gd
├── parasite/
│   ├── parasite_manager.gd
│   ├── parasite_ai.gd
│   ├── intelligence_progression.gd
│   ├── memory_database.gd
│   └── abilities/
├── puzzles/
│   ├── puzzle_manager.gd
│   ├── puzzle_builder.gd
│   ├── puzzle_validator.gd
│   ├── puzzle_component.gd
│   ├── connection_system.gd
│   └── components/
├── facility/
│   ├── facility_manager.gd
│   ├── door_system.gd
│   ├── security_system.gd
│   ├── isolation_system.gd
│   ├── communication_system.gd
│   └── sectors/
├── dream/
│   ├── dream_manager.gd
│   ├── dream_state.gd
│   ├── dream_puzzle_manager.gd
│   ├── scientist_dream.gd
│   └── parasite_dream.gd
├── multiplayer/
│   ├── network_manager.gd
│   ├── session_manager.gd
│   └── synchronization.gd
├── scenes/
│   ├── player/
│   ├── facility/
│   ├── dream/
│   ├── puzzles/
│   └── ui/
├── resources/
│   ├── puzzle_components/
│   ├── parasite_capabilities/
│   ├── memories/
│   └── sectors/
├── assets/
│   ├── models/
│   ├── materials/
│   ├── textures/
│   ├── audio/
│   └── animations/
└── ui/
    ├── inventory/
    ├── interaction/
    ├── terminals/
    └── menus/
```

Esta estructura es una guía inicial, no una obligación de crear todos los archivos inmediatamente.

### Responsabilidades de los sistemas principales

**ConsciousnessManager**
- Determina qué consciencia controla el cuerpo.
- Gestiona las transiciones entre mundo físico y onírico.
- Emite eventos para que otros sistemas reaccionen.
- No contiene la lógica interna de los puzles ni de la IA.

**PuzzleManager**
- Registra componentes y conexiones.
- Evalúa condiciones y salidas.
- Gestiona la configuración y persistencia de mecanismos.
- Funciona independientemente de qué consciencia controle el cuerpo.

**ParasiteIntelligence**
- Gestiona conocimientos, recuerdos y capacidades.
- Desbloquea comportamientos según eventos y progresión.
- Solicita interacciones a los sistemas correspondientes.
- No modifica puertas o mecanismos directamente.

**FacilityManager**
- Mantiene el estado persistente de la instalación.
- Gestiona sectores, puertas, sistemas de seguridad y cambios ambientales.
- Evita que las transiciones reinicien el escenario.

### Recursos de Godot
Usar `Resource` personalizados para datos configurables:
- `ParasiteAbilityData`: capacidad del parásito.
- `PuzzleComponentData`: propiedades de un componente.
- `MemoryData`: recuerdo o conocimiento recuperable.
- `SectorData`: configuración y progresión de un sector.

### Comunicación entre sistemas
- Preferir señales para eventos y comunicación desacoplada.
- Evitar dependencias circulares.
- Mantener una única fuente de verdad para cada estado persistente.
- Separar datos, presentación y comportamiento.
- No utilizar código generado dinámicamente para construir la lógica de los puzles: usar componentes y reglas configurables.

## 13. Persistencia y guardado

El juego necesita guardar al menos:
- Consciencia activa y estado de transición.
- Estado de puertas, cerraduras y sistemas de seguridad.
- Posición y estado de objetos manipulables.
- Configuración de componentes y conexiones de puzles.
- Inventario y recursos.
- Conocimientos y capacidades desbloqueadas del parásito.
- Recuerdos descubiertos.
- Estado de cada sector.
- Objetivos narrativos y progreso de comunicación/aislamiento.

El guardado debe utilizar identificadores estables para objetos y mecanismos. No depender únicamente de referencias temporales a nodos de una escena.

## 14. Plan de desarrollo

Desarrollar por etapas y validar cada sistema antes de añadir el siguiente.

| Etapa | Entregable |
|---|---|
| 1 | Proyecto base, controlador FPS e interacción |
| 2 | Laboratorio modular, puertas y persistencia básica |
| 3 | Inventario, herramientas y manipulación física |
| 4 | Componentes, conexiones y evaluación de puzles |
| 5 | Sistema de consciencia y transiciones |
| 6 | Primer espacio onírico y puzles |
| 7 | Inteligencia guionizada, recuerdos y capacidades |
| 8 | Comunicación, aislamiento y sistemas de seguridad |
| 9 | Progresión narrativa, guardado y pulido |
| 10 | Multijugador asimétrico |

### Prototipo vertical recomendado

Antes de crear toda la instalación, construir una demostración pequeña que contenga:

| Elemento | Alcance |
|---|---:|
| Sectores | 1 |
| Habitaciones | 5–7 |
| Componentes de puzle | 6–8 |
| Puzles físicos | 3 |
| Puzles oníricos | 2 |
| Capacidades del parásito | 2–3 |
| Sistemas de seguridad | 2 |
| Objetivo narrativo | 1 |

Secuencia de prueba:
1. El científico despierta tras el incidente.
2. El parásito toma el control.
3. El científico resuelve un puzle onírico para recuperar el cuerpo.
4. El científico descubre que el parásito ha accedido a ciertos recuerdos.
5. Prepara un mecanismo para bloquear el acceso a otro sector.
6. El parásito vuelve a controlar el cuerpo.
7. En el sueño, el científico debe escapar de la persecución.
8. El parásito supera parte de la defensa física.
9. El científico debe adaptar su estrategia.

El prototipo debe demostrar que la alternancia de consciencia, la persistencia del mundo y la construcción de puzles son divertidas antes de ampliar el contenido.

## 15. Reglas de trabajo para Claude Code

1. Inspeccionar la estructura y las dependencias existentes antes de modificar archivos.
2. No reescribir sistemas ajenos al encargo sin justificarlo.
3. Implementar módulos pequeños y reutilizables.
4. Evitar scripts monolíticos y dependencias circulares.
5. Utilizar señales y contratos claros entre sistemas.
6. Mantener estados persistentes en estructuras de datos o recursos apropiados.
7. No simular funcionalidades incompletas como si estuvieran terminadas.
8. Añadir pruebas o escenas de prueba para cada sistema importante.
9. No duplicar lógica entre modo individual y multijugador.
10. Actualizar la documentación de arquitectura cuando cambien contratos o responsabilidades.
11. Ejecutar el proyecto y revisar errores después de cambios relevantes.
12. No introducir dependencias externas sin explicar su necesidad.
13. Mantener nombres consistentes y evitar comentarios extensos que repitan el código.
14. Antes de crear un sistema nuevo, comprobar si ya existe uno que cumpla esa responsabilidad.

### Forma recomendada de solicitar trabajo
Cada tarea para Claude Code debe especificar:
- Objetivo del módulo.
- Archivos que puede modificar.
- Sistemas de los que depende.
- Contrato de entrada y salida.
- Comportamientos esperados.
- Casos límite.
- Criterios de aceptación.
- Pruebas que debe ejecutar.

## 16. Principios que no deben perderse durante el desarrollo

- El parásito puede acceder a recuerdos; esconder una llave o un código no debe ser la solución universal.
- El científico debe poder construir puzles y trampas, no limitarse a resolver los que diseñó el desarrollador.
- La construcción combina manipulación física y lógica.
- Conocer una solución no significa disponer de los recursos o condiciones para ejecutarla.
- El parásito progresa mediante capacidades nuevas, no mediante ventajas arbitrarias.
- El mundo físico conserva su estado cuando cambia la consciencia.
- El mundo onírico debe tener mecánicas propias y conexiones significativas con el físico.
- La comunicación exterior y el aislamiento son objetivos centrales.
- El parásito debe frustrar el aislamiento; la muerte del científico no debe equivaler automáticamente a la desaparición del organismo.
- El multijugador debe reutilizar los sistemas de la campaña individual.
- La primera prioridad es demostrar un prototipo pequeño y divertido.

## 17. Decisiones confirmadas y cuestiones pendientes

### Confirmado
- Juego 3D de ciencia ficción con científico infectado por un parásito inteligente.
- Alternancia de consciencia y espacio onírico.
- Instalación dividida en sectores o capas.
- Puzles físicos y oníricos.
- El científico prepara puzles y trampas para el parásito.
- El parásito accede progresivamente a recuerdos y conocimientos.
- El científico intenta comunicarse con el exterior y aislar al organismo.
- Modo inverso en el que el parásito persigue al científico en el sueño.
- Modo de dos jugadores: científico contra parásito.
- Construcción híbrida de puzles.
- Perspectiva de primera persona.
- Inteligencia del parásito guionizada y progresiva.
- Godot 4.7.1 y GDScript como base técnica.

### Por definir
- Estilo visual definitivo y nivel de realismo.
- Duración y estructura de la campaña.
- Condiciones exactas y frecuencia de los cambios de consciencia.
- Reglas precisas de la persecución onírica.
- Catálogo definitivo de componentes y límites de construcción.
- Recursos disponibles y economía de componentes.
- Si el parásito es controlado directamente por el jugador en modo individual o mediante comportamiento automatizado en determinadas fases.
- Condiciones de victoria, derrota y posibles finales.
- Grado de libertad para regresar a sectores anteriores.
- Detalles del modo multijugador, sesiones y sincronización.
- Diseño sonoro, música, voces y lenguaje del parásito.

---

## Resumen ejecutivo

El proyecto es un juego 3D de primera persona en el que un científico y un parásito extraterrestre comparten un cuerpo y luchan por controlarlo. El científico intenta contener al organismo, informar al exterior y aislarlo; el parásito intenta escapar y encontrar otros huéspedes.

Cuando una consciencia controla el cuerpo, la otra lucha en un espacio onírico. El mundo físico mantiene su estado entre cambios de control.

La mecánica distintiva es la **construcción híbrida de puzles**: el científico manipula físicamente el entorno y configura mecanismos lógicos para dificultar el avance del parásito. El parásito puede acceder progresivamente a sus recuerdos, por lo que esconder información no basta; el jugador debe cambiar las condiciones materiales y preparar problemas cuya solución requiera recursos, rutas y dependencias.

El parásito tiene inteligencia guionizada y progresiva, basada en estados, eventos, memoria estructurada y capacidades desbloqueables. El objetivo es que parezca que aprende y anticipa, sin requerir una IA autónoma impredecible.

La base técnica será Godot 4.7.1 con GDScript, Claude Code y Blender. El desarrollo debe comenzar con un prototipo vertical pequeño que demuestre interacción, manipulación física, construcción de mecanismos, alternancia de consciencia, un espacio onírico y progresión inicial del parásito. El multijugador asimétrico se implementará después reutilizando la misma lógica.
