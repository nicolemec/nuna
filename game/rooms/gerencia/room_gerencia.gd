@tool
extends PopochiuRoom
## FINAL — La Gerencia y la Gran Máquina. No se tocan objetos: es pura charla.
## Nuna ya está adentro (no hay puerta de entrada), lee su expediente, ve la máquina por la puerta
## entreabierta, descubre que Din está hecho de frases recicladas y completa la ficha:
##   · «Todavía no lo sé» → la máquina no puede procesarlo, Nuna se sienta, el viejo baja la
##     palanca del mostrador y terminan los dos en el banco de afuera (final principal).
##   · Firmar el ascenso → Nuna atiende la recepción y repite las frases del viejo (alternativo).
## Los "planos" son imágenes fijas a pantalla completa (como las tomas): la máquina,
## el mostrador de la recepción y el banco de la calle.

const Data := preload("room_gerencia_state.gd")
const RUTA_MAQUINA := "res://arte/backgrounds/maquina.png"
## El cuarto de la máquina (fondo como la 202) y sus piezas, cada una animada por separado.
const RUTA_CUARTO_MAQUINA := "res://arte/backgrounds/maquina_cuarto.png"
const DIR_PIEZAS := "res://arte/objetos/maquina/maquina_%s.png"
## nombre: [x, y, orden, ancho, alto, cuadros, fps, letra chica del NO AUTORIZADO]
const PIEZAS_MAQUINA := {
	"bastidor": [140, 8, 0, 78, 58, 1, 1.0, "(Estructura de Gerencia. No se toca.)"],
	"cano": [36, 0, 1, 14, 90, 1, 1.0, "(Caño de bruma. Viene de la recepción.)"],
	"engranaje_mediano": [184, 14, 1, 25, 25, 4, 8.0, "(Engranaje en servicio. Mantenga las manos lejos.)"],
	"engranaje_grande": [150, 22, 2, 37, 37, 4, 5.0, "(Engranaje principal. Producción continua.)"],
	"engranaje_chico": [142, 47, 3, 17, 17, 4, 10.0, "(Engranaje en servicio. Mantenga las manos lejos.)"],
	"cable": [206, 116, 3, 62, 8, 1, 1.0, "(No desenchufar. Nunca.)"],
	"cuerpo": [120, 66, 4, 90, 56, 3, 4.0, "(Procesadora de miedo. Uso exclusivo de Gerencia.)"],
	"computadora": [266, 84, 4, 34, 40, 4, 3.0, "(Terminal de control. Usuario: GERENCIA.)"],
	"medidor": [190, 80, 5, 13, 13, 4, 6.0, "(Presión de miedo: óptima.)"],
	"cinta_entrada": [36, 108, 5, 84, 9, 4, 8.0, "(Línea de entrada. Frascos solamente.)"],
	"cinta_salida": [210, 112, 5, 40, 9, 4, 8.0, "(Línea de salida. Velas solamente.)"],
	"caja_velas": [250, 109, 5, 16, 14, 1, 1.0, "(Velas para la recepción. Contadas.)"],
	"fantasma": [300, 98, 5, 16, 20, 2, 4.0, ""],
}
const FRASCOS := ["frasco_ofelia", "frasco_bruno", "frasco_vale"]
const RUTA_MAQUINA_ANIM := "res://arte/objetos/maquina_anim.png"  # 3 cuadros de 161 x 128
const RUTA_RECEPCION := "res://arte/backgrounds/recepcion_hotel_bg.png"
const RUTA_CALLE := "res://arte/backgrounds/calle.png"
const RUTA_NUNA_PNG := "res://arte/nuna/nuna.png"
const RUTA_NUNA_JSON := "res://arte/nuna/nuna.json"
const RUTA_TIMBRE := "res://audio/sfx/timbre.wav"
const RUTA_FUENTE := "res://arte/fuentes/monogram-extended.ttf"
const MENU := "res://game/menu/menu_inicio.tscn"
const TOMA_EXPEDIENTE := "res://arte/tomas/toma_expediente.png"
## Los muebles de la oficina (nodos de $Muebles): al tocarlos, NO AUTORIZADO.
## La carpeta con el nombre de Nuna (arriba del archivador izquierdo) es lo único que se abre.
const EXPEDIENTE := "PapelesArchivoIzq"
const NO_AUTORIZADO := {
	"Lampara": "(Iluminación de Gerencia. Uso exclusivo de Gerencia.)",
	"Silla": "(Silla de Gerencia. Gerencia no está, pero la silla es suya.)",
	"Escritorio": "(Escritorio de Gerencia. Abrir cajones requiere un formulario.)",
	"PapelesEscritorioIzq": "(Informes de rendimiento. Confidencial.)",
	"PapelesEscritorioDer": "(Formularios para pedir formularios.)",
	"ArchivadorIzq": "(Archivo de aprendices. Solo personal autorizado.)",
	"ArchivadorDer": "(Archivo de huéspedes. Solo personal autorizado.)",
	"PapelesArchivoDer": "(Expedientes ajenos. No se mira lo que no es tuyo.)",
}
## Recortes de 320 de ancho de los fondos largos.
const X_RECEPCION := 140  # el mostrador y el lugar del viejo
const X_CALLE := 20       # el banco donde estaba el fantasma (x = 180 en la calle)
## Colores del cartel final (los mismos del teatro).
const COLOR_TITULO := Color8(251, 242, 54)
const COLOR_FRASE := Color8(203, 219, 252)
const COLOR_LETRA_CHICA := Color8(155, 173, 183)
const COLOR_SOMBRA := Color8(34, 32, 52)

var state: Data = load("res://game/rooms/gerencia/room_gerencia.tres")
var ocupado := true
var objeto_seleccionado: ObjetoInteractivo
var _timbre: AudioStreamPlayer
var _plano: CanvasLayer
var _maquina: AnimatedSprite2D
## El cuarto de la máquina: piezas animadas y los frascos/velas que viajan en las cintas.
var _piezas: Dictionary = {}
var _cintas: Array[Tween] = []
var _nuna_cuarto: AnimatedSprite2D
var _tocando_maquina := false
var _ocupada_maquina := false
var _toques_maquina := 0
signal _maquina_tocada
## Lo que Nuna anotó en el cuaderno antes de subir (sin las tarjetas de la Gerencia).
var _notas_previas: Array = []
## Mientras Nuna busca su expediente, se pueden tocar los muebles.
var _buscando := false
var _ocupada_buscando := false
var _intentos := 0
signal _expediente_encontrado


# ---------- Entrar ----------

