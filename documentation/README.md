# Geometry World - Documentación del Proyecto

## Descripción General

Geometry World es un juego educativo de plataformas 2D desarrollado en **Godot 4.7** con **GDScript**, diseñado para niños de 8 a 11 años. El juego combina exploración, enemigos y preguntas de geometría dentro de una narrativa de excursión escolar donde el jugador viaja por seis países. Cada país representa un nivel único que enseña conceptos geométricos a través de preguntas interactivas, letreros educativos, coleccionables y diseño de niveles.

Este proyecto fue desarrollado como proyecto productivo para el título de Tecnólogo del SENA.

---

## Tabla de Contenidos

1. [Estructura del Proyecto](#estructura-del-proyecto)
2. [Jerarquía de Escenas](#jerarquía-de-escenas)
3. [Descripción de Scripts](#descripción-de-scripts)
4. [Descripción de Autoloads](#descripción-de-autoloads)
5. [Cómo Agregar Nuevos Niveles](#cómo-agregar-nuevos-niveles)
6. [Cómo Agregar Nuevas Preguntas](#cómo-agregar-nuevas-preguntas)
7. [Cómo Reemplazar Sprites](#cómo-reemplazar-sprites)
8. [Cómo Agregar Nuevos Enemigos](#cómo-agregar-nuevos-enemigos)
9. [Cómo Exportar el Proyecto](#cómo-exportar-el-proyecto)
10. [Pruebas con GUT](#pruebas-con-gut)

---

## Estructura del Proyecto

```
res://
├── assets/                    # Recursos visuales y de audio
│   ├── sprites/
│   │   ├── player/            # Sprites del jugador (idle, walk, jump, fall, death)
│   │   ├── enemies/           # Sprites de enemigos por nivel
│   │   ├── collectibles/      # Sprites de monedas, llaves, objetos especiales
│   │   ├── signs/             # Sprites de letreros educativos
│   │   └── ui/               # Elementos de interfaz
│   ├── tilesets/              # Tilesets para plataformas por nivel
│   ├── audio/
│   │   ├── music/            # Pistas musicales por nivel y menús
│   │   └── sfx/             # Efectos de sonido (salto, recolección, daño, etc.)
│   ├── fonts/                # Fuentes tipográficas
│   ├── materials/            # Materiales y shaders
│   └── animations/           # Recursos de animación
├── scenes/                    # Escenas del juego (.tscn)
│   ├── levels/
│   │   ├── base_level.tscn   # Escena base para todos los niveles
│   │   ├── colombia.tscn     # Nivel 1: Colombia
│   │   ├── egypt.tscn        # Nivel 2: Egipto
│   │   ├── france.tscn       # Nivel 3: Francia
│   │   ├── japan.tscn        # Nivel 4: Japón
│   │   ├── australia.tscn    # Nivel 5: Australia
│   │   └── space.tscn        # Nivel 6: Espacio
│   ├── ui/
│   │   ├── hud.tscn          # Interfaz en pantalla durante el juego
│   │   ├── question_panel.tscn  # Panel de preguntas de geometría
│   │   └── educational_popup.tscn  # Popup de letreros educativos
│   ├── menus/
│   │   ├── main_menu.tscn    # Menú principal
│   │   ├── world_map.tscn    # Mapa del mundo (selección de niveles)
│   │   ├── settings.tscn     # Pantalla de configuración
│   │   ├── statistics.tscn   # Pantalla de estadísticas
│   │   ├── collectibles_screen.tscn  # Pantalla de coleccionables
│   │   ├── credits.tscn      # Pantalla de créditos
│   │   └── end_level_summary.tscn  # Resumen de fin de nivel
│   ├── player/
│   │   └── player.tscn       # Escena del jugador
│   ├── enemies/
│   │   ├── base_enemy.tscn   # Enemigo base
│   │   ├── enemy_colombia.tscn
│   │   ├── enemy_egypt.tscn
│   │   ├── enemy_france.tscn
│   │   ├── enemy_japan.tscn
│   │   ├── enemy_australia.tscn
│   │   └── enemy_space.tscn
│   ├── collectibles/
│   │   ├── coin.tscn         # Moneda
│   │   ├── key.tscn          # Llave
│   │   └── special_object.tscn  # Objeto especial oculto
│   └── questions/
├── scripts/                   # Scripts GDScript (.gd)
│   ├── levels/
│   │   ├── base_level.gd     # Lógica base de nivel
│   │   └── scoring.gd        # Funciones de puntuación
│   ├── ui/
│   │   ├── hud.gd            # Lógica del HUD
│   │   ├── question_panel.gd # Lógica del panel de preguntas
│   │   └── educational_popup.gd  # Lógica del popup educativo
│   ├── menus/
│   │   ├── main_menu.gd      # Lógica del menú principal
│   │   ├── world_map.gd      # Lógica del mapa del mundo
│   │   ├── settings.gd       # Lógica de configuración
│   │   ├── statistics.gd     # Lógica de estadísticas
│   │   ├── collectibles_screen.gd  # Lógica de coleccionables
│   │   ├── credits.gd        # Lógica de créditos
│   │   └── end_level_summary.gd  # Lógica del resumen de nivel
│   ├── player/
│   │   ├── player.gd         # Lógica del jugador
│   │   └── player_states.gd  # Máquina de estados del jugador
│   ├── enemies/
│   │   ├── base_enemy.gd     # Lógica base de enemigos
│   │   └── enemy_states.gd   # Máquina de estados del enemigo
│   ├── collectibles/
│   │   ├── coin.gd           # Lógica de monedas
│   │   ├── key.gd            # Lógica de llaves
│   │   └── special_object.gd # Lógica de objetos especiales
│   └── questions/
│       └── question_trigger.gd  # Disparador de preguntas
├── autoload/                  # Singletons globales (7 autoloads)
│   ├── game_manager.gd       # Gestión del estado global del juego
│   ├── audio_manager.gd      # Gestión de música y efectos de sonido
│   ├── save_manager.gd       # Gestión de guardado y carga
│   ├── question_manager.gd   # Gestión de preguntas educativas
│   ├── level_manager.gd      # Gestión de niveles y progresión
│   ├── settings_manager.gd   # Gestión de configuración del usuario
│   └── stats_manager.gd      # Gestión de estadísticas de juego
├── resources/                 # Recursos de datos
│   ├── questions/             # Recursos de preguntas por nivel
│   │   ├── colombia/
│   │   ├── egypt/
│   │   ├── france/
│   │   ├── japan/
│   │   ├── australia/
│   │   └── space/
│   └── level_data/           # Configuración de niveles
├── save/                      # Directorio para archivos de guardado
├── addons/                    # Plugins (GUT testing framework)
└── documentation/             # Documentación del proyecto
    └── README.md             # Este archivo
```

---

## Jerarquía de Escenas

### Escena de Nivel (base_level.tscn)

```
BaseLevel (Node2D)
├── TileMap                    # Plataformas y terreno
├── Player (CharacterBody2D)   # Instancia del jugador
│   ├── CollisionShape2D       # Forma de colisión del jugador
│   ├── AnimatedSprite2D       # Animaciones del jugador
│   └── Area2D                 # Detección de coleccionables
├── HUD (CanvasLayer)          # Interfaz en pantalla
├── Enemies (Node2D)           # Contenedor de enemigos
│   └── Enemy_X (CharacterBody2D)
│       ├── CollisionShape2D
│       ├── AnimatedSprite2D
│       └── DetectionArea (Area2D)
├── Collectibles (Node2D)      # Contenedor de coleccionables
│   ├── Coin_X (Area2D)
│   ├── Key_X (Area2D)
│   └── SpecialObject (Area2D)
├── EducationalSigns (Node2D)  # Contenedor de letreros
│   └── Sign_X (Area2D)
├── Checkpoints (Node2D)       # Puntos de respawn
│   └── Checkpoint_X (Area2D)
├── QuestionTriggers (Node2D)  # Disparadores de preguntas
│   ├── MidLevelTrigger (Area2D)
│   └── EndLevelTrigger (Area2D)
└── Goal (Area2D)              # Objeto de finalización del nivel
```

### Escena del Jugador (player.tscn)

```
Player (CharacterBody2D)
├── CollisionShape2D           # Colisión física
├── AnimatedSprite2D           # Animaciones por estado
├── InvulnerabilityTimer       # Temporizador de invulnerabilidad (2s)
└── CollectionArea (Area2D)    # Área para detectar coleccionables
```

### Escena de Enemigo Base (base_enemy.tscn)

```
BaseEnemy (CharacterBody2D)
├── CollisionShape2D           # Colisión física
├── AnimatedSprite2D           # Animaciones por estado
├── DetectionArea (Area2D)     # Área de detección del jugador (200px)
│   └── CollisionShape2D
└── StompArea (Area2D)         # Área de detección de pisotón
    └── CollisionShape2D
```

---

## Descripción de Scripts

### Scripts del Jugador

| Script | Descripción |
|--------|-------------|
| `scripts/player/player.gd` | Controla el movimiento, física, saltos, doble salto, sistema de vidas, daño, invulnerabilidad y animaciones del personaje jugable. Usa CharacterBody2D con move_and_slide. |
| `scripts/player/player_states.gd` | Define la máquina de estados del jugador con los estados: IDLE, WALK, RUN, JUMP, FALL, DEATH. Gestiona las transiciones entre estados. |

### Scripts de Enemigos

| Script | Descripción |
|--------|-------------|
| `scripts/enemies/base_enemy.gd` | Lógica base de todos los enemigos: patrulla entre dos puntos (80px/s), persecución (150px/s) al detectar al jugador (200px), retorno a patrulla (300px), muerte por pisotón con animación de 0.5s. |
| `scripts/enemies/enemy_states.gd` | Define la máquina de estados del enemigo: IDLE, PATROL, CHASE, DEATH. Gestiona transiciones basadas en distancia al jugador. |

### Scripts de Niveles

| Script | Descripción |
|--------|-------------|
| `scripts/levels/base_level.gd` | Lógica compartida de niveles: inicialización, gestión de checkpoints, activación de triggers de preguntas, detección de meta, temporizador de nivel y flujo de completación. |
| `scripts/levels/scoring.gd` | Funciones puras de puntuación: cálculo de puntaje total (4 componentes al 25%), calificación de estrellas (0-3), bono de tiempo (lineal por tramos). |

### Scripts de UI

| Script | Descripción |
|--------|-------------|
| `scripts/ui/hud.gd` | Actualiza en tiempo real: vidas, monedas, llaves, objeto especial, tiempo (MM:SS), nombre del nivel. Se conecta a señales del jugador. |
| `scripts/ui/question_panel.gd` | Muestra preguntas de geometría, gestiona selección de respuestas (única, verdadero/falso, selección múltiple), temporizador, retroalimentación y pausa del juego. |
| `scripts/ui/educational_popup.gd` | Muestra información educativa con diagrama e ilustración cuando el jugador interactúa con un letrero. Pausa el juego mientras está visible. |

### Scripts de Menús

| Script | Descripción |
|--------|-------------|
| `scripts/menus/main_menu.gd` | Menú principal con opciones: Jugar, Coleccionables, Estadísticas, Configuración, Créditos, Salir. |
| `scripts/menus/world_map.gd` | Mapa del mundo con 6 botones de niveles, estrellas, llaves y porcentaje de completación por nivel. |
| `scripts/menus/settings.gd` | Configuración: pantalla completa, volumen de música (0-100%, paso 5%), volumen de efectos (0-100%, paso 5%). |
| `scripts/menus/statistics.gd` | Muestra todas las estadísticas del StatsManager con etiquetas y valores numéricos. |
| `scripts/menus/collectibles_screen.gd` | Muestra coleccionables agrupados por nivel: monedas, llaves y objeto especial. |
| `scripts/menus/credits.gd` | Pantalla de créditos con información del desarrollador. |
| `scripts/menus/end_level_summary.gd` | Resumen de fin de nivel: tiempo, monedas, enemigos, vidas, coleccionables, respuestas, puntaje y estrellas. |

### Scripts de Coleccionables

| Script | Descripción |
|--------|-------------|
| `scripts/collectibles/coin.gd` | Lógica de moneda: detecta solapamiento con jugador, emite señal, reproduce animación y SFX, se elimina de la escena. |
| `scripts/collectibles/key.gd` | Lógica de llave: detecta solapamiento, marca como recolectada, reproduce animación y SFX. |
| `scripts/collectibles/special_object.gd` | Lógica de objeto especial oculto: detecta solapamiento, marca como encontrado, reproduce animación y SFX. |

### Scripts de Preguntas

| Script | Descripción |
|--------|-------------|
| `scripts/questions/question_trigger.gd` | Area2D que activa el panel de preguntas al solaparse con el jugador. Conecta con GameManager y QuestionPanel. |

---

## Descripción de Autoloads

El proyecto utiliza 7 singletons autoload registrados en `project.godot`, que se cargan en el siguiente orden de inicialización:

### 1. SettingsManager (`autoload/settings_manager.gd`)

**Propósito:** Gestiona la configuración del usuario (pantalla completa, volúmenes de audio).

| Función | Descripción |
|---------|-------------|
| `set_fullscreen(enabled: bool)` | Activa o desactiva el modo pantalla completa |
| `set_music_volume(percent: int)` | Establece el volumen de música (0-100, paso de 5) |
| `set_sfx_volume(percent: int)` | Establece el volumen de efectos de sonido (0-100, paso de 5) |
| `get_setting(key: String)` | Obtiene el valor de una configuración por clave |
| `apply_all_settings()` | Aplica toda la configuración guardada |

**Señales:** `settings_changed(setting_key: String, value: Variant)`

**Valores por defecto:** Modo ventana, música 80%, efectos 80%.

---

### 2. SaveManager (`autoload/save_manager.gd`)

**Propósito:** Gestiona el guardado y carga de progreso del juego con escritura atómica (archivo temporal + renombrar).

| Función | Descripción |
|---------|-------------|
| `save_game() -> bool` | Guarda el progreso actual en `user://` |
| `load_game() -> bool` | Carga el progreso desde el archivo de guardado |
| `get_save_data() -> Dictionary` | Retorna el diccionario de datos guardados |
| `update_save_data(key, value)` | Actualiza un campo del guardado |
| `reset_to_defaults()` | Reinicia los datos de guardado a valores predeterminados |

**Señales:** `save_completed(success)`, `load_completed(success)`, `save_failed(error_message)`

**Formato:** JSON con estructura: versión, niveles, estadísticas, configuración.

---

### 3. StatsManager (`autoload/stats_manager.gd`)

**Propósito:** Rastrea y provee estadísticas globales de juego.

| Función | Descripción |
|---------|-------------|
| `increment_stat(stat_name, amount)` | Incrementa una estadística por cantidad |
| `get_stat(stat_name) -> int` | Obtiene el valor de una estadística |
| `get_all_stats() -> Dictionary` | Retorna todas las estadísticas |
| `reset_stats()` | Reinicia todas las estadísticas a cero |

**Señales:** `stat_updated(stat_name: String, new_value: int)`

**Estadísticas rastreadas:** tiempo total de juego, monedas totales, enemigos derrotados, respuestas correctas, respuestas incorrectas, niveles completados, estrellas totales.

---

### 4. AudioManager (`autoload/audio_manager.gd`)

**Propósito:** Gestiona la reproducción de música y efectos de sonido con crossfade entre pistas.

| Función | Descripción |
|---------|-------------|
| `play_music(track_path, crossfade)` | Reproduce una pista musical con crossfade opcional (1s) |
| `stop_music()` | Detiene la música actual |
| `play_sfx(sfx_name: String)` | Reproduce un efecto de sonido |
| `set_music_volume(volume_percent)` | Ajusta el volumen de música |
| `set_sfx_volume(volume_percent)` | Ajusta el volumen de efectos |

**Señales:** `music_changed(track_name: String)`

**Buses de audio:** Master → Music (pistas de fondo), Master → SFX (efectos de sonido). Cada bus respeta los volúmenes configurados en SettingsManager de forma independiente.

---

### 5. QuestionManager (`autoload/question_manager.gd`)

**Propósito:** Carga, gestiona y evalúa las preguntas de geometría educativas.

| Función | Descripción |
|---------|-------------|
| `get_questions_for_level(level_id)` | Retorna las preguntas para un nivel específico |
| `evaluate_answer(question, selected)` | Evalúa si la respuesta es correcta (igualdad de conjuntos) |
| `get_question_at_index(level_id, index)` | Retorna una pregunta específica por índice |

**Señales:** `question_answered(correct: bool, question_data: QuestionResource)`

**Tipos de preguntas soportados:**
- Respuesta única (1 correcta de 4 opciones)
- Verdadero/Falso (1 correcta de 2 opciones)
- Selección múltiple (2+ correctas de 4, requiere todas las correctas)
- Temporizada (5-30 segundos configurables por pregunta)
- Sin tiempo límite

---

### 6. LevelManager (`autoload/level_manager.gd`)

**Propósito:** Gestiona la carga de niveles, desbloqueo progresivo y completación.

| Función | Descripción |
|---------|-------------|
| `load_level(level_id: String)` | Carga e inicia un nivel |
| `complete_level(score_data: Dictionary)` | Registra la completación de un nivel |
| `is_level_unlocked(level_id) -> bool` | Verifica si un nivel está desbloqueado |
| `get_next_level_id(current_id) -> String` | Retorna el ID del siguiente nivel |
| `unlock_next_level(current_id)` | Desbloquea el siguiente nivel en la secuencia |

**Señales:** `level_started(level_id)`, `level_completed(level_id, score_data)`, `level_unlocked(level_id)`

**Orden de niveles:** Colombia → Egipto → Francia → Japón → Australia → Espacio

---

### 7. GameManager (`autoload/game_manager.gd`)

**Propósito:** Orquesta el estado global del juego y las transiciones entre escenas.

| Función | Descripción |
|---------|-------------|
| `change_state(new_state: GameState)` | Cambia el estado global del juego |
| `transition_to_scene(scene_path)` | Realiza una transición de escena |
| `pause_gameplay()` | Pausa la jugabilidad (física, enemigos, temporizadores) |
| `resume_gameplay()` | Reanuda la jugabilidad |
| `restart_current_level()` | Reinicia el nivel actual desde el inicio |

**Señales:** `game_state_changed(new_state)`, `scene_transition_started(target_scene)`, `scene_transition_completed`

**Estados del juego:** MENU, WORLD_MAP, PLAYING, PAUSED, QUESTION, SUMMARY

---

## Cómo Agregar Nuevos Niveles

Para agregar un nuevo nivel al juego (por ejemplo, un séptimo país), siga estos pasos:

1. **Crear la escena del nivel:**
   - Duplique `scenes/levels/base_level.tscn` y renómbrelo (ejemplo: `scenes/levels/brazil.tscn`).
   - Abra la escena y personalice el TileMap con el tema visual del nuevo país.

2. **Diseñar el contenido del nivel:**
   - Coloque al menos 10 monedas distribuidas por el nivel.
   - Coloque al menos 1 llave en una ubicación que requiera exploración.
   - Coloque 1 objeto especial en una zona secreta (área oculta no accesible por el camino principal).
   - Agregue al menos 3 letreros educativos con contenido de geometría apropiado al nivel de dificultad.
   - Coloque 1 checkpoint entre el 40% y 60% del largo total del nivel.
   - Coloque 2 disparadores de preguntas: uno a mitad del nivel y otro al final.
   - Coloque el objeto meta (Goal) al final del nivel.

3. **Crear el enemigo del nivel:**
   - Siga las instrucciones en [Cómo Agregar Nuevos Enemigos](#cómo-agregar-nuevos-enemigos).

4. **Crear las preguntas:**
   - Siga las instrucciones en [Cómo Agregar Nuevas Preguntas](#cómo-agregar-nuevas-preguntas).
   - Cree al menos 2 recursos de preguntas en `resources/questions/brazil/`.

5. **Registrar el nivel en LevelManager:**
   - Abra `autoload/level_manager.gd`.
   - Agregue el nuevo ID al arreglo `LEVEL_ORDER`:
     ```gdscript
     const LEVEL_ORDER: Array[String] = ["colombia", "egypt", "france", "japan", "australia", "space", "brazil"]
     ```
   - Agregue la ruta de la escena al diccionario `LEVEL_SCENES`:
     ```gdscript
     "brazil": "res://scenes/levels/brazil.tscn"
     ```

6. **Actualizar el SaveManager:**
   - Abra `autoload/save_manager.gd`.
   - Agregue una entrada predeterminada para el nuevo nivel en la función `reset_to_defaults()`:
     ```gdscript
     "brazil": {
         "unlocked": false,
         "completed": false,
         "star_rating": 0,
         "best_score": 0,
         "coins_collected": [],
         "keys_collected": [],
         "special_found": false,
         "enemies_defeated": 0
     }
     ```

7. **Actualizar el World Map:**
   - Abra `scenes/menus/world_map.tscn`.
   - Agregue un nuevo botón para el nivel con su nombre de país.
   - Conecte la señal `pressed` del botón a la función de carga del nivel en `scripts/menus/world_map.gd`.

8. **Crear la pista musical:**
   - Agregue un archivo de audio en `assets/audio/music/` para el nuevo nivel.
   - Asegúrese de que el LevelManager o base_level.gd referencie la pista correcta.

9. **Probar el nivel:**
   - Ejecute el nivel directamente desde el editor de Godot 4.7 (F6 en la escena).
   - Verifique que todos los coleccionables, enemigos, preguntas y checkpoints funcionen correctamente.

---

## Cómo Agregar Nuevas Preguntas

Para agregar nuevas preguntas de geometría a un nivel existente o nuevo:

1. **Crear el recurso de pregunta:**
   - En el editor de Godot 4.7, haga clic derecho en la carpeta `resources/questions/{nivel}/` (ejemplo: `resources/questions/colombia/`).
   - Seleccione **Nuevo Recurso** → busque `QuestionResource` → **Crear**.
   - Nombre el archivo descriptivamente (ejemplo: `pregunta_triangulos_01.tres`).

2. **Configurar las propiedades del recurso:**
   - `question_text`: Escriba la pregunta en español (ejemplo: "¿Cuántos lados tiene un triángulo?").
   - `options`: Complete las opciones de respuesta (4 opciones para respuesta única, 2 para verdadero/falso).
   - `correct_indices`: Indique los índices de las respuestas correctas (base 0). Ejemplo: `[2]` para la tercera opción.
   - `question_type`: Seleccione el tipo:
     - `SINGLE` — Una respuesta correcta de 4 opciones.
     - `TRUE_FALSE` — Verdadero o Falso (2 opciones).
     - `MULTIPLE_SELECTION` — Múltiples respuestas correctas de 4 opciones.
   - `time_limit`: Tiempo en segundos (0 = sin límite, 5-30 para preguntas temporizadas).
   - `image`: Arrastre una textura opcional como ilustración.
   - `feedback_correct`: Texto de retroalimentación positiva (ejemplo: "¡Correcto! Los triángulos tienen 3 lados.").
   - `feedback_incorrect`: Texto de retroalimentación correctiva (ejemplo: "Incorrecto. Un triángulo tiene exactamente 3 lados.").
   - `geometry_topic`: Tema geométrico (ejemplo: "triangulos", "area", "perimetro").
   - `difficulty`: Nivel de dificultad (1 = básico, 2 = intermedio, 3 = avanzado).

3. **Asignar dificultad según el nivel:**
   - Niveles 1-2 (Colombia, Egipto): Dificultad 1 — Identificación de figuras básicas.
   - Niveles 3-4 (Francia, Japón): Dificultad 2 — Cálculos de área y perímetro.
   - Niveles 5-6 (Australia, Espacio): Dificultad 3 — Volúmenes, polígonos, unidades.

4. **Verificar que QuestionManager carga las preguntas:**
   - El QuestionManager carga automáticamente todos los archivos `.tres` dentro de `resources/questions/{nivel}/`.
   - Ejecute el juego y active el trigger de preguntas para verificar que se muestre correctamente.

5. **Probar la evaluación:**
   - Verifique que seleccionar la respuesta correcta muestre la retroalimentación positiva.
   - Verifique que seleccionar una respuesta incorrecta muestre la retroalimentación correctiva y reste una vida.
   - Para selección múltiple, verifique que se requieran TODAS las respuestas correctas sin extras.

---

## Cómo Reemplazar Sprites

El juego utiliza sprites placeholder (formas geométricas simples) que pueden reemplazarse con arte final sin modificar código ni escenas:

1. **Identificar el sprite a reemplazar:**
   - Los sprites del jugador están en `assets/sprites/player/`.
   - Los sprites de enemigos están en `assets/sprites/enemies/`.
   - Los sprites de coleccionables están en `assets/sprites/collectibles/`.
   - Los sprites de letreros están en `assets/sprites/signs/`.
   - Los sprites de UI están en `assets/sprites/ui/`.
   - Los tilesets están en `assets/tilesets/`.

2. **Preparar el nuevo sprite:**
   - Cree el nuevo arte con las **mismas dimensiones** (ancho × alto en píxeles) que el sprite placeholder original.
   - Use el mismo formato de archivo (PNG recomendado con transparencia).
   - Para sprites animados, mantenga la misma disposición de frames en la hoja de sprites (spritesheet).

3. **Reemplazar el archivo:**
   - Nombre el nuevo archivo exactamente igual que el archivo placeholder que desea reemplazar.
   - Copie el nuevo archivo a la misma ubicación, sobrescribiendo el archivo anterior.
   - Ejemplo: Para reemplazar el sprite idle del jugador, sobrescriba `assets/sprites/player/idle.png`.

4. **Reimportar el recurso (si es necesario):**
   - Godot 4.7 reimporta automáticamente los assets modificados al abrir el proyecto.
   - Si no se actualiza automáticamente, haga clic derecho en el archivo en el panel FileSystem → **Reimportar**.

5. **Verificar en el editor:**
   - Abra la escena correspondiente y verifique que el sprite se muestre correctamente.
   - Si el sprite es animado, verifique que los frames se reproduzcan en el AnimatedSprite2D.
   - No se requieren cambios en scripts ni en escenas gracias al uso de rutas de recursos `res://`.

6. **Sprites animados (spritesheets):**
   - Mantenga el mismo número de frames y las mismas dimensiones por frame.
   - Si necesita cambiar el número de frames, actualice la configuración del AnimatedSprite2D en la escena correspondiente.
   - Los nombres de animación esperados son: `idle`, `walk`, `run`, `jump`, `fall`, `death` (jugador) y `idle`, `patrol`, `chase`, `death` (enemigos).

---

## Cómo Agregar Nuevos Enemigos

Para crear un nuevo tipo de enemigo para un nivel:

1. **Crear la escena del enemigo:**
   - Duplique `scenes/enemies/base_enemy.tscn`.
   - Renombre la escena (ejemplo: `scenes/enemies/enemy_brazil.tscn`).
   - Abra la escena y personalice el sprite del enemigo.

2. **Personalizar los parámetros de comportamiento:**
   - En el Inspector de Godot 4.7, ajuste las variables exportadas (`@export`):
     - `patrol_point_a`: Posición inicial de patrulla (Vector2).
     - `patrol_point_b`: Posición final de patrulla (Vector2).
   - Para modificar velocidades u otras constantes, puede crear un script hijo que extienda `base_enemy.gd`:
     ```gdscript
     extends "res://scripts/enemies/base_enemy.gd"

     # Sobreescribir constantes para este tipo de enemigo
     const PATROL_SPEED: float = 100.0    # Más rápido que el base (80)
     const CHASE_SPEED: float = 180.0     # Más rápido que el base (150)
     const DETECTION_RANGE: float = 250.0  # Mayor rango de detección
     const LOSE_RANGE: float = 350.0       # Mayor rango de pérdida
     ```

3. **Crear el sprite del enemigo:**
   - Cree un sprite placeholder (o arte final) con forma y color distintos a los enemigos existentes.
   - Colóquelo en `assets/sprites/enemies/`.
   - Configure el AnimatedSprite2D con las animaciones: `idle`, `patrol`, `chase`, `death`.

4. **Colocar el enemigo en el nivel:**
   - Abra la escena del nivel correspondiente (ejemplo: `scenes/levels/brazil.tscn`).
   - Instancie la nueva escena de enemigo como hijo del nodo `Enemies`.
   - Ajuste la posición y los puntos de patrulla en el Inspector.

5. **Actualizar el conteo de enemigos (opcional):**
   - Si la configuración del nivel almacena un conteo total de enemigos (`total_enemies`), actualice ese valor en `resources/level_data/` para reflejar el nuevo total.

6. **Probar el comportamiento:**
   - Ejecute el nivel y verifique que el enemigo:
     - Patrulla entre sus dos puntos definidos.
     - Detecta al jugador al entrar en su rango (200px por defecto).
     - Persigue al jugador cuando está dentro del rango.
     - Vuelve a patrullar cuando el jugador se aleja (300px por defecto).
     - Muere correctamente cuando el jugador lo pisa desde arriba.
     - Otorga el rebote de 300px/s al jugador al ser pisado.

