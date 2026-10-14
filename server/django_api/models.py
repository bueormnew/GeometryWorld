from django.db import models


class Rol(models.Model):
    rol_id = models.PositiveIntegerField(primary_key=True)
    rol_nombre = models.CharField(max_length=45)
    rol_descripcion = models.CharField(max_length=300)

    class Meta:
        managed = False
        db_table = 'rol'

    def __str__(self):
        return self.rol_nombre


class Usuario(models.Model):
    usuario_id = models.AutoField(primary_key=True)
    usuario_nombre = models.CharField(max_length=50)
    usuario_apellido = models.CharField(max_length=50)
    usuario_email = models.CharField(max_length=255)
    usuario_login = models.CharField(max_length=45)
    usuario_clave = models.CharField(max_length=255)
    usuario_activo = models.PositiveSmallIntegerField(default=1)
    usuario_rol = models.ForeignKey(Rol, models.DO_NOTHING, db_column='usuario_rol')
    usuario_token = models.CharField(max_length=256, blank=True, null=True)
    usuario_fecha_token = models.DateTimeField(blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'usuario'

    def __str__(self):
        return f"{self.usuario_nombre} {self.usuario_apellido} ({self.usuario_login})"


class Localizacion(models.Model):
    local_id = models.AutoField(primary_key=True)
    local_nombre = models.CharField(max_length=50)
    local_descripcion = models.CharField(max_length=300)
    local_backg = models.CharField(max_length=100, blank=True, null=True)
    local_thumb = models.CharField(max_length=100, blank=True, null=True)
    local_npca = models.CharField(max_length=100, blank=True, null=True)
    local_npch = models.CharField(max_length=100, blank=True, null=True)
    local_usuario = models.ForeignKey(Usuario, models.DO_NOTHING, db_column='local_usuario')

    class Meta:
        managed = False
        db_table = 'localizacion'

    def __str__(self):
        return self.local_nombre


class Pregunta(models.Model):
    pregunta_id = models.AutoField(primary_key=True)
    pregunta_descripcion = models.CharField(max_length=200)
    pregunta_activo = models.PositiveSmallIntegerField(default=1)
    pregunta_guia = models.CharField(max_length=500)
    pregunta_usuario = models.ForeignKey(Usuario, models.DO_NOTHING, db_column='pregunta_usuario')
    pregunta_local = models.ForeignKey(Localizacion, models.DO_NOTHING, db_column='pregunta_local')

    class Meta:
        managed = False
        db_table = 'pregunta'

    def __str__(self):
        return self.pregunta_descripcion


class Respuesta(models.Model):
    respuesta_id = models.AutoField(primary_key=True)
    respuesta_descripcion = models.CharField(max_length=200)
    respuesta_correcta = models.PositiveSmallIntegerField(default=0)
    respuesta_pregunta = models.ForeignKey(Pregunta, models.CASCADE, db_column='respuesta_pregunta', related_name='respuestas')
    respuesta_feedback = models.CharField(max_length=500)

    class Meta:
        managed = False
        db_table = 'respuesta'

    def __str__(self):
        status = "✓" if self.respuesta_correcta else "✗"
        return f"[{status}] {self.respuesta_descripcion}"


class Sala(models.Model):
    sala_id = models.AutoField(primary_key=True)
    sala_codigo = models.CharField(max_length=10, unique=True)
    sala_nombre = models.CharField(max_length=100)
    sala_descripcion = models.TextField(blank=True, null=True)
    sala_usuario = models.ForeignKey(Usuario, models.DO_NOTHING, db_column='sala_usuario')
    sala_activa = models.PositiveSmallIntegerField(default=1)
    fecha_creacion = models.DateTimeField(auto_now_add=True)

    class Meta:
        managed = False
        db_table = 'sala'

    def __str__(self):
        return f"{self.sala_codigo} - {self.sala_nombre}"


class SalaPregunta(models.Model):
    sala = models.ForeignKey(Sala, models.CASCADE, db_column='sala_id', related_name='sala_preguntas')
    pregunta = models.ForeignKey(Pregunta, models.CASCADE, db_column='pregunta_id')
    orden = models.PositiveIntegerField(default=0)

    class Meta:
        managed = False
        db_table = 'sala_pregunta'
        unique_together = (('sala', 'pregunta'),)


class SalaLocalizacion(models.Model):
    sala = models.ForeignKey(Sala, models.CASCADE, db_column='sala_id')
    local = models.ForeignKey(Localizacion, models.CASCADE, db_column='local_id')
    custom_titulo = models.CharField(max_length=100, blank=True, null=True)
    custom_descripcion = models.TextField(blank=True, null=True)
    custom_thumb_url = models.CharField(max_length=255, blank=True, null=True)
    custom_bg_url = models.CharField(max_length=255, blank=True, null=True)
    custom_enemigo = models.CharField(max_length=100, blank=True, null=True)

    class Meta:
        managed = False
        db_table = 'sala_localizacion'
        unique_together = (('sala', 'local'),)


class EstudianteResultado(models.Model):
    resultado_id = models.AutoField(primary_key=True)
    sala = models.ForeignKey(Sala, models.CASCADE, db_column='sala_id')
    estudiante_nombre = models.CharField(max_length=100)
    local = models.ForeignKey(Localizacion, models.CASCADE, db_column='local_id')
    preguntas_acertadas = models.PositiveIntegerField(default=0)
    total_preguntas = models.PositiveIntegerField(default=0)
    estrellas = models.PositiveSmallIntegerField(default=0)
    puntaje = models.IntegerField(default=0)
    completado = models.PositiveSmallIntegerField(default=0)
    fecha_registro = models.DateTimeField(auto_now_add=True)

    class Meta:
        managed = False
        db_table = 'estudiante_resultado'