func _on_room_entered() -> void:
	Musica.tocar(&"habitacion")
	if Globals.get("notas") != null:
		_notas_previas = Globals.notas.duplicate()
	Globals.pausado = true  # en la Gerencia no se gasta bruma: acá ya no hay turno
	G.gui.mostrar_habitacion(true)
	G.gui.ui.establecer_guia("")
	# Sin puerta de entrada: queda el vano negro del fondo y Nuna ya está adentro.
	C.player.position = $Markers/Inicio.position
	C.player.show()
	# Las puertas son las mismas de las habitaciones (cerradas). La de la máquina, espejada.
	$Props/Puerta.clickable = false
	$Props/Puerta.mostrar_cerrada()
	$Props/PuertaMaquina.clickable = false
	$Props/PuertaMaquina.mostrar_entreabierta(2)  # entreabierta: de ahí sale el ruido de la máquina
	_timbre = AudioStreamPlayer.new()
	if ResourceLoader.exists(RUTA_TIMBRE):
		_timbre.stream = load(RUTA_TIMBRE)
	_timbre.volume_db = -10.0
	_timbre.bus = InterfazUI.bus_voces()
	add_child(_timbre)


func _on_room_transition_finished() -> void:
	C.player.poner_birrete(false)  # en las habitaciones Nuna ya no lleva birrete
	G.block()
	await _entrar()
	await _buscar_expediente()
	await _expediente()
	await _la_maquina()
	await _din_somos_nosotros()
	var firma: bool = await _la_ficha()
	state.final_bueno = not firma
	if firma:
		await _final_firmar()
	else:
		await _final_sentarse()
		await _el_viejo_sube()
		await _la_palanca()
		await _el_banco()
	state.final_visto = true
	await _cartel_final(firma)
	Globals.pausado = false
	G.unblock()
	if is_instance_valid(G.gui) and G.gui.has_method("volver_al_menu"):
		G.gui.volver_al_menu()
	else:
		get_tree().change_scene_to_file(MENU)


## Nuna ya está adentro de la oficina (el ascensor la deja acá).
func _entrar() -> void:
	C.player.volver_a_reposo_frontal()
	await E.wait(0.6)
	await _decir("¿Hola? ¿Señor Gerente? ¿Señora Gerenta? ¿Alguien que gerencie?")
	await E.wait(1.0)
	await _decir("…No hay nadie.")
	await _decir("Es igualita a la pieza de Bruno. Pero sin Bruno. Y sin colores.")
	await C.player.walk($Markers/Escritorio.position)
	C.player.volver_a_reposo_frontal()
	await _decir("Un escritorio vacío y una silla vacía. Acá no trabaja nadie.")
	await _decir("Qué raro. Abajo todos trabajan para Gerencia… y Gerencia no está.")


# ---------- El expediente ----------

## Nuna busca algo con su nombre: los muebles dicen NO AUTORIZADO; la carpeta «NUNA» se abre.
func _buscar_expediente() -> void:
	await _decir("Si me evalúan, tiene que haber algo con mi nombre. Busco.")
	G.gui.ui.establecer_guia("Buscá algo con tu nombre. Hacé clic en los muebles.")
	_buscando = true
	G.unblock()
	await _expediente_encontrado
	_buscando = false
	G.block()
	G.gui.ui.establecer_guia("")


func _unhandled_input(event: InputEvent) -> void:
	if _tocando_maquina and not _ocupada_maquina:
		var c := event as InputEventMouseButton
		if c != null and c.pressed and c.button_index == MOUSE_BUTTON_LEFT and c.position.y < Ajustes.UI_Y:
			var nombre := _pieza_maquina_en(c.position)
			if not nombre.is_empty():
				get_viewport().set_input_as_handled()
				_tocar_pieza(nombre)
		return
	if not _buscando or _ocupada_buscando:
		return
	var clic := event as InputEventMouseButton
	if clic == null or not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	var punto: Vector2 = get_global_transform_with_canvas().affine_inverse() * clic.position
	if punto.y >= Ajustes.UI_Y:
		return
	var mueble := _mueble_en(punto)
	if mueble == null:
		return
	get_viewport().set_input_as_handled()
	_tocar_mueble(mueble)


## Para la manito del cursor (gui.gd): solo mientras se busca el expediente.
func hay_clickeable_en(punto: Vector2) -> bool:
	if _tocando_maquina:
		return not _ocupada_maquina and not _pieza_maquina_en(get_viewport().get_mouse_position()).is_empty()
	return _buscando and not _ocupada_buscando and _mueble_en(punto) != null


## El mueble de más adelante bajo el punto (los papeles van arriba de los muebles).
func _mueble_en(punto: Vector2) -> Sprite2D:
	var muebles := $Muebles.get_children()
	muebles.reverse()
	for m in muebles:
		var sprite := m as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var local := Vector2i(punto - sprite.position)
		var imagen := sprite.texture.get_image()
		if Rect2i(Vector2i.ZERO, imagen.get_size()).has_point(local) and imagen.get_pixelv(local).a > 0.0:
			return sprite
	return null


func _tocar_mueble(mueble: Sprite2D) -> void:
	_ocupada_buscando = true
	G.block()
	var nombre := String(mueble.name)
	var destino := Vector2(clampf(mueble.position.x + mueble.texture.get_width() / 2.0, 30.0, 290.0), 140.0)
	if nombre == EXPEDIENTE:
		destino = $Markers/Archivos.position
	await C.player.walk(destino)
	C.player.mirar_a(mueble.position + mueble.texture.get_size() / 2.0)
	if nombre == EXPEDIENTE:
		_expediente_encontrado.emit()
		return
	_sacudir(mueble)
	await G.gui.ui.mostrar_certificacion("NO AUTORIZADO.", NO_AUTORIZADO.get(nombre, "(Solo personal de Gerencia.)"))
	_intentos += 1
	if _intentos == 2:
		await _decir("Todo es de Gerencia. ¿No hay nada mío acá?")
		_sacudir(get_node("Muebles/" + EXPEDIENTE))
	elif _intentos >= 3:
		await _decir("Arriba del archivador hay una carpeta… ¿dice «NUNA»?")
		_sacudir(get_node("Muebles/" + EXPEDIENTE))
	G.unblock()
	_ocupada_buscando = false


## Tiembla un píxel a los costados (la misma pista que en las habitaciones).
func _sacudir(nodo: Node2D) -> void:
	var x := nodo.position.x
	var tw := create_tween()
	for dx in [1.0, -1.0, 1.0, -1.0, 0.0]:
		tw.tween_property(nodo, "position:x", x + dx, 0.06)


