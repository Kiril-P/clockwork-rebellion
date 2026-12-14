class_name Wardrobe
extends RefCounted

const SHEET := preload("res://assets/art/wanderer.png")
const GOLD := {
	"2d4a96": "bf6515",
	"4f77d1": "ffb51c",
	"8fb4f0": "ffe67e",
	"7ff0ff": "fffbce",
	"3a2f45": "0c1020",
	"a06a3c": "b16a32",
}
const CYAN := {
	"1f1a2e": "88ffff",
	"251d30": "136488",
	"2d4a96": "18809c",
	"3a2f45": "092541",
	"4f77d1": "3dc6d2",
	"5e3a22": "16758e",
	"7ff0ff": "ffffff",
	"8fb4f0": "a9fff9",
	"a06a3c": "2fa6b6",
	"cc8a2c": "42cccc",
	"ffd25e": "fff9c9",
}

# Stitch a deeper cowl into the wanderer's hood. These are colour indices
# from the same sheet so the scarf, lining and eyes share both dyes.
const COWL := [
	".....iiii.....",
	"...iihhhhii...",
	"..ihhyyyyyhi..",
	".ihyyysyyyyhi.",
	".iyysyyiiiiii.",
	"iyyysyiffffffi",
	"iysyyiifEffEfi",
	"isyyysifEffEfi",
	".issyyifEffEfi",
	"..issssiiiiii.",
]
const THREAD := {"i": "1f1a2e", "h": "8fb4f0", "y": "4f77d1", "s": "2d4a96", "f": "3a2f45", "E": "7ff0ff"}

var gold: Texture2D
var cyan: Texture2D
var halo: Texture2D


func _init() -> void:
	gold = _dye(GOLD)
	cyan = _dye(CYAN)
	var bloom := GradientTexture2D.new()
	bloom.fill = GradientTexture2D.FILL_RADIAL
	bloom.fill_from = Vector2(0.5, 0.5)
	bloom.fill_to = Vector2(1.0, 0.5)
	bloom.width = 128
	bloom.height = 128
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	bloom.gradient = gradient
	halo = bloom


func _dye(palette: Dictionary) -> Texture2D:
	var atlas := SHEET.get_image()
	if atlas.is_compressed():
		atlas.decompress()
	atlas.convert(Image.FORMAT_RGBA8)
	# Keep the pack's walk and jump silhouettes, omitting the held prop.
	for f: int in [0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 20, 24]:
		var origin := Vector2i((f % 8) * 32, (f / 8) * 32)
		for y in 32:
			for x in 32:
				var p := origin + Vector2i(x, y)
				var color := atlas.get_pixelv(p)
				if color.a == 0:
					continue
				var cut := (x >= 17 and y < 19) if f < 14 else (x >= 17 and y < 10)
				var above_hood := (f == 20 and y < 6) or (f in [21, 24] and y < 3)
				if cut or above_hood or x >= 21:
					atlas.set_pixelv(p, Color.TRANSPARENT)
				elif palette.has(color.to_html(false)):
					atlas.set_pixelv(p, Color(palette[color.to_html(false)]))
		var bob := 1 if f in [2, 3, 9, 12] else 0
		var brow := 0 if f == 24 else (3 if f == 20 else 5 + bob)
		for y in COWL.size():
			for x in COWL[y].length():
				var stitch: String = COWL[y][x]
				if stitch == ".":
					continue
				var dye: String = THREAD[stitch]
				atlas.set_pixelv(origin + Vector2i(x + 5, y + brow), Color(palette.get(dye, dye)))
	return ImageTexture.create_from_image(atlas)
