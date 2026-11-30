extends PopochiuRoomData

var entrada_completada := false
## Sello 1: perturbar la cama y el espejo en vivo (quedan anotados en «perturbados»).
var sello_perturbar := false
## Sello 2: el aro de luz (Poseer). 0 = normal, 1 rosa, 2 ojo, 3 rojo.
var aro_forma := 0
var sello_aro := false
## Sello 3: el espejo (Aparecer + memoria). Al final Vale choca el placard (avalancha). Rondas acertadas (0 a 3).
var aparicion_desbloqueada := false
var espejo_ronda := 0
var sello_espejo := false
## (Versión vieja: el trípode giraba la cámara. Ya no se usa, queda para partidas guardadas.)
var camara_girada := false
var cajas_caidas := false
var sello_placard := false
## vivo, espejo, llora_rie, dormida, despierta
var vale_estado := "vivo"
var foto_subida := false
var flacozem_escondido := false
var mision_completada := false
## La recepción lo marca cuando Nuna «cae» de vuelta (para no repetirlo).
var cayo_en_recepcion := false
var perturbados: Array = []
