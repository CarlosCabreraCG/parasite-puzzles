# Puzles y salas: análisis y decisiones

## Qué había
El jugador solo podía añadir lógica (AND, OR, NOT, XOR, relé, temporizador) y cuatro fuentes de encendido.
Todos los sellos se parecían: una condición más. No importaban el **orden**, el **espacio** ni la
**relación entre piezas**, y las siete salas eran cajas de la misma altura en torno a un pasillo.

## Referencias y qué se toma de cada una
| Referencia | Idea | En el juego |
|---|---|---|
| *INFRA*, plantas de agua | El orden de las operaciones está en un documento de la sala | **Secuenciador**; puzle de refrigeración |
| *Tomb Raider*, cascada de Sobek | Cada placa mueve varias piezas a la vez | **Engranaje**; barras del núcleo |
| *Indiana Jones y el Gran Círculo*, pedestales | Anillos con símbolos y pistas en el entorno | **Rueda de símbolos**; archivo y estela |
| *Tomb Raider* y *The Talos Principle* | Un haz que se redirige y que los objetos cortan | **Haz y espejos**; banco óptico |
| *Tomb Raider*, placas de presión | El peso como llave | **Placas** y **balanza**; bioarchivo |
| *Rise of the Tomb Raider*, puzles anidados | Un problema grande hecho de pequeños | Óptica → bioarchivo → archivo; refrigeración → núcleo → atajo |
| *Half-Life*, Black Mesa | Un centro creíble: ensayos, raíles, reactor, oficinas; puertas que se abren al volver | Siete salas con altura, luz y uso propios, y dos atajos |

Son ideas de mecánica y ambiente: ningún mapa, texto ni modelo está copiado.

## Piezas que el jugador puede instalar
| Pieza | Regla | Uso como trampa |
|---|---|---|
| Secuenciador | Entradas en el orden en que se conectaron; un error obliga a apagar y repetir | Saber qué válvulas hay no dice cuál va primero |
| Balanza | Exactamente dos entradas activas | Encenderlo todo deja de funcionar |
| Engranaje | Une dos interruptores o válvulas | Acoplar la válvula propia de la puerta sella sin relés |
| Rueda de símbolos | Seis posiciones; se graba la que muestra | Una clave que cambia aunque el parásito recuerde la antigua |

`PuzzleSolver` busca una solución paso a paso desde el estado actual, así que ninguna construcción puede
quedar imposible, ni por orden ni por paridad de engranajes.

## Salas nuevas
| Sala | Carácter | Puzle | Abre |
|---|---|---|---|
| Cámara de ensayos | 6 m de alto, espectrómetro colgante | Banco óptico | Bioarchivo |
| Bioarchivo | Penumbra verde, tanques | Balanza | Paso trasero al archivo |
| Archivo | Archivadores y la estela | Tres ruedas, en el laboratorio | Relés y engranajes |
| Refrigeración | Depósitos y bombas | Arranque en orden | Núcleo |
| Túnel de servicio | Estrecho, con vía y vagoneta | — | — |
| Núcleo | 7 m de alto, reactor | Barras acopladas | Atajo a la sala de descanso; detiene 90 s la persecución |
| Sala de descanso | Doméstica | — | — |

El archivo tiene dos entradas (clave o peso). El camino del parásito al aislamiento sigue pasando siempre
por descontaminación.

## Sin explorar todavía
- La IA traduce cada mecanismo a una dificultad y un tiempo: no recorre los pasos de `PuzzleSolver`. Que
  accione piezas de verdad haría visibles sus errores.
- Haces y placas que el jugador coloque a su gusto; hoy son fijos.
- Premiar la variedad: que repetir la misma trampa le cueste menos al parásito.
- Verticalidad jugable (pasarelas, fosos): las salas altas solo se recorren a ras de suelo.
- Reflejar los símbolos y los engranajes en los puzles del sueño.

## Fuentes
- <https://www.tombraider.com/news/video-games/9-tomb-raider-puzzles-that-had-us-all-stumped>
- <https://ftp.tombraiders.net/stella/walks/LCTOOwalk/challenge-tomb-3.html>
- <https://www.gamedeveloper.com/design/digging-deeper-creating-the-perfect-puzzle-in-rise-of-the-tomb-raider>
- <https://www.gamepressure.com/indiana-jones-and-the-great-circle/puzzles/z211709>
- <https://steamcommunity.com/app/251110/discussions/0/1291816569113113147>
- <https://combineoverwiki.net/wiki/Black_Mesa_Research_Facility>