func _expediente() -> void:
	C.player.mirar_a(C.player.global_position + Vector2(-20, -30))
	await _decir("¡Una carpeta! Dice «NUNA». ¡Tengo un archivo! ¡Soy importante!")
	var toma: Toma = null
	if ResourceLoader.exists(TOMA_EXPEDIENTE):
		toma = await Toma.mostrar(self, TOMA_EXPEDIENTE)
	await G.gui.ui.mostrar_certificacion("EXPEDIENTE · NUNA (aprendiz)", "(Habitaciones completadas: 3. Sustos registrados: 9.)")
	await _decir("¿Nueve sustos? A ver…")
	await _decir("Ofelia sonrió. Bruno se asustó por haberse dormido, no por mí.")
	await _decir("Y Vale lloró y se rió a la vez.")
	await _decir("El Registro dice que eran sustos. ¿Me equivoqué yo o el Registro?")
	await G.gui.ui.mostrar_certificacion("Eficiencia: 87%. Tiempo improductivo: 0%.", "(¡Felicitaciones! Nunca descansaste.)")
	await _decir("¿Cero? ¡Pero si me senté en el banco de la calle!")
	await _decir("Ah, no. Eso fue antes de firmar. Lo de antes no cuenta.")
	await G.gui.ui.mostrar_certificacion("Nombre original: NO REGISTRADO.", "(Gustos personales: NO REGISTRADO.)")
	await _decir("¿Gustos personales? ¡Me gustan un montón de cosas!")
	await _decir("Ramón. Lumi. Ovi. La taza con dientes. El placard explosivo.")
	await _decir("…No entran. El casillero es para números.")
	await G.gui.ui.mostrar_certificacion("Identidad: en proceso de estandarización.", "(Le faltan dos sellos para ser alguien.)")
	if toma != null:
		await toma.cerrar()


# ---------- La puerta entreabierta: la Gran Máquina ----------

func _la_maquina() -> void:
	await _din("¡Llegaste, Nuna! ♥ Pasá. La evaluación es por acá.")
	await _decir("¡Din! ¿Por fin te voy a conocer? ¿Sos alto? ¿Tenés cadenas?")
	await _din("¡Gracias por tu respuesta! ♥")
	await C.player.walk($Markers/PuertaMaquina.position)
	C.player.mirar_a(C.player.global_position + Vector2(20, -20))
	await $Props/PuertaMaquina.abrir()  # termina de abrirse: de ahí sale la voz
	await _decir("La voz sale de esta puerta. Hay luz violeta… y bruma.")
	await _decir("Como en el tubo de la recepción.")
	await _decir("Permiso…")
	await _abrir_plano_maquina()
	await _entrar_al_cuarto()
	await E.wait(1.0)
	await _decir("…")
	await _decir("Es la máquina que me escupió. Y los caños… son los tubos de abajo.")
	await _decir("Entran frascos de bruma. Cada uno con su etiqueta.")
	await G.gui.ui.mostrar_certificacion("FRASCO: «Miedo a no servir más». Ofelia.", "(FRASCO: «Miedo a no alcanzar». Bruno.)")
	await _decir("Y uno con moñito: «Miedo a no ser vista». Vale.")
	await _decir("No es bruma. Es miedo. Envasado al vacío.")
	await _decir("Y salen velas. Velas cortitas. Como la que dejé en el mostrador.")
	await _decir("Entra miedo, sale tiempo. Y el tiempo no vuelve a nadie: se lo queda la máquina.")
	await _decir("Hay un fantasma con la computadora. ¡Hola! ¿Quién te obliga?")
	await E.wait(1.0)
	await _decir("…Nadie. No hay capataz. No hay látigo. No hay nadie mirando.")
	await _decir("Antes eran tres. Automatizaron: ahora trabaja uno solo por los tres. Por si acaso.")
	await _decir("Casi no se ve. Trabajó tanto que se gastó. Como Don Banco.")
	await _decir("La máquina no necesita jefe. Le alcanza con que tengamos miedo de no alcanzar.")
	await _decir("En la 202 anoté: «No aprendí para qué junto bruma».")
	await _decir("…Ahora sí. Para que la máquina no pare. Y para que yo no pare.")
	await _tocar_la_maquina()


func _din_somos_nosotros() -> void:
	await _decir("¿Y Din? Si es el jefe, tiene que estar por acá.")
	await _decir("Ahí… ¡un timbre! Un timbre pegado a la máquina. Como el del mostrador.")
	await _din("¡Tres sellos y soy profesional! ♥")
	await _decir("¡Eh! Eso lo dije yo. En la 101.")
	await _din("No preguntes cosas que no te van a pagar. ♥")
	await _decir("Y esa es del viejo.")
	await _din("Los profesionales siempre se ponen la 10, ¿no? ♥")
	await _decir("…Esa también es mía.")
	await E.wait(0.8)
	await _decir("Por eso Din nunca escucha: no tiene orejas. Solo repite.")
	await _decir("Din no es un jefe. Es lo que nos decimos para no parar, con un corazoncito al final.")
	await _decir("Nuestro miedo, reciclado. ♥")
	await _decir("Y la máquina anda porque la empujamos. Yo también: nueve sustos.")
	await _decir("Gratis. Y encima me sentí profesional.")


# ---------- La ficha ----------

## Devuelve true si Nuna firma el ascenso (final alternativo).
func _la_ficha() -> bool:
	await _din("Para el ascenso falta un solo campo: OBJETIVO PERSONAL. ♥")
	await _din("Solo se aceptan números. Sugerencia: 110%. ♥")
	await G.gui.ui.mostrar_certificacion("OBJETIVO PERSONAL: __________", "(Formato aceptado: números. Firma al pie.)")
	await _decir("Mi objetivo personal…")
	await _decir("Al principio era juntar sellos. Ya los junté todos.")
	await _decir("Y no sé para qué. Bueno: sí sé. Para la máquina.")
	await _decir("Pero eso es el objetivo de la máquina, no el mío.")
	await _decir("Tengo que elegir.")
	var con := "Con el delineador." if Globals.tiene_extra("delineador") else "Con el dedo, en la bruma."
	var eleccion := EleccionFicha.new()
	eleccion.opciones = [
		["FIRMAR EL ASCENSO", "Objetivo: 110%.", "Te ascienden. Turno eterno."],
		["ESCRIBIR «TODAVÍA NO LO SÉ»", con, "No es un número."],
	]
	add_child(eleccion)
	var opcion: int = await eleccion.elegido
	eleccion.queue_free()
	return opcion == 0


# ---------- Final principal: «Todavía no lo sé» ----------

