import json
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_http_methods
from .models import Sala, SalaPregunta, SalaLocalizacion, Localizacion, EstudianteResultado, Respuesta


KEY_MAP = {
    "egipto": "egypt",
    "roma": "rome",
    "mexico": "mexico",
    "china": "china",
    "sidney": "sydney"
}

LEVEL_TO_LOCAL_ID = {
    "egypt": 1,
    "rome": 2,
    "mexico": 3,
    "china": 4,
    "sydney": 5
}


def _normalize_key(name: str) -> str:
    cleaned = name.lower().replace('í', 'i').replace('é', 'e').strip()
    return KEY_MAP.get(cleaned, cleaned)


@csrf_exempt
@require_http_methods(["GET"])
def api_sala(request, codigo=None):
    if not codigo:
        codigo = request.GET.get('codigo', '').strip()

    if not codigo:
        return JsonResponse({"success": False, "error": "Código de sala no proporcionado."}, status=400)

    codigo = codigo.upper().strip()

    try:
        sala = Sala.objects.get(sala_codigo__iexact=codigo, sala_activa=1)
    except Sala.DoesNotExist:
        return JsonResponse({"success": False, "error": f"La sala con código '{codigo}' no existe o no está activa."}, status=404)

    # 1. Información de la sala
    profesor_nombre = ""
    if sala.sala_usuario:
        profesor_nombre = f"{sala.sala_usuario.usuario_nombre} {sala.sala_usuario.usuario_apellido}".strip()

    payload = {
        "success": True,
        "sala": {
            "id": sala.sala_id,
            "codigo": sala.sala_codigo,
            "nombre": sala.sala_nombre,
            "descripcion": sala.sala_descripcion or "",
            "profesor": profesor_nombre
        },
        "levels": {},
        "questions": {}
    }

    # 2. Niveles y personalizaciones
    locales = Localizacion.objects.all().order_by('local_id')
    custom_locales = {sl.local_id: sl for sl in SalaLocalizacion.objects.filter(sala=sala)}

    local_id_to_key = {}
    for loc in locales:
        lkey = _normalize_key(loc.local_nombre)
        local_id_to_key[loc.local_id] = lkey
        custom = custom_locales.get(loc.local_id)

        payload["levels"][lkey] = {
            "local_id": loc.local_id,
            "title": custom.custom_titulo if custom and custom.custom_titulo else loc.local_nombre,
            "description": custom.custom_descripcion if custom and custom.custom_descripcion else loc.local_descripcion,
            "thumbnail_url": custom.custom_thumb_url if custom and custom.custom_thumb_url else (loc.local_thumb or ""),
            "background_url": custom.custom_bg_url if custom and custom.custom_bg_url else (loc.local_backg or ""),
            "custom_enemy": custom.custom_enemigo if custom and custom.custom_enemigo else (loc.local_npca or "")
        }
        payload["questions"][lkey] = []

    # 3. Preguntas asignadas a la sala
    sala_preguntas = SalaPregunta.objects.filter(sala=sala, pregunta__pregunta_activo=1).select_related('pregunta').order_by('orden', 'pregunta_id')

    for sp in sala_preguntas:
        preg = sp.pregunta
        lkey = local_id_to_key.get(preg.pregunta_local_id, "egypt")
        if lkey not in payload["questions"]:
            payload["questions"][lkey] = []

        respuestas = Respuesta.objects.filter(respuesta_pregunta=preg).order_by('respuesta_id')
        options = []
        correct_indices = []
        feedbacks = []
        feedback_correct = ""
        feedback_incorrect = ""

        for idx, r in enumerate(respuestas):
            options.append(r.respuesta_descripcion)
            feedbacks.append(r.respuesta_feedback or "")
            if r.respuesta_correcta:
                correct_indices.append(idx)
                if not feedback_correct and r.respuesta_feedback:
                    feedback_correct = r.respuesta_feedback
            else:
                if not feedback_incorrect and r.respuesta_feedback:
                    feedback_incorrect = r.respuesta_feedback

        q_item = {
            "id": preg.pregunta_id,
            "question_text": preg.pregunta_descripcion,
            "guia": preg.pregunta_guia or "",
            "options": options,
            "correct_indices": correct_indices,
            "feedback_correct": feedback_correct,
            "feedback_incorrect": feedback_incorrect,
            "feedbacks": feedbacks,
            "time_limit": 0.0,
            "question_type": 0
        }
        payload["questions"][lkey].append(q_item)

    response = JsonResponse(payload, json_dumps_params={'ensure_ascii': False})
    response["Access-Control-Allow-Origin"] = "*"
    return response


@csrf_exempt
@require_http_methods(["POST", "OPTIONS"])
def api_guardar_resultado(request):
    if request.method == "OPTIONS":
        response = JsonResponse({"status": "ok"})
        response["Access-Control-Allow-Origin"] = "*"
        response["Access-Control-Allow-Methods"] = "POST, OPTIONS"
        response["Access-Control-Allow-Headers"] = "Content-Type"
        return response

    try:
        data = json.loads(request.body.decode('utf-8'))
    except Exception:
        return JsonResponse({"success": False, "error": "Payload JSON inválido."}, status=400)

    codigo = data.get('codigo', '').strip().upper()
    estudiante = data.get('estudiante_nombre', '').strip()
    nivel_id = data.get('nivel_id', '').strip().lower()

    if not codigo or not estudiante or not nivel_id:
        return JsonResponse({"success": False, "error": "Campos obligatorios incompletos (codigo, estudiante_nombre, nivel_id)."}, status=400)

    try:
        sala = Sala.objects.get(sala_codigo__iexact=codigo)
    except Sala.DoesNotExist:
        return JsonResponse({"success": False, "error": "Sala no encontrada."}, status=404)

    # Mapeo exacto consistente de nivel a local_id
    target_local_id = LEVEL_TO_LOCAL_ID.get(nivel_id)
    loc = None
    if target_local_id:
        loc = Localizacion.objects.filter(local_id=target_local_id).first()
    if not loc:
        loc = Localizacion.objects.first()

    acertadas = int(data.get('correct_answers', data.get('preguntas_acertadas', 0)))
    totales = int(data.get('total_questions', data.get('total_preguntas', 0)))
    estrellas = int(data.get('star_rating', data.get('estrellas', 0)))
    puntaje = int(data.get('best_score', data.get('puntaje', 0)))
    completado = int(data.get('completado', 1))

    res = EstudianteResultado.objects.create(
        sala=sala,
        estudiante_nombre=estudiante,
        local=loc,
        preguntas_acertadas=acertadas,
        total_preguntas=totales,
        estrellas=estrellas,
        puntaje=puntaje,
        completado=completado
    )

    response = JsonResponse({"success": True, "resultado_id": res.resultado_id})
    response["Access-Control-Allow-Origin"] = "*"
    return response
