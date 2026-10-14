## Recurso personalizado que define la estructura de una pregunta de geometría.
## Se usa como tipo base para todos los archivos .tres de preguntas del juego.
class_name QuestionResource
extends Resource

## Tipos de pregunta soportados por el sistema.
enum QuestionType { SINGLE, TRUE_FALSE, MULTIPLE_SELECTION }

## Texto de la pregunta que se muestra al jugador.
@export var question_text: String = ""

## Opciones de respuesta disponibles (2 para verdadero/falso, 4 para las demás).
@export var options: Array[String] = []

## Índices de las opciones correctas (puede ser más de uno en selección múltiple).
@export var correct_indices: Array[int] = []

## Tipo de pregunta: SINGLE, TRUE_FALSE o MULTIPLE_SELECTION.
@export var question_type: QuestionType = QuestionType.SINGLE

## Límite de tiempo en segundos. 0 significa sin límite.
@export var time_limit: float = 0.0

## Imagen opcional que acompaña la pregunta.
@export var image: Texture2D = null

## Retroalimentación mostrada cuando la respuesta es correcta.
@export var feedback_correct: String = ""

## Retroalimentación mostrada cuando la respuesta es incorrecta.
@export var feedback_incorrect: String = ""

## Tema de geometría al que pertenece la pregunta.
@export var geometry_topic: String = ""

## Nivel de dificultad (1 = fácil, 2 = medio, 3 = difícil).
@export var difficulty: int = 1