func _final_sentarse() -> void:
	if Globals.tiene_extra("delineador"):
		await _decir("Con el delineador de Vale. Sirve para escribir cosas que no se borran.")
	else:
		await _decir("Con el dedo, en la bruma del vidrio. Letra grande, para que se lea bien.")
	await G.gui.ui.mostrar_certificacion("OBJETIVO PERSONAL: Todavía no lo sé.", "(No es un número.)")
	await _decir("Es la verdad. Es lo más verdadero que escribí en todo el turno.")
	await _din("ERROR: NO MEDIBLE. ♥")
	await _din("Procesando… ♥")
	# La máquina intenta clasificar el cuaderno de Nuna: nombres, dibujos, preguntas.
	var muestras: Array = ["Ramón, Lumi, Doña Cortina, Ovi.", "Ofelia sonrió."]
	for i in _notas_previas.size():
		var nota: String = _notas_previas[_notas_previas.size() - 1 - i]
		# Solo lo que escribió Nuna (no los carteles de Din ni las tarjetas en mayúsculas).
		if nota.begins_with("DIN") or nota == nota.to_upper() or nota.length() > 70:
			continue
		muestras.push_front(nota)
		if muestras.size() >= 4:
			break
	await _decir("Te ayudo: te leo mi cuaderno, así sabés quién soy.")
	for nota in muestras.slice(0, 3):
		await G.gui.ui.mostrar_certificacion("CLASIFICANDO: «%s»" % nota, "(Resultado: NO MEDIBLE.)")
	await _din("Procesando… ♥")
	await _decir("Tarda. Mientras procesa… me siento un ratito.")
	_frenar_maquina(0.5)
	await _decir("En el piso. Sin perturbar, sin poseer, sin aparecer. Nada.")
	await _din("¿Seguís ahí? ♥")
	await _decir("Sigo acá.")
	await _din("¿Seguís ahí? ♥")
	await _decir("Sí. Pero no estoy haciendo nada.")
	_frenar_maquina(0.2)
	await _decir("Si no hago nada, no asusto. Si no asusto, no hay bruma.")
	await _decir("Y sin bruma la máquina no come.")
	await _din("¿Seguís a… ♥")
	await E.wait(1.2)
	await _decir("…Se calló.")
	await _decir("La máquina sabe qué hacer con el apuro. No sabe qué hacer con la calma.")
	# Vuelve a la oficina: Nuna en el piso, al lado de la puerta entreabierta.
	await _cerrar_plano()
	C.player.position = $Markers/PuertaMaquina.position + Vector2(0, 4)
	C.player.volver_a_reposo_frontal()
	await E.wait(1.0)


## El ruido de arriba se cortó por primera vez en siglos: el viejo sube a ver qué pasa.
func _el_viejo_sube() -> void:
	var viejo := ViejoRecepcion.new()
	add_child(viejo)
	move_child(viejo, $Characters.get_index())
	await viejo.aparecer(Vector2(200, 146))
	await _viejo(viejo, "Se cortó el ruido de arriba. En siglos nunca se cortó.")
	await _viejo(viejo, "…Pibe. ¿Qué hacés en el piso?")
	await _decir("Nada.")
	await _viejo(viejo, "¿Nada?")
	await _decir("Nada de nada. ¿Querés probar? Es más fácil de lo que parece.")
	await viejo.suspirar()
	await _viejo(viejo, "Hace siglos que no hago nada.")
	await _viejo(viejo, "Antes tenía un cuaderno. Como el tuyo. Con dibujitos y nombres.")
	await _decir("¿Y qué pasó?")
	await _viejo(viejo, "Lo llené de sellos. No quedó lugar para lo otro.")
	await E.wait(0.8)
	await _viejo(viejo, "El primer día me mostraron una palanca. Abajo del mostrador.")
	await _viejo(viejo, "«No la toques nunca», me dijeron. Y nunca tuve tiempo ni de mirarla.")
	await _decir("¿Y hoy tenés tiempo?")
	await _viejo(viejo, "…Hoy la máquina está quieta. Hoy sí.")
	await _viejo(viejo, "Esperame acá.")
	await viejo.desaparecer()
	viejo.queue_free()


## El viejo baja a la recepción, corre papeles y polvo del mostrador y baja la palanca.
func _la_palanca() -> void:
	await _cambiar_plano(_plano_fondo(RUTA_RECEPCION, X_RECEPCION))
	var viejo := ViejoRecepcion.new()
	_plano.add_child(viejo)
	viejo.set_process(false)
	var papeles := Node2D.new()
	_plano.add_child(papeles)
	for i in 7:
		var hoja := ColorRect.new()
		hoja.size = Vector2(randi_range(5, 9), 2)
		hoja.color = Color8(232, 222, 196) if i % 2 == 0 else Color8(196, 184, 160)
		hoja.position = Vector2(112 + i * 3, 88 - (i % 3))
		papeles.add_child(hoja)
	var palanca := Palanca.new()
	palanca.position = Vector2(128, 97)
	palanca.visible = false
	_plano.add_child(palanca)
	await viejo.aparecer(Vector2(150, 146))
	await _viejo(viejo, "Papeles. Polvo. Más papeles. Un formulario de 1800…")
	var tw := create_tween().set_parallel()
	for hoja in papeles.get_children():
		Pixel.mover(tw, hoja, "position", hoja.position + Vector2(randi_range(-30, -10), randi_range(40, 56)), 0.5)
	await tw.finished
	palanca.visible = true
	await _viejo(viejo, "Ahí estás.")
	await _viejo(viejo, "Siempre estuvo acá. Al alcance de la mano.")
	await E.wait(0.6)
	palanca.bajar()
	_clonc()
	await E.wait(0.4)
	# Arriba, la máquina se apaga: la misma animación, quieta y oscura.
	await _mostrar_maquina_de_cerca(false)
	_frenar_maquina(0.0)
	await E.wait(1.0)
	await _decir("…Se apagó.")
	await _decir("Din no dice nada. Es la primera vez que no dice nada.")
	await _decir("Los fantasmas soltaron las palancas. Uno se está estirando.")


func _el_banco() -> void:
	await _cambiar_plano(_plano_fondo(RUTA_CALLE, X_CALLE))
	G.gui.ui.mostrar_hud(false)
	var nuna := _sprite_nuna()
	nuna.position = Vector2(146, 110)  # sentada en el banco
	_plano.add_child(nuna)
	var viejo := ViejoRecepcion.new()
	_plano.add_child(viejo)
	viejo.set_process(false)
	await viejo.aparecer(Vector2(214, 146))  # de pie, al lado del banco
	viejo._sprite.flip_h = true  # mira hacia Nuna
	viejo._sprite.position.x = ViejoRecepcion.X_MIRA_IZQUIERDA
	await E.wait(1.0)
	await _decir("¿Y ahora qué hacemos?")
	await _viejo(viejo, "No sé.")
	await _decir("¿Y eso está bien?")
	await _viejo(viejo, "Por ahora.")
	await _viejo(viejo, "Mañana a la mañana vencen los sellos. Y la máquina arranca de nuevo.")
	await _decir("Pero ahora es de noche.")
	await _viejo(viejo, "Ahora es de noche.")
	await E.wait(1.5)
	await _decir("En este banco conocí a Don Banco. Le puse el nombre por el banco.")
	await _viejo(viejo, "Le ponés nombre a todo.")
	await _decir("A todo lo que me importa.")
	await E.wait(1.0)
	await _viejo(viejo, "…¿Y el banco? ¿Cómo se llama?")
	await _decir("Todavía no lo sé. ¿Y vos?")
	await E.wait(2.5)


# ---------- Final alternativo: firmar ----------

