extends Control
## Menú de Nuna: independiente del personaje y de los subsistemas originales.
## Globals.reiniciar() restaura dominio, inventarios y estados Popochiu sincrónicamente.

## "Jugar" arranca por la intro (teatro → calle → recepción → habitación 101).
const ESCENA_JUEGO := "res://game/rooms/teatro/room_teatro.tscn"
const RUTA_FONDO := "res://arte/menu/fondo_menu.png"
const RUTA_FUENTE := "res://arte/fuentes/monogram-extended.ttf"
const RUTA_NUNA := "res://arte/nuna/nuna.png"
const RUTA_NUNA_DATOS := "res://arte/nuna/nuna.json"
const SLOT := 1
const Validador = preload("res://game/menu/menu_guardado.gd")
const COLOR_OSCURO := Color8(34, 32, 52)
const COLOR_AZUL := Color8(48, 96, 130)
const COLOR_GRIS := Color8(155, 173, 183)
const COLOR_CLARO := Color8(203, 219, 252)

var listo := false
var ocupado := false
var jugar: Button
var continuar: Button
var mensaje: Label
var _botones: Array[Button] = []
var _lienzo: Control
var _nuna: AnimatedSprite2D
var _tiempo := 0.0
## Placa de créditos antes del menú: solo la primera vez que se abre el juego
## (al volver al menú desde una partida no se repite). Un clic o una tecla la saltea.
const CREDITOS := [
	["CASI HUMANO", 40, 32, Color8(203, 219, 252)],
	["un juego creado por", 84, 16, Color8(155, 173, 183)],
	["Lorena Garzón y Nicole Mejía Cruz", 100, 16, Color8(203, 219, 252)],
	["Artes Multimediales 4 - 2026", 128, 16, Color8(155, 173, 183)],
]
const CREDITOS_SEGUNDOS := 3.5
static var _creditos_vistos := false
var _placa: ColorRect
var _saltar_placa := false
## Sonido también desde el menú: el mismo parlante y los mismos niveles que el HUD del juego
## (se guardan en el mismo archivo, así lo que elijas acá vale adentro del juego).
var _boton_sonido: TextureRect
var _panel_sonido: ColorRect
var _nivel_musica := InterfazUI.NIVEL_MUSICA_INICIAL
var _nivel_voces := InterfazUI.NIVEL_VOCES_INICIAL


func _ready() -> void:
	Musica.tocar(&"menu")
	# Flecha y manito del juego también en el menú (acá se ve el mouse del sistema).
	CursorPixel.aplicar_al_sistema()
	var capa := CanvasLayer.new()
	capa.layer = 11 # Sobre el HUD, debajo de las transiciones de Popochiu.
	add_child(capa)
	_lienzo = Control.new()
	_lienzo.size = Vector2(320, 180)
	_lienzo.theme = _crear_tema()
	_lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	capa.add_child(_lienzo)
	get_viewport().size_changed.connect(_centrar)
	_centrar()

	var fondo := TextureRect.new()
	fondo.texture = load(RUTA_FONDO)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.add_child(fondo)

	var titulo := Label.new()
	titulo.text = "CASI HUMANO"
	titulo.position = Vector2(0, 12)
	titulo.size = Vector2(320, 30)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", COLOR_CLARO)
	titulo.add_theme_color_override("font_shadow_color", COLOR_OSCURO)
	titulo.add_theme_constant_override("shadow_offset_x", 0)
	titulo.add_theme_constant_override("shadow_offset_y", 2)
	_lienzo.add_child(titulo)
	_crear_nuna()

	var botones := VBoxContainer.new()
	botones.position = Vector2(126, 104)
	botones.size = Vector2(68, 0)
	botones.add_theme_constant_override("separation", 4)
	_lienzo.add_child(botones)
	jugar = _crear_boton("Jugar", botones, _al_jugar)
	continuar = _crear_boton("Continuar", botones, _al_continuar)
	continuar.visible = FileAccess.file_exists(PopochiuSaveLoad.SAVE_GAME_PATH % SLOT)
	if not OS.has_feature("web"):
		_crear_boton("Salir", botones, func (): get_tree().quit())

	_crear_boton_sonido()

	mensaje = Label.new()
	mensaje.position = Vector2(8, 164)
	mensaje.size = Vector2(304, 16)
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.add_theme_font_size_override("font_size", 16)
	mensaje.add_theme_color_override("font_color", COLOR_CLARO)
	_lienzo.add_child(mensaje)
	_set_ocupado(true)
	_ocultar_hud()
	# En las pruebas automáticas (sin ventana) no hace falta esperar los créditos.
	if not _creditos_vistos and DisplayServer.get_name() != "headless":
		_crear_placa()
		_mostrar_creditos()
	# E._ready() termina después de un frame (inventarios y estados iniciales).
	for _frame in range(300):
		await get_tree().process_frame
		if is_instance_valid(G.gui) and not R.rooms_states.is_empty():
			listo = true
			break
	_ocultar_hud()
	G.block()
	E.in_room = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not listo:
		mensaje.text = "No se pudo inicializar el juego."
		for boton in _botones:
			if boton.text == "Salir":
				boton.disabled = false
				boton.grab_focus()
		return
	while is_instance_valid(_placa):
		await get_tree().process_frame
	_set_ocupado(false)
	jugar.grab_focus()
	# Otra vez, ya con el motor listo: si la primera no arrancó, esta sí (si ya suena, no hace nada).
	Musica.tocar(&"menu")


