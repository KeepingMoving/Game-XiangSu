extends RefCounted

const Batch := preload("res://pawn/world/voxel_batch.gd")
const BASALT := Color("#485469")
const SHALE := Color("#677082")
const IVORY := Color("#e3cfa2")
const SAND := Color("#c2a980")
const COPPER := Color("#b97a43")
const GOLD := Color("#fac972")
const INK := Color("#273841")
const TEAL := Color("#47877c")
const RED := Color("#a34939")
const WOOD := Color("#714e3e")


static func pillar(a: Batch, foot: Vector3, height: float, broken: bool = false) -> void:
	a.box(foot + Vector3.UP * 0.15, Vector3(1.6, 0.3, 1.6), SAND)
	a.box(foot + Vector3.UP * 0.4, Vector3(1.28, 0.22, 1.28), IVORY)
	var rings := maxi(2, roundi(height / 0.7))
	var ring_height := (height - 0.5) / rings
	for i in rings:
		var w := lerpf(0.96, 0.78, float(i) / rings)
		var c := SAND.lerp(IVORY, 0.43 + 0.38 * float(i % 3) / 2.0)
		a.box(foot + Vector3.UP * (0.5 + (i + 0.5) * ring_height), Vector3(w, ring_height - 0.016, w), c)
	if broken:
		a.box(foot + Vector3(-0.18, height + 0.12, 0), Vector3(0.35, 0.26, 0.76), IVORY)
	else:
		a.box(foot + Vector3.UP * (height + 0.1), Vector3(1.1, 0.2, 1.1), SAND)
		a.box(foot + Vector3.UP * (height + 0.33), Vector3(1.48, 0.26, 1.48), IVORY)


static func cypress(a: Batch, foot: Vector3, size: float) -> void:
	a.box(foot + Vector3.UP * size * 0.45, Vector3(0.16, 0.9, 0.16) * size, WOOD)
	for i in 5:
		var width := [0.44, 0.58, 0.51, 0.34, 0.15]
		var green := [Color("#345853"), Color("#396859"), Color("#47785f"), Color("#608465"), Color("#889268")]
		var y := 0.39 + float(i) * 0.23
		a.box(foot + Vector3(0, size * y, 0), Vector3(float(width[i]), 0.28, float(width[i]) * 0.85) * size, green[i])


static func cyclops(a: Batch, foot: Vector3) -> void:
	# Front faces +Z; the amber pupil is the silhouette's single bright focal point.
	var skin := Color("#ac8265")
	var light_skin := Color("#c79b76")
	var cloak := Color("#536a65")
	var hair := Color("#463c3e")
	for side in [-1.0, 1.0]:
		var s := float(side)
		a.box(foot + Vector3(s * 1.25, 1.35, 0), Vector3(1.75, 2.7, 2.15), BASALT)
		a.box(foot + Vector3(s * 1.25, 0.44, 0.48), Vector3(1.95, 0.9, 2.65), INK)
	a.box(foot + Vector3(0, 3.65, 0), Vector3(5.3, 3.25, 3.3), cloak)
	a.box(foot + Vector3(0, 6.0, 0), Vector3(5.9, 3.0, 3.55), skin)
	a.box(foot + Vector3(0, 4.57, 0), Vector3(5.55, 0.44, 3.56), WOOD)
	a.box(foot + Vector3(0.45, 4.58, 1.85), Vector3(0.75, 0.38, 0.21), GOLD)
	for i in 6:
		a.box(foot + Vector3(-2.4 + i * 0.73, 6.92 - i * 0.40, 1.83), Vector3(0.93, 1.35, 0.33), cloak)
	for side in [-1, 1]:
		var s := float(side)
		a.box(foot + Vector3(s * 3.28, 6.18, 0.03), Vector3(1.55, 2.70, 2.1), light_skin)
		a.box(foot + Vector3(s * 3.68, 4.78, 0.50), Vector3(1.36, 1.52, 1.62), skin)
		a.box(foot + Vector3(s * 3.74, 4.03, 0.57), Vector3(1.42, 0.55, 1.65), COPPER)
		a.box(foot + Vector3(s * 3.79, 3.42, 0.73), Vector3(1.26, 1.02, 1.42), light_skin)
	a.box(foot + Vector3(0, 8.61, 0.1), Vector3(4.36, 3.30, 3.07), light_skin)
	a.box(foot + Vector3(0, 10.31, 0.16), Vector3(4.52, 0.76, 3.35), hair)
	for i in 5:
		a.box(foot + Vector3(-1.74 + i * 0.85, 10.7 + (i % 2) * .2, 0.3), Vector3(.92,.66,2.96), hair)
	a.box(foot + Vector3(0, 7.06, 1.41), Vector3(3.42, 1.12, 1.13), hair)
	a.box(foot + Vector3(0, 6.45, 1.46), Vector3(2.24, 0.53, 1.0), hair)
	a.box(foot + Vector3(0, 8.25, 1.90), Vector3(0.81,0.78,0.68), skin)
	a.box(foot + Vector3(0, 9.27, 1.71), Vector3(2.97, 1.02, 0.27), hair)
	a.box(foot + Vector3(0, 9.25, 1.88), Vector3(2.52, 0.73, 0.17), IVORY)
	a.box(foot + Vector3(0, 9.25, 2.00), Vector3(0.89, 0.75, 0.14), GOLD)
	a.box(foot + Vector3(0.06, 9.25, 2.10), Vector3(0.39, 0.61, 0.14), INK)
	a.box(foot + Vector3(-.22,9.46,2.19), Vector3(.22,.18,.07), Color("#fff9cd"))
	# Uneven brows, braided beard and a hammered cloak clasp read from the quay.
	for side in [-1,1]:
		var sign_x := float(side)
		a.box(foot+Vector3(sign_x*.59,9.81,1.84),Vector3(1.10,.24,.36),hair)
		a.box(foot+Vector3(sign_x*1.38,9.97,1.74),Vector3(.66,.28,.39),hair)
		a.box(foot+Vector3(sign_x*2.20,8.50,.55),Vector3(.48,.98,.76),skin)
		a.box(foot+Vector3(sign_x*1.43,7.73,1.76),Vector3(.51,.74,.49),hair)
	a.box(foot+Vector3(-2.28,7.95,.81),Vector3(.45,.46,.25),GOLD)
	for i in 4:
		a.box(foot+Vector3(-.83+i*.55,6.57-(i%2)*.16,1.95),Vector3(.40,.70,.25),Color("#62504a"))
	a.box(foot+Vector3(-1.90,7.06,1.98),Vector3(.80,.80,.26),COPPER)
	a.box(foot+Vector3(-1.90,7.06,2.18),Vector3(.46,.44,.16),GOLD)
	for i in 3:
		a.box(foot+Vector3(.17+i*.75,3.27,1.65),Vector3(.18,1.92,.15),Color("#647973"))
	a.box(foot + Vector3(4.0, 4.20, 1.48), Vector3(.48,8.4,.52), WOOD)
	a.box(foot + Vector3(4.75,8.48,1.48), Vector3(1.95,.50,.55), COPPER)
	a.box(foot + Vector3(5.45,8.02,1.48), Vector3(.52,.83,.54), COPPER)