## Nuna firma, la ascienden a Recepción y eso jubila al viejo: el puesto es uno solo.
## Después, «un siglo después», Nuna ya es el viejo: grande, gris, con su gorra y sus frases.
func _final_firmar() -> void:
	if Globals.tiene_extra("delineador"):
		await _decir("Firmo con el delineador de Vale. Para esto lo traje. No se borra.")
	await _decir("Firmo. Total, nadie lee las fichas. Y 110 es más que 100.")
	await G.gui.ui.mostrar_certificacion("OBJETIVO PERSONAL: 110%. ASCENSO APROBADO.", "(Puesto: Recepción. Turno: eterno.)")
	await _din("¡Ascenso aprobado! ♥ Presentate en Recepción.")
	await _decir("¿En Recepción? Pero ahí ya trabaja el viejo.")
	await _din("Ya no. ♥")
	# La recepción: el viejo detrás del mostrador por última vez.
	await _cambiar_plano(_plano_fondo(RUTA_RECEPCION, X_RECEPCION))
	var viejo := ViejoRecepcion.new()
	_plano.add_child(viejo)
	viejo.set_process(false)
	var frente := _frente_del_mostrador()
	_plano.add_child(frente)
	var nuna := _sprite_nuna()
	nuna.position = Vector2(-20, 125)
	_plano.add_child(nuna)
	await viejo.aparecer(Vector2(X_MOSTRADOR, 130))  # detrás del mostrador
	await _cruzar(nuna, Vector2(96, 125))
	await _viejo(viejo, "Bajó un papel de arriba. Con tu firma.")
	await _decir("¡Me ascendieron! ¡Al 110%! ¿Vamos a trabajar juntos?")
	await _viejo(viejo, "No, pibe. El puesto es uno solo.")
	await _viejo(viejo, "Vos subiste. Yo me jubilo.")
	await _decir("¿Jubilado? ¡Pero si la jubilación era una leyenda urbana!")
	await _viejo(viejo, "Era. Hasta que alguien firma tu lugar.")
	await viejo.suspirar()
	await _viejo(viejo, "La gorra queda en el mostrador. No abriga, pero da cargo.")
	await _viejo(viejo, "Me voy al banco de la calle. A no hacer nada. Como Don Banco.")
	await _decir("¿Y cuándo te vuelvo a ver?")
	await _viejo(viejo, "No preguntes cosas que no te van a pagar.")
	await viejo.desaparecer()
	viejo.queue_free()
	await E.wait(1.0)
	await _decir("…Se fue. Ni chau dijo.")
	await _decir("Bueno. Me pongo la gorra. Es mi primer día.")
	nuna.queue_free()
	# Nuna de recepcionista: más grande, más gris, con la gorra y el saco del viejo.
	var recepcionista := _nuna_recepcionista()
	_plano.add_child(recepcionista)
	_plano.move_child(recepcionista, frente.get_index())  # detrás del frente del mostrador
	recepcionista.modulate.a = 0.0
	await _fundir(recepcionista, 1.0)
	await E.wait(0.8)
	await _decir("Me queda grande.")
	await _din("¡Te damos la bienvenida a tu nuevo puesto! ♥ Tu nueva prioridad es esperar.")
	await _decir("¿Esperar qué?")
	await _din("¡Gracias por tu respuesta! ♥")
	# Corte: pasa el tiempo. El mismo mostrador, la misma gorra.
	await _intertitulo("Un siglo después.")
	recepcionista.play(&"suspira")
	await E.wait(1.2)
	recepcionista.play(&"neutral")
	_timbre.play()
	var nuevo := _sprite_nuna()
	nuevo.modulate = Color(1.0, 0.95, 0.7)  # recién graduado: todavía brilla
	nuevo.position = Vector2(-20, 125)
	_plano.add_child(nuevo)
	await _cruzar(nuevo, Vector2(110, 125))
	await _decir("APRENDIZ: ¡Hola! ¡Me acabo de recibir! ¡Vengo por el trabajo!")
	await _decir("APRENDIZ: ¿Me dan cadenas? ¿Una sábana?")
	await _recepcionista(recepcionista, "La empresa no da insumos.")
	await _decir("APRENDIZ: ¿Y cuándo voy a poder descansar?")
	await E.wait(0.8)
	await _recepcionista(recepcionista, "No preguntes cosas que no te van a pagar.")
	await E.wait(1.2)
	await _recepcionista(recepcionista, "…")
	await _recepcionista(recepcionista, "¿Eso lo dije yo?")
	await _decir("APRENDIZ: ¿Y usted cómo se llama?")
	await E.wait(1.5)
	await _recepcionista(recepcionista, "…No me acuerdo. No está en la ficha.")
	await E.wait(1.5)


## Nuna detrás del mostrador, a la escala del viejo: cuadros de 40 x 60, cara y gorra a la
## vista, el saco tapado por el frente del mostrador.
const RUTA_NUNA_RECEPCION_PNG := "res://arte/nuna/nuna_recepcion.png"
const RUTA_NUNA_RECEPCION_JSON := "res://arte/nuna/nuna_recepcion.json"
const X_MOSTRADOR := 200  # centro del lugar de atención (a la derecha de la pluma)
const Y_FRENTE_MOSTRADOR := 90  # desde acá, el mostrador tapa a quien atiende


func _nuna_recepcionista() -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = SpriteJson.cargar(RUTA_NUNA_RECEPCION_JSON, RUTA_NUNA_RECEPCION_PNG, {}, ["suspira"])
	sprite.position = Vector2(X_MOSTRADOR - 20, 52)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"neutral"):
		sprite.play(&"neutral")
	return sprite


func _recepcionista(sprite: AnimatedSprite2D, texto: String) -> void:
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"habla"):
		sprite.play(&"habla")
	await _decir(texto)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"neutral"):
		sprite.play(&"neutral")


## El frente del mostrador, por delante de quien atiende (recorte del mismo fondo).
func _frente_del_mostrador() -> Sprite2D:
	var frente := Sprite2D.new()
	frente.centered = false
	frente.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var recorte := AtlasTexture.new()
	recorte.atlas = load(RUTA_RECEPCION)
	recorte.region = Rect2(X_RECEPCION, Y_FRENTE_MOSTRADOR, 320, 152 - Y_FRENTE_MOSTRADOR)
	frente.texture = recorte
	frente.position = Vector2(0, Y_FRENTE_MOSTRADOR)
	return frente


## Un cartel a pantalla negra entre dos planos ("Un siglo después.").
func _intertitulo(texto: String) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 11
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(320, 152)
	fondo.modulate.a = 0.0
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(fondo)
	await _fundir(fondo, 1.0)
	var cartel := _cartel(capa, texto, 66, 16, COLOR_FRASE)
	await _fundir(cartel, 1.0)
	await E.wait(2.0)
	await _fundir(cartel, 0.0)
	await _fundir(fondo, 0.0)
	capa.queue_free()


# ---------- Cartel final (distinto del de la graduación) ----------