func _process(delta: float) -> void:
	_tiempo += delta
	if is_instance_valid(_nuna):
		_nuna.position.y = 90 + roundf(sin(_tiempo * 3.0) * 2.0)


func _input(event: InputEvent) -> void:
	if is_instance_valid(_panel_sonido) and event.is_action_pressed("ui_cancel"):
		_cerrar_sonido()
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(_placa) or not event.is_pressed():
		return
	if event is InputEventMouseButton or event is InputEventKey:
		_saltar_placa = true
		get_viewport().set_input_as_handled()


func _crear_placa() -> void:
	_placa = ColorRect.new()
	_placa.color = COLOR_OSCURO
	_placa.size = Vector2(320, 180)
	_placa.mouse_filter = Control.MOUSE_FILTER_STOP
	for datos: Array in CREDITOS:
		var linea := Label.new()
		linea.text = datos[0]
		linea.position = Vector2(0, datos[1])
		linea.size = Vector2(320, datos[2] + 4)
		linea.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		linea.add_theme_font_size_override("font_size", datos[2])
		linea.add_theme_color_override("font_color", datos[3])
		linea.modulate.a = 0.0
		_placa.add_child(linea)
	_lienzo.add_child(_placa)  # último hijo: queda encima del menú


## Las líneas aparecen en escalones (pixel art), se quedan un rato y se van.
func _mostrar_creditos() -> void:
	for linea in _placa.get_children():
		await _fundir(linea, 1.0)
	var espera := 0.0
	while espera < CREDITOS_SEGUNDOS and not _saltar_placa:
		await get_tree().process_frame
		espera += get_process_delta_time()
	await _fundir(_placa, 0.0)
	_creditos_vistos = true
	_placa.queue_free()
	_placa = null


func _fundir(nodo: CanvasItem, hasta: float) -> void:
	var desde := nodo.modulate.a
	for escalon in [0.34, 0.67, 1.0]:
		if _saltar_placa and hasta > 0.0:
			nodo.modulate.a = hasta
			return
		nodo.modulate.a = lerpf(desde, hasta, escalon)
		await get_tree().create_timer(0.12).timeout


func _centrar() -> void:
	_lienzo.position = ((get_viewport_rect().size - _lienzo.size) / 2.0).floor()


func _ocultar_hud() -> void:
	var gui: PopochiuGraphicInterface = G.gui if is_instance_valid(G.gui) else E.gui
	if is_instance_valid(gui):
		if gui.has_method("mostrar_habitacion"):
			gui.call("mostrar_habitacion", false)
		else:
			gui.hide()


func _crear_nuna() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RUTA_NUNA_DATOS))
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 1.0)
	var textura: Texture2D = load(RUTA_NUNA)
	# nuna.json ahora viene en formato "Hash" (frames como diccionario): SpriteJson los ordena.
	var cuadros: Array = SpriteJson.cuadros_de(datos)
	for etiqueta: Dictionary in datos.meta.frameTags:
		if etiqueta.name != "flota_frente":
			continue
		for indice in range(int(etiqueta.from), int(etiqueta.to) + 1):
			var frame: Dictionary = cuadros[indice]
			var atlas := AtlasTexture.new()
			atlas.atlas = textura
			atlas.region = Rect2(frame.frame.x, frame.frame.y, frame.frame.w, frame.frame.h)
			frames.add_frame(&"default", atlas, float(frame.duration) / 1000.0)
	_nuna = AnimatedSprite2D.new()
	_nuna.sprite_frames = frames
	_nuna.position = Vector2(160, 90)
	_lienzo.add_child(_nuna)
	_nuna.play()


