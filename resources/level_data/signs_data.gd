## Datos de contenido educativo para los letreros de cada nivel.
## Cada nivel contiene un arreglo de diccionarios con título y contenido.
## Contenido limitado a 60 palabras máximo por letrero.
## Los temas están conectados narrativamente con la cultura de cada país.
class_name SignsData
extends RefCounted


## Retorna el contenido de letreros para el nivel indicado.
static func get_signs_for_level(level_id: String) -> Array[Dictionary]:
	match level_id:
		"egypt":
			return _get_egypt_signs()
		"france":
			return _get_france_signs()
		"mexico":
			return _get_mexico_signs()
		"china":
			return _get_china_signs()
		_:
			push_warning("SignsData: nivel no reconocido: " + level_id)
			return []


## Retorna todos los letreros de todos los niveles como un diccionario.
static func get_all_signs() -> Dictionary:
	return {
		"egypt": _get_egypt_signs(),
		"france": _get_france_signs(),
		"mexico": _get_mexico_signs(),
		"china": _get_china_signs()
	}


# --- México (Nivel 3): Pirámides, perímetros y polígonos ---

static func _get_mexico_signs() -> Array[Dictionary]:
	return [
		{
			"title": "Pirámides mesoamericanas",
			"content": "Las pirámides de Teotihuacán combinan bases cuadradas y caras triangulares. Una pirámide de base cuadrada tiene 4 caras triangulares. Observa cómo las figuras planas forman una construcción tridimensional."
		},
		{
			"title": "Perímetro de una plaza",
			"content": "El perímetro es el contorno de una figura. Para hallar el perímetro de un cuadrado se suman sus cuatro lados. Si cada lado mide 6 metros, se necesitan 24 metros de cerca."
		},
		{
			"title": "El círculo del calendario",
			"content": "Los calendarios mesoamericanos usaban formas circulares. Un círculo tiene todos sus puntos a la misma distancia de su centro. Esa distancia se llama radio y el diámetro mide el doble."
		},
		{
			"title": "Rectángulos en los templos",
			"content": "Las escalinatas y patios de los templos usan rectángulos. Un rectángulo tiene lados opuestos iguales y cuatro ángulos rectos. Su área se obtiene multiplicando base por altura."
		}
	]


# --- Egipto (Nivel 2): Figuras básicas, triángulos, propiedades ---

static func _get_egypt_signs() -> Array[Dictionary]:
	return [
		{
			"title": "Las Pirámides y los Triángulos",
			"content": "Las pirámides de Giza tienen caras triangulares. Existen varios tipos de triángulos: equilátero (3 lados iguales), isósceles (2 lados iguales) y escaleno (todos diferentes). Las pirámides usan triángulos isósceles en sus caras laterales."
		},
		{
			"title": "El Círculo y el Sol Egipcio",
			"content": "Los egipcios veneraban al dios Ra, representado como un círculo solar. La circunferencia es el contorno del círculo. Se calcula multiplicando el diámetro por pi (π ≈ 3.14). El área del círculo es π multiplicado por el radio al cuadrado."
		},
		{
			"title": "Rectángulos en los Jeroglíficos",
			"content": "Los cartuchos jeroglíficos son rectángulos redondeados que encierran nombres de faraones. Un rectángulo tiene lados opuestos iguales y paralelos. Sus diagonales se cruzan en el punto medio y miden lo mismo."
		},
		{
			"title": "El Cuadrado en los Templos",
			"content": "Las bases de muchos templos egipcios son cuadrados perfectos. Un cuadrado tiene 4 lados iguales, 4 ángulos rectos y 2 diagonales iguales que se cruzan perpendicularmente. Es la figura regular de 4 lados más simétrica."
		}
	]


# --- Francia (Nivel 3): Área y perímetro ---

static func _get_france_signs() -> Array[Dictionary]:
	return [
		{
			"title": "El Área de la Torre Eiffel",
			"content": "La base de la Torre Eiffel forma un cuadrado de 125 metros de lado. El área de un cuadrado se calcula como lado × lado. Así, la base ocupa 125 × 125 = 15 625 metros cuadrados. ¡Eso es más grande que dos canchas de fútbol!"
		},
		{
			"title": "Perímetro del Louvre",
			"content": "El perímetro es la suma de todos los lados de una figura. La pirámide del Louvre tiene una base cuadrada de 35 metros por lado. Su perímetro es 4 × 35 = 140 metros. Para calcular el perímetro, suma todas las longitudes exteriores."
		},
		{
			"title": "Áreas de Triángulos en Notre-Dame",
			"content": "Los vitrales de Notre-Dame contienen triángulos decorativos. El área de un triángulo se calcula como (base × altura) dividido entre 2. Si un vitral triangular mide 4 m de base y 6 m de alto, su área es (4×6)/2 = 12 m²."
		},
		{
			"title": "Perímetro de los Jardines de Versalles",
			"content": "Los jardines de Versalles tienen secciones rectangulares. El perímetro de un rectángulo se calcula como 2 × (base + altura). Un jardín de 50 m × 30 m tiene un perímetro de 2 × (50+30) = 160 metros de cerca necesaria."
		}
	]


static func _get_china_signs() -> Array[Dictionary]:
	return [
		{
			"title": "Polígonos en China",
			"content": "La Gran Muralla está formada por muchos tramos rectos. Un polígono es una figura cerrada hecha con segmentos. Sus lados y vértices permiten clasificarlo: triángulo, cuadrilátero, pentágono y más.",
			"topic": "polígonos"
		},
		{
			"title": "Perímetro",
			"content": "El perímetro es la distancia alrededor de una figura. Para un rectángulo se suman sus cuatro lados: 2 × largo + 2 × ancho. Medir perímetros ayuda a planear muros, jardines y caminos.",
			"topic": "perímetros"
		}
	]