## El teatro dice «¡TE RECIBISTE!». Acá no hay felicitaciones: hay un resultado.
func _cartel_final(firmo: bool) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 70
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(320, 180)
	fondo.modulate.a = 0.0
	capa.add_child(fondo)
	await _fundir(fondo, 1.0)
	await E.wait(0.8)
	var lineas: Array
	if firmo:
		lineas = [
			["ASCENSO APROBADO", 40, 32, COLOR_TITULO],
			["Recepcionista. Turno eterno. Eficiencia: 110%.", 78, 16, COLOR_FRASE],
			["Nombre original: NO REGISTRADO.", 100, 16, COLOR_LETRA_CHICA],
		]
		G.gui.voz("CEREMONIA: Ascenso aprobado")
	else:
		lineas = [
			["OBJETIVO: NO MEDIBLE", 40, 32, COLOR_TITULO],
			["Una noche sin turno. Un banco. Alguien al lado.", 78, 16, COLOR_FRASE],
			["A las 8:00, la máquina arranca de nuevo.", 100, 16, COLOR_LETRA_CHICA],
		]
		G.gui.voz("CEREMONIA: Objetivo no medible")
	for datos in lineas:
		var cartel := _cartel(capa, datos[0], datos[1], datos[2], datos[3])
		await _fundir(cartel, 1.0)
		await E.wait(2.2)
	await E.wait(1.5)
	var fin := _cartel(capa, "CASI HUMANO", 140, 16, COLOR_LETRA_CHICA)
	await _fundir(fin, 1.0)
	await E.wait(3.0)


func _cartel(capa: CanvasLayer, texto: String, y: int, tamano: int, color: Color) -> Label:
	var cartel := Label.new()
	cartel.text = texto
	cartel.position = Vector2(0, y)
	cartel.size = Vector2(320, tamano + 4)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(RUTA_FUENTE):
		cartel.add_theme_font_override("font", load(RUTA_FUENTE))
	cartel.add_theme_font_size_override("font_size", tamano)
	cartel.add_theme_color_override("font_color", color)
	cartel.add_theme_color_override("font_shadow_color", COLOR_SOMBRA)
	cartel.add_theme_constant_override("shadow_offset_x", 0)
	cartel.add_theme_constant_override("shadow_offset_y", 1 if tamano <= 16 else 2)
	cartel.modulate.a = 0.0
	capa.add_child(cartel)
	return cartel


## Tres escalones de transparencia (pixel art: nada de fundidos suaves).
func _fundir(nodo: CanvasItem, hasta: float) -> void:
	var desde := nodo.modulate.a
	for escalon in [0.34, 0.67, 1.0]:
		if not is_instance_valid(nodo):
			return
		nodo.modulate.a = lerpf(desde, hasta, escalon)
		await get_tree().create_timer(0.1).timeout


# ---------- Planos ----------

## La máquina siempre se ve animada (la animación de 3 cuadros), nunca el fondo quieto.
func _abrir_plano_maquina() -> void:
	await _mostrar_maquina_de_cerca(true)


## El cuarto de la máquina: fondo como la 202 (violeta, gastado) y cada pieza animada aparte.
## Una computadora la maneja; al lado, un solo fantasma que trabaja por tres.
## con_nuna: Nuna entra por la puerta y mira la máquina desde adentro del cuarto.
func _mostrar_maquina_de_cerca(con_nuna := true) -> void:
	var capa := _plano_vacio()
	var cuarto := Node2D.new()
	cuarto.name = "Cuarto"
	capa.add_child(cuarto)
	if ResourceLoader.exists(RUTA_CUARTO_MAQUINA):
		var fondo := Sprite2D.new()
		fondo.centered = false
		fondo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fondo.texture = load(RUTA_CUARTO_MAQUINA)
		cuarto.add_child(fondo)
	_piezas.clear()
	_cintas.clear()
	var nombres := PIEZAS_MAQUINA.keys()
	nombres.sort_custom(func(a, b): return PIEZAS_MAQUINA[a][2] < PIEZAS_MAQUINA[b][2])
	for nombre in nombres:
		var d: Array = PIEZAS_MAQUINA[nombre]
		var ruta: String = DIR_PIEZAS % nombre
		if not ResourceLoader.exists(ruta):
			continue
		var frames := AsepriteCargador.crear_desde_tira(ruta, d[3], d[4], {"anda": [0, d[5] - 1]}, d[6])
		if frames == null:
			continue
		var pieza := AnimatedSprite2D.new()
		pieza.name = nombre
		pieza.sprite_frames = frames
		pieza.centered = false
		pieza.position = Vector2(d[0], d[1])
		pieza.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cuarto.add_child(pieza)
		pieza.play(&"anda")
		_piezas[nombre] = pieza
	# La puerta de entrada (la misma de las habitaciones), en la pared izquierda.
	var puerta := AnimatedSprite2D.new()
	puerta.name = "Puerta"
	puerta.centered = false
	puerta.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	puerta.sprite_frames = AsepriteCargador.crear_desde_tira(PuertaAnimada.RUTA_TIRA, PuertaAnimada.FRAME_ANCHO,
		PuertaAnimada.FRAME_ALTO, PuertaAnimada.ETIQUETAS, PuertaAnimada.FPS_BASE, PuertaAnimada.ANIMACIONES_SIN_LOOP)
	puerta.position = Vector2(4, 22)  # mismo lugar que la puerta de las habitaciones
	cuarto.add_child(puerta)
	if puerta.sprite_frames != null:
		puerta.play(&"abierta" if con_nuna else &"cerrada")
	_piezas["puerta"] = puerta
	# Frascos que entran por la cinta y velas que salen.
	# Los frascos caen del caño al principio de la cinta y viajan hasta la máquina.
	for i in FRASCOS.size():
		_cinta_loop(cuarto, FRASCOS[i], Vector2(38, 96), Vector2(118, 96), 9, 12, 1, i * 1.8, 5.4, 12.0)
	for i in 2:
		_cinta_loop(cuarto, "vela", Vector2(212, 102), Vector2(250, 102), 5, 10, 2, i * 1.4, 2.8)
	if con_nuna:
		_nuna_cuarto = _sprite_nuna()
		_nuna_cuarto.position = Vector2(4, 122)
		_nuna_cuarto.visible = false
		cuarto.add_child(_nuna_cuarto)
	await _cambiar_plano(capa)