func _crear_boton(texto: String, contenedor: Container, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(68, 16)
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	contenedor.add_child(boton)
	boton.pressed.connect(accion)
	_botones.append(boton)
	return boton


func _crear_tema() -> Theme:
	var tema_menu := Theme.new()
	var fuente: FontFile = load(RUTA_FUENTE).duplicate()
	fuente.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fuente.hinting = TextServer.HINTING_NONE
	fuente.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	tema_menu.default_font = fuente
	tema_menu.default_font_size = 16
	tema_menu.set_stylebox("normal", "Button", _caja(COLOR_OSCURO, COLOR_GRIS))
	tema_menu.set_stylebox("hover", "Button", _caja(COLOR_AZUL, COLOR_CLARO))
	tema_menu.set_stylebox("focus", "Button", _caja(COLOR_AZUL, COLOR_CLARO))
	tema_menu.set_stylebox("pressed", "Button", _caja(COLOR_CLARO, COLOR_CLARO))
	tema_menu.set_color("font_color", "Button", COLOR_GRIS)
	tema_menu.set_color("font_hover_color", "Button", COLOR_CLARO)
	tema_menu.set_color("font_focus_color", "Button", COLOR_CLARO)
	tema_menu.set_color("font_pressed_color", "Button", COLOR_OSCURO)
	return tema_menu


func _caja(relleno: Color, borde: Color) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = relleno
	caja.border_color = borde
	caja.set_border_width_all(1)
	caja.content_margin_top = 0
	caja.content_margin_bottom = 2
	return caja


func _set_ocupado(valor: bool) -> void:
	ocupado = valor
	for boton in _botones:
		boton.disabled = valor


func _al_jugar() -> void:
	if ocupado or not listo:
		return
	_set_ocupado(true)
	Globals.reiniciar()
	E.loaded_game = {}
	_abrir_habitacion(ESCENA_JUEGO)


func _al_continuar() -> void:
	if ocupado or not listo:
		return
	_set_ocupado(true)
	var resultado: Dictionary = Validador.leer_slot(SLOT)
	if not resultado.error.is_empty():
		_error_carga(resultado.error)
		return
	# E.load_game() usa R.goto_room(), que requiere una habitación actual.
	# La restauración pública de estados seguida del cambio directo conserva
	# el ciclo room_readied/game_loaded/_on_restore_from_savegame del motor.
	Globals.reiniciar()
	E.loaded_game = PopochiuSaveLoad.new().load_game(SLOT)
	if E.loaded_game.is_empty():
		_error_carga("No se pudo cargar la partida.")
		return
	# El GUI base emite feedback dentro de game_loaded, antes del await del motor.
	# El callback estático sobrevive al menú y completa únicamente este arranque.
	E.game_loaded.connect(Validador.completar_carga_desde_menu, CONNECT_ONE_SHOT)
	E.game_load_started.emit()
	_abrir_habitacion(resultado.scene)


func _abrir_habitacion(ruta: String) -> void:
	G.block()
	E.camera.restore_default_limits()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var error := get_tree().change_scene_to_file(ruta)
	if error != OK:
		E.loaded_game = {}
		_error_carga("No se pudo abrir la habitación.")


func _error_carga(texto: String) -> void:
	if E.game_loaded.is_connected(Validador.completar_carga_desde_menu):
		E.game_loaded.disconnect(Validador.completar_carga_desde_menu)
	mensaje.text = texto
	E.in_room = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ocultar_hud()
	_set_ocupado(false)
	jugar.grab_focus()


# ---------- Sonido (el mismo parlante del HUD) ----------

func _crear_boton_sonido() -> void:
	_boton_sonido = TextureRect.new()
	_boton_sonido.texture = InterfazUI.crear_parlante()
	_boton_sonido.position = Vector2(302, 6)
	_boton_sonido.size = Vector2(12, 12)
	_boton_sonido.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_boton_sonido.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boton_sonido.modulate = COLOR_GRIS
	_boton_sonido.tooltip_text = "Sonido"
	_boton_sonido.mouse_filter = Control.MOUSE_FILTER_STOP
	_boton_sonido.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_boton_sonido.mouse_entered.connect(func (): _boton_sonido.modulate = COLOR_CLARO)
	_boton_sonido.mouse_exited.connect(func (): _boton_sonido.modulate = COLOR_GRIS)
	_boton_sonido.gui_input.connect(func (event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_abrir_sonido()
	)
	_lienzo.add_child(_boton_sonido)
	_leer_sonido()


func _leer_sonido() -> void:
	var cfg := ConfigFile.new()
	var maximo: int = InterfazUI.NIVELES_DB.size() - 1
	if cfg.load(InterfazUI.RUTA_SONIDO) == OK:
		_nivel_musica = clampi(int(cfg.get_value("volumen", "musica", _nivel_musica)), 0, maximo)
		_nivel_voces = clampi(int(cfg.get_value("volumen", "voces", _nivel_voces)), 0, maximo)


func _aplicar_sonido() -> void:
	var musica := AudioServer.get_bus_index(Musica.bus_retro())
	if musica >= 0:
		AudioServer.set_bus_volume_db(musica, InterfazUI.NIVELES_DB[_nivel_musica])
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(InterfazUI.bus_voces()), InterfazUI.NIVELES_DB[_nivel_voces])
	var cfg := ConfigFile.new()
	cfg.set_value("volumen", "musica", _nivel_musica)
	cfg.set_value("volumen", "voces", _nivel_voces)
	cfg.save(InterfazUI.RUTA_SONIDO)
	# Si el HUD del juego ya existe (escondido detrás del menú), que se entere del cambio.
	if is_instance_valid(G.gui) and G.gui.get("ui") != null and G.gui.ui.has_method("_cargar_sonido"):
		G.gui.ui._cargar_sonido()


func _abrir_sonido() -> void:
	if is_instance_valid(_panel_sonido):
		_cerrar_sonido()
		return
	_leer_sonido()
	_panel_sonido = ColorRect.new()
	_panel_sonido.color = Color(0, 0, 0, 0.6)
	_panel_sonido.size = Vector2(320, 180)
	_panel_sonido.mouse_filter = Control.MOUSE_FILTER_STOP
	_lienzo.add_child(_panel_sonido)
	_llenar_sonido()


func _cerrar_sonido() -> void:
	if is_instance_valid(_panel_sonido):
		_panel_sonido.queue_free()
		_panel_sonido = null
	if is_instance_valid(jugar) and not jugar.disabled:
		jugar.grab_focus()


func _llenar_sonido() -> void:
	for hijo in _panel_sonido.get_children():
		hijo.queue_free()
	var marco := PanelContainer.new()
	var estilo := _caja(COLOR_OSCURO, COLOR_CLARO)
	estilo.set_content_margin_all(6)
	marco.add_theme_stylebox_override("panel", estilo)
	marco.position = Vector2(70, 50)
	marco.custom_minimum_size = Vector2(180, 78)
	_panel_sonido.add_child(marco)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	marco.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Sonido"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", COLOR_CLARO)
	caja.add_child(titulo)
	caja.add_child(_fila_volumen("Música", _nivel_musica, func (n: int): _nivel_musica = n))
	caja.add_child(_fila_volumen("Voces", _nivel_voces, func (n: int): _nivel_voces = n))
	var cerrar := Button.new()
	cerrar.text = "Cerrar"
	cerrar.custom_minimum_size = Vector2(68, 16)
	cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cerrar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cerrar.pressed.connect(_cerrar_sonido)
	caja.add_child(cerrar)
	cerrar.grab_focus.call_deferred()


func _fila_volumen(titulo: String, nivel: int, guardar: Callable) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	var etiqueta := Label.new()
	etiqueta.text = titulo
	etiqueta.custom_minimum_size = Vector2(52, 0)
	etiqueta.add_theme_color_override("font_color", COLOR_GRIS)
	fila.add_child(etiqueta)
	var maximo: int = InterfazUI.NIVELES_DB.size() - 1
	fila.add_child(_boton_chico("-", func ():
		guardar.call(maxi(nivel - 1, 0))
		_aplicar_sonido()
		_llenar_sonido()
	))
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 1)
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(1, maximo + 1):
		var cuadro := ColorRect.new()
		cuadro.custom_minimum_size = Vector2(7, 8)
		cuadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cuadro.color = COLOR_CLARO if i <= nivel else COLOR_AZUL
		cuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barra.add_child(cuadro)
	fila.add_child(barra)
	fila.add_child(_boton_chico("+", func ():
		guardar.call(mini(nivel + 1, maximo))
		_aplicar_sonido()
		_llenar_sonido()
	))
	return fila


func _boton_chico(texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(16, 14)
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.pressed.connect(accion)
	return boton
