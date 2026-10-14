from django.urls import path, re_path
from .views import api_sala, api_guardar_resultado

urlpatterns = [
    # Compatibilidad con /api/sala/ y /api/sala
    path('api/sala/', api_sala, name='api_sala_query'),
    path('api/sala/<str:codigo>/', api_sala, name='api_sala_param_slash'),
    path('api/sala/<str:codigo>', api_sala, name='api_sala_param'),
    # Compatibilidad con /api/resultado/ y /api/resultado
    path('api/resultado/', api_guardar_resultado, name='api_guardar_resultado_slash'),
    path('api/resultado', api_guardar_resultado, name='api_guardar_resultado'),
    
    # Compatibilidad directa si la URL base ya incluye /api
    path('sala/', api_sala, name='sala_query'),
    path('sala/<str:codigo>/', api_sala, name='sala_param_slash'),
    path('sala/<str:codigo>', api_sala, name='sala_param'),
    path('resultado/', api_guardar_resultado, name='guardar_resultado_slash'),
    path('resultado', api_guardar_resultado, name='guardar_resultado'),
]