## Un objeto que viaja por una cinta, se esconde al llegar y vuelve a empezar.
func _cinta_loop(cuarto: Node2D, nombre: String, desde: Vector2, hasta: Vector2, ancho: int, alto: int, cuadros: int, retraso: float, duracion: float, caida := 0.0) -> void:
	var ruta: String = DIR_PIEZAS % nombre
	if not ResourceLoader.exists(ruta):
		return
	var cosa := AnimatedSprite2D.new()
	cosa.sprite_frames = AsepriteCargador.crear_desde_tira(ruta, ancho, alto, {"anda": [0, cuadros - 1]}, 6.0)
	cosa.centered = false
	cosa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cosa.position = desde
	cosa.visible = false
	cuarto.add_child(cosa)
	cosa.play(&"anda")
	_piezas["viaje_%s_%d" % [nombre, cuarto.get_child_count()]] = cosa
	# El tween es del propio objeto: si el plano se cierra, se borra con él (sin errores).
	var arriba := desde - Vector2(0, caida)
	var tw := cosa.create_tween().set_loops()
	tw.tween_interval(retraso)
	tw.tween_callback(func(): cosa.position = arriba; cosa.visible = true)
	if caida > 0.0:
		tw.tween_property(cosa, "position", desde, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(t: float): cosa.position = desde.lerp(hasta, t).round(), 0.0, 1.0, duracion)
	tw.tween_callback(func(): cosa.visible = false)
	tw.tween_interval(maxf(0.1, 5.4 - retraso))
	_cintas.append(tw)


## Nuna entra por la puerta, la puerta se cierra y se para frente a la máquina.
func _entrar_al_cuarto() -> void:
	if not is_instance_valid(_nuna_cuarto):
		return
	_nuna_cuarto.visible = true
	_nuna_cuarto.flip_h = false
	if _nuna_cuarto.sprite_frames != null and _nuna_cuarto.sprite_frames.has_animation(&"flota_derecha"):
		_nuna_cuarto.play(&"flota_derecha")
	var tw := create_tween()
	tw.tween_property(_nuna_cuarto, "position", Vector2(84, 122), 1.6)
	await tw.finished
	if _nuna_cuarto.sprite_frames != null and _nuna_cuarto.sprite_frames.has_animation(&"flota_frente"):
		_nuna_cuarto.play(&"flota_frente")
	var puerta: AnimatedSprite2D = _piezas.get("puerta")
	if is_instance_valid(puerta) and puerta.sprite_frames != null:
		puerta.play(&"cierra")


## Nuna quiere tocar la máquina: cada pieza dice NO AUTORIZADO. Con un intento alcanza.
func _tocar_la_maquina() -> void:
	G.gui.ui.establecer_guia("Tocá la máquina.")
	_tocando_maquina = true
	_toques_maquina = 0
	G.unblock()
	await _maquina_tocada
	_tocando_maquina = false
	G.block()
	G.gui.ui.establecer_guia("")
	await _decir("Ni tocarla puedo. Pero ella sí me toca a mí: cada susto pasó por acá.")


func _pieza_maquina_en(punto: Vector2) -> String:
	var nombres: Array = PIEZAS_MAQUINA.keys()
	nombres.sort_custom(func(a, b): return PIEZAS_MAQUINA[a][2] > PIEZAS_MAQUINA[b][2])
	for nombre in nombres:
		if not _piezas.has(nombre):
			continue
		var pieza: AnimatedSprite2D = _piezas[nombre]
		var tex := pieza.sprite_frames.get_frame_texture(&"anda", pieza.frame)
		if tex == null:
			continue
		var local := Vector2i(punto - pieza.position)
		var img := tex.get_image()
		if Rect2i(Vector2i.ZERO, img.get_size()).has_point(local) and img.get_pixelv(local).a > 0.0:
			return nombre
	return ""


func _tocar_pieza(nombre: String) -> void:
	_ocupada_maquina = true
	G.block()
	var pieza: AnimatedSprite2D = _piezas[nombre]
	if is_instance_valid(_nuna_cuarto):
		var destino_x := clampf(pieza.position.x + PIEZAS_MAQUINA[nombre][3] / 2.0 - 12.0, 30.0, 270.0)
		_nuna_cuarto.flip_h = destino_x < _nuna_cuarto.position.x
		if _nuna_cuarto.sprite_frames.has_animation(&"flota_derecha"):
			_nuna_cuarto.play(&"flota_derecha")
		var tw := create_tween()
		tw.tween_property(_nuna_cuarto, "position:x", destino_x, absf(destino_x - _nuna_cuarto.position.x) / 50.0 + 0.1)
		await tw.finished
		_nuna_cuarto.flip_h = false
		_nuna_cuarto.play(&"flota_frente")
	if nombre == "fantasma":
		await _decir("¡Hola! …No me escucha. Está trabajando por tres.")
	else:
		var x0 := pieza.position.x
		var sacudida := create_tween()
		for dx in [1.0, -1.0, 1.0, -1.0, 0.0]:
			sacudida.tween_property(pieza, "position:x", x0 + dx, 0.06)
		await G.gui.ui.mostrar_certificacion("NO AUTORIZADO.", PIEZAS_MAQUINA[nombre][7])
		_toques_maquina += 1
	G.unblock()
	_ocupada_maquina = false
	if _toques_maquina > 0:
		_maquina_tocada.emit()


func _frenar_maquina(velocidad: float) -> void:
	for nombre in _piezas:
		var pieza: AnimatedSprite2D = _piezas[nombre]
		if not is_instance_valid(pieza) or nombre == "puerta":
			continue
		pieza.speed_scale = velocidad
		if velocidad <= 0.2:
			pieza.modulate = Color(0.8, 0.75, 0.85) if velocidad > 0.0 else Color(0.45, 0.4, 0.55)
	for tw in _cintas:
		if tw.is_valid():
			if velocidad <= 0.0:
				tw.pause()
			else:
				tw.set_speed_scale(velocidad)
	if is_instance_valid(_maquina):
		_maquina.speed_scale = velocidad


func _plano_vacio() -> CanvasLayer:
	var capa := CanvasLayer.new()
	capa.layer = 9  # como las tomas: debajo de la consola
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(320, 152)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(fondo)
	return capa


func _plano_fondo(ruta: String, desde_x: int) -> CanvasLayer:
	var capa := CanvasLayer.new()
	capa.layer = 9
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(ruta):
		var recorte := AtlasTexture.new()
		recorte.atlas = load(ruta)
		recorte.region = Rect2(desde_x, 0, 320, 152)
		sprite.texture = recorte
	capa.add_child(sprite)
	return capa


func _cerrar_plano() -> void:
	var vacio := CanvasLayer.new()
	await _cambiar_plano(vacio)
	vacio.queue_free()


## Corte con un fundido a negro en tres escalones.
func _cambiar_plano(nuevo: CanvasLayer) -> void:
	var negro := CanvasLayer.new()
	negro.layer = 10
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.size = Vector2(320, 152)
	rect.modulate.a = 0.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.add_child(rect)
	add_child(negro)
	await _fundir(rect, 1.0)
	if is_instance_valid(_plano):
		_plano.queue_free()
	_plano = nuevo
	add_child(_plano)
	await E.wait(0.2)
	await _fundir(rect, 0.0)
	negro.queue_free()