static func brazier(a: Batch, p: Vector3) -> void:
	a.box(p + Vector3.UP * .56, Vector3(.30,1.12,.30), WOOD)
	a.box(p + Vector3.UP * 1.10, Vector3(.57,.20,.57), COPPER)
	a.box(p + Vector3.UP * 1.33, Vector3(.35,.40,.35), Color("#f4a44f"))
	a.box(p + Vector3(.04,1.57,0), Vector3(.17,.25,.17), Color("#ffe5a0"))


static func meadow_ram(a: Batch, p: Vector3, size: float) -> void:
	a.box(p + Vector3.UP * size * .64, Vector3(1.1,.63,.6) * size, IVORY)
	for i in [-1.0,1.0]:
		for j in [-1.0,1.0]:
			a.box(p + Vector3(float(i)*.33,.24,float(j)*.19)*size, Vector3(.14,.48,.14)*size, WOOD)
	a.box(p + Vector3(.59,.72,0)*size, Vector3(.32,.40,.43)*size, SHALE)
	a.box(p + Vector3(.70,.77,.22)*size, Vector3(.07,.07,.05)*size, INK)
	a.box(p + Vector3(.51,.91,.23)*size, Vector3(.25,.18,.15)*size, COPPER)


static func item(a: Batch, id: String) -> void:
	match id:
		"stamp":
			a.box(Vector3(0,.04,0),Vector3(.69,.18,.60),RED)
			a.box(Vector3(0,.18,0),Vector3(.74,.13,.66),GOLD)
			a.box(Vector3(0,.39,0),Vector3(.24,.32,.24),COPPER)
			a.box(Vector3(0,.63,0),Vector3(.51,.19,.35),GOLD)
		"bell":
			for i in 4:
				var w := .78 - i*.14
				a.box(Vector3(0,.12+i*.14,0),Vector3(w,.16,w), Color("#c9dcce").lightened(i*.04))
			a.box(Vector3(0,.73,0),Vector3(.1,.20,.12),COPPER)
			a.box(Vector3(0,-.03,0),Vector3(.18,.16,.18),GOLD)
		"name":
			a.box(Vector3.ZERO,Vector3(.92,.77,.20),COPPER)
			a.box(Vector3(0,0,.13),Vector3(.78,.61,.07),IVORY)
			for i in 3:
				a.box(Vector3(-.07,.15-.16*i,.18),Vector3(.48-.07*i,.05,.05),INK)
		"upgrade":
			a.box(Vector3.ZERO,Vector3(.86,.24,.67),TEAL)
			a.box(Vector3(0,.19,0),Vector3(.32,.17,.34),GOLD)
			a.box(Vector3(0,.39,0),Vector3(.48,.28,.46),Color("#aaf1d5"))
		"contract":
			a.box(Vector3(0,.32,0),Vector3(1.54,1.65,.36),BASALT)
			a.box(Vector3(0,.42,.22),Vector3(1.26,1.18,.10),TEAL)
			for i in 4:
				a.box(Vector3(-.08,.77-i*.24,.29),Vector3(.80-i*.10,.07,.08),GOLD)
			a.box(Vector3(0,1.22,0),Vector3(1.8,.20,.53),IVORY)
		"dock":
			a.box(Vector3(0,.15,0),Vector3(1.1,.28,.75),WOOD)
			a.box(Vector3(0,.32,0),Vector3(.78,.10,.55),IVORY)
			a.box(Vector3(-.18,.40,0),Vector3(.32,.08,.23),RED)
		"exit":
			a.box(Vector3(0,.17,0),Vector3(.74,.33,.64),TEAL)
			a.box(Vector3(0,.45,0),Vector3(.41,.27,.39),GOLD)