func _sprite_nuna() -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = SpriteJson.cargar(RUTA_NUNA_JSON, RUTA_NUNA_PNG, {}, [])
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"flota_frente"):
		sprite.play(&"flota_frente")
	return sprite


## Mueve a Nuna (o un sprite) cruzando el borde del cuadro, sin el límite de la pantalla.
func _cruzar(quien: Node2D, destino: Vector2) -> void:
	var sprite: AnimatedSprite2D = quien if quien is AnimatedSprite2D else quien.get_node_or_null("AnimatedSprite2D")
	if sprite != null and sprite.sprite_frames != null:
		sprite.flip_h = destino.x < quien.position.x
		if sprite.sprite_frames.has_animation(&"flota_derecha"):
			sprite.play(&"flota_derecha")
	var tw := create_tween()
	tw.tween_property(quien, "position", destino, absf(destino.x - quien.position.x) / 40.0)
	await tw.finished
	if quien == C.player:
		C.player.sync_buffered_position()
		C.player.volver_a_reposo_frontal()
	elif sprite != null and sprite.sprite_frames.has_animation(&"flota_frente"):
		sprite.flip_h = false
		sprite.play(&"flota_frente")


# ---------- Voces ----------

func _decir(texto: String) -> void:
	if not texto.is_empty():
		await C.player.say(texto)


func _din(texto: String) -> void:
	_timbre.play()
	await _decir("DIN: " + texto)


func _viejo(viejo: ViejoRecepcion, texto: String) -> void:
	viejo.hablar(true)
	await _decir("VIEJO: " + texto)
	viejo.hablar(false)


func _clonc() -> void:
	var sonido := AudioStreamPlayer.new()
	sonido.stream = Chip.wav(Chip.mezclar(
		Chip.nota(&"ruido", 300.0, 0.7, 0.3, 0.0, 0.25, 0.0, 0.0, 1.0),
		Chip.nota(&"triangulo", 70.0, 0.7, 0.35, 0.0, 0.3, 0.0, 0.0, 1.0)))
	sonido.volume_db = -6.0
	add_child(sonido)
	sonido.play()
	await E.wait(0.6)
	sonido.queue_free()


# ---------- Lo que pide la interfaz (acá no se toca nada) ----------

func seleccionar_objeto(_obj: ObjetoInteractivo) -> void:
	pass


func objeto_en(_punto: Vector2) -> ObjetoInteractivo:
	return null


func ejecutar_accion(_verbo: String) -> void:
	pass


func usar_objeto(_item: PopochiuInventoryItem, _objetivo: ObjetoInteractivo) -> void:
	pass


## La palanca vieja del mostrador: bronce, arriba o abajo. Dibujada con píxeles.
class Palanca extends Node2D:
	var abajo := false

	func bajar() -> void:
		abajo = true
		queue_redraw()

	func _draw() -> void:
		var oscuro := Color8(70, 46, 30)
		var bronce := Color8(196, 150, 72)
		var brillo := Color8(240, 206, 120)
		draw_rect(Rect2(-5, -1, 11, 4), Color.BLACK)
		draw_rect(Rect2(-4, 0, 9, 2), oscuro)
		draw_rect(Rect2(-3, 0, 7, 1), bronce)
		if abajo:
			draw_rect(Rect2(1, -3, 10, 3), Color.BLACK)
			draw_rect(Rect2(2, -2, 8, 1), bronce)
			draw_rect(Rect2(9, -5, 5, 5), Color.BLACK)
			draw_rect(Rect2(10, -4, 3, 3), brillo)
		else:
			draw_rect(Rect2(-1, -13, 3, 13), Color.BLACK)
			draw_rect(Rect2(0, -12, 1, 12), bronce)
			draw_rect(Rect2(-2, -18, 5, 5), Color.BLACK)
			draw_rect(Rect2(-1, -17, 3, 3), brillo)


## La decisión del final, bien grande: dos tarjetas lado a lado. Clic o teclas 1 y 2.
class EleccionFicha extends CanvasLayer:
	signal elegido(indice: int)

	const COLOR_FONDO := Color(0.03, 0.02, 0.06, 0.92)
	const COLOR_TITULO := Color8(251, 242, 54)
	const COLOR_TEXTO := Color8(203, 219, 252)
	const COLOR_GRIS := Color8(155, 173, 183)

	var opciones: Array = []
	var _listo := false

	func _ready() -> void:
		layer = 45
		var tema: Theme
		var orden := OrdenTrabajo.new()
		tema = orden._crear_tema()
		orden.free()
		var fondo := ColorRect.new()
		fondo.color = COLOR_FONDO
		fondo.size = Vector2(320, 152)
		fondo.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(fondo)
		var titulo := _label("TU FICHA - OBJETIVO PERSONAL", COLOR_TITULO, tema)
		titulo.position = Vector2(0, 10)
		var sub := _label("Elegí una de las dos:", COLOR_GRIS, tema)
		sub.position = Vector2(0, 26)
		for i in opciones.size():
			var datos: Array = opciones[i]
			var tarjeta := Button.new()
			tarjeta.theme = tema
			tarjeta.focus_mode = Control.FOCUS_NONE
			tarjeta.position = Vector2(10 + i * 154, 48)
			tarjeta.size = Vector2(146, 84)
			tarjeta.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tarjeta.pressed.connect(_responder.bind(i))
			add_child(tarjeta)
			var caja := VBoxContainer.new()
			caja.position = Vector2(6, 6)
			caja.size = Vector2(134, 72)
			caja.alignment = BoxContainer.ALIGNMENT_CENTER
			caja.add_theme_constant_override("separation", 2)
			caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tarjeta.add_child(caja)
			var numero := _label("(%d)" % (i + 1), COLOR_GRIS, tema, 134)
			caja.add_child(numero)
			var nombre := _label(datos[0], COLOR_TITULO, tema, 134)
			caja.add_child(nombre)
			for linea in datos.slice(1):
				caja.add_child(_label(linea, COLOR_TEXTO, tema, 134))
		if PreguntaSiNo.respuesta_automatica != null:
			_responder.call_deferred(int(PreguntaSiNo.respuesta_automatica))

	func _unhandled_key_input(event: InputEvent) -> void:
		var tecla := event as InputEventKey
		if tecla == null or not tecla.pressed or tecla.echo:
			return
		for i in opciones.size():
			if tecla.keycode == KEY_1 + i or tecla.keycode == KEY_KP_1 + i:
				_responder(i)

	func _responder(indice: int) -> void:
		if _listo:
			return
		_listo = true
		elegido.emit(indice)

	func _label(texto: String, color: Color, tema: Theme, ancho := 320.0) -> Label:
		var l := Label.new()
		l.text = texto
		l.theme = tema
		l.size = Vector2(ancho, 14)
		l.custom_minimum_size = Vector2(ancho, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", color)
		l.add_theme_constant_override("line_spacing", -4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ancho >= 320.0:
			add_child(l)
		return l
