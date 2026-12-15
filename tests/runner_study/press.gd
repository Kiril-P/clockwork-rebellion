extends SceneTree
## Build the clock room from two illustrations and untouched artist animation sheets.
## Run with godot --headless --script tests/runner_study/press.gd -- <artist-downloads>

const Layout := preload("res://tests/runner_study/layout.gd")
const SOURCE := "res://tests/runner_study/sources/"
const OUTPUT := "res://tests/runner_study/art/"
const SWATCHES := Layout.PALETTE
const ADVENTURER := "Adventurer-1.5.zip"
const CAT_PACK := "FreeCatCharacterAnimations.zip"
const CLEAR := Color(0, 0, 0, 0)
const ALPHA := 0.5
var downloads: String


func _load_picture(filename: String) -> Image:
	var picture := Image.load_from_file(SOURCE.path_join(filename))
	assert(picture and not picture.is_empty(), "Missing image: " + filename)
	picture.convert(Image.FORMAT_RGBA8)
	return picture


func _nearest(color: Color) -> Color:
	var target := Vector3i(color.r8, color.g8, color.b8)
	var result := Color.BLACK
	var best := 3 * 256 * 256
	for swatch in SWATCHES:
		var delta := Vector3i(swatch.r8, swatch.g8, swatch.b8) - target
		var distance := delta.length_squared()
		if distance < best:
			best = distance
			result = swatch
	return result


func _middle(channel: PackedByteArray) -> int:
	channel.sort()
	var half := channel.size() / 2
	return (channel[half] + channel[(channel.size() - 1) / 2]) / 2


# Ignore the perimeter of each square, where filtering blends neighbouring inks.
func _sample(picture: Image, center: Vector2, pitch: Vector2) -> Color:
	var a := Vector2i((center - pitch * 0.30).round())
	var b := Vector2i((center + pitch * 0.30).round())
	var r := PackedByteArray()
	var g := PackedByteArray()
	var blue := PackedByteArray()
	for y in range(a.y, b.y):
		for x in range(a.x, b.x):
			var color := picture.get_pixel(x, y)
			if color.a >= ALPHA:
				r.append(color.r8)
				g.append(color.g8)
				blue.append(color.b8)
	if r.size() * 2 < (b.x - a.x) * (b.y - a.y) or r.is_empty():
		return CLEAR
	return _nearest(Color8(_middle(r), _middle(g), _middle(blue)))


func _recover(picture: Image, rect: Rect2i, size: Vector2i) -> Image:
	var pitch := Vector2(rect.size) / Vector2(size)
	assert(pitch.x >= 2 and pitch.y >= 2, "Native sprites should be remapped directly")
	var result := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var center := Vector2(rect.position) + Vector2(x + 0.5, y + 0.5) * pitch
			result.set_pixel(x, y, _sample(picture, center, pitch))
	return result


# Collapse stray single pixels on the painted scenery, but preserve thin lines
# and deliberate lit windows. Never filter a moving sprite.
func _tidy(picture: Image) -> void:
	var source := picture.duplicate() as Image
	for y in range(1, source.get_height() - 1):
		for x in range(1, source.get_width() - 1):
			var at := Vector2i(x, y)
			var color := source.get_pixelv(at)
			if color in [SWATCHES[11], SWATCHES[12]]:
				continue
			var left := source.get_pixel(x - 1, y)
			var right := source.get_pixel(x + 1, y)
			var up := source.get_pixel(x, y - 1)
			var down := source.get_pixel(x, y + 1)
			if left == right and (up == left or down == left):
				picture.set_pixelv(at, left)
			elif up == down and (left == up or right == up):
				picture.set_pixelv(at, up)


func _background(filename: String) -> Image:
	var picture := _load_picture(filename)
	var board := _recover(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Layout.SCREEN)
	_tidy(board)
	# Replace the approximate painted marks with one common enamel dial.
	# Its chapter ring, hands and hub must all share precisely the same centre.
	for y in range(-44, 44):
		for x in range(-44, 44):
			var radius := Vector2(x + 0.5, y + 0.5).length()
			if radius >= 43.5:
				continue
			var ink := 2
			if radius > 42.5:
				ink = 9
			elif radius > 41:
				ink = 8
			elif radius > 40 or (radius < 29 and radius > 28):
				ink = 1
			elif radius < 40 and radius > 39:
				ink = 9
			elif radius < 28 and radius > 27:
				ink = 3
			board.set_pixelv(Vector2i(Layout.AXLE) + Vector2i(x, y), SWATCHES[ink])
	for i in 60:
		var ray := Vector2.UP.rotated(TAU * i / 60)
		if i % 5 == 0:
			# Test pixel centres against a brass diamond, including on diagonals.
			var center := Layout.AXLE + ray * 34
			var width := 2.5 if i % 15 == 0 else 1.8
			for y in range(-4, 5):
				for x in range(-4, 5):
					var at := Vector2i(center.floor()) + Vector2i(x, y)
					var delta := Vector2(at) + Vector2(0.5, 0.5) - center
					var cross := absf(delta.cross(ray))
					if absf(delta.dot(ray)) / 4.0 + cross / width < 1:
						board.set_pixelv(at, SWATCHES[11 if cross < 0.7 else 10])
		else:
			var mark := Vector2i((Layout.AXLE + ray * 37).floor())
			board.set_pixelv(mark, SWATCHES[9])
	return board


# The six parts have different apparent pixel sizes. Find the opaque extent of
# each island within its own gutter, then fit a separate X/Y grid to that part.
func _island(sheet: Image, slot: Vector2i) -> Rect2i:
	var cell := sheet.get_size() / Vector2i(3, 2)
	var corner := slot * cell
	var first := cell
	var last := -Vector2i.ONE
	for y in range(cell.y):
		for x in range(cell.x):
			if sheet.get_pixel(corner.x + x, corner.y + y).a < ALPHA:
				continue
			var at := Vector2i(x, y)
			first = first.min(at)
			last = last.max(at)
	assert(last.x >= first.x and last.y >= first.y, "Empty hardware slot")
	assert(first.x > 0 and first.y > 0 and last.x < cell.x - 1 and last.y < cell.y - 1, "Missing gutter")
	return Rect2i(corner + first, last - first + Vector2i.ONE)


func _parts() -> Image:
	var sheet := _load_picture("hardware.png")
	var result := Image.create_empty(128, 60, false, Image.FORMAT_RGBA8)
	var i := 0
	for part in Layout.HARDWARE:
		var target: Rect2i = Layout.HARDWARE[part]
		var rect := _island(sheet, Vector2i(i % 3, i / 3))
		var tile := _recover(sheet, rect, target.size)
		if part == "wheel":
			# Push the moving brass behind the playing plane.
			for y in tile.get_height():
				for x in tile.get_width():
					var index := SWATCHES.find(tile.get_pixel(x, y))
					if index in [9, 10, 11, 12]:
						tile.set_pixel(x, y, SWATCHES[8 if index < 10 else 9])
		result.blit_rect(tile, Rect2i(Vector2i.ZERO, target.size), target.position)
		print(part, "  ", rect, " -> ", target)
		i += 1
	# Source doors can differ by a few pixels. Use one jamb and replace only
	# the oak and lock. The opening is now identical in silhouette.
	var frame: Rect2i = Layout.HARDWARE.closed
	var opening: Rect2i = Layout.HARDWARE.open
	for y in frame.size.y:
		for x in frame.size.x:
			var at := Vector2i(x, y)
			var jamb := result.get_pixelv(frame.position + at)
			var light := result.get_pixelv(opening.position + at)
			if y >= 9 and y <= 36 and x >= 7 and x <= 25:
				var wood := jamb in [SWATCHES[8], SWATCHES[9], SWATCHES[10], SWATCHES[11]]
				if wood or light in [SWATCHES[11], SWATCHES[12]]:
					# Three bands of light pick out the stairs beyond the door.
					if y > 27 and (y - 28) % 3 == 0 and absi(x - 16) < (y - 22) / 2:
						jamb = SWATCHES[10]
					else:
						jamb = SWATCHES[11 if y > 26 else 12]
			result.set_pixelv(opening.position + at, jamb)
	return result


# Preserve the artist's material choices. Equal-value greys and reds serve
# different roles. A brightness filter would turn the scarf into the boots.
const COURIER := {
	"2d3835": 0, "3a4542": 2, "555459": 3, "595652": 2, "6b6970": 4,
	"847e87": 5, "85909f": 6, "9badb7": 7, "a5aeea": 7, "cbdbfc": 12,
	"61412b": 1, "704634": 8, "804d36": 8, "8f563b": 9, "8f5e47": 9,
	"9e6451": 9, "ab765e": 10, "c9957f": 10, "eec39a": 12, "d9a066": 11,
	"8f3232": 8, "ab4343": 13, "d95763": 10,
	"52401e": 1, "695b27": 8, "b39932": 10, "ebc659": 11,
}
const CAT := {
	"f9f5d2": 12, "f4b27a": 10, "521e23": 8, "e16169": 13, "231618": 0,
	"7b3781": 13, "5e2f6f": 8, "8f4349": 9, "584748": 2,
}
const ECHO := [5, 5, 6, 14, 14, 6, 14, 15, 5, 14, 14, 15, 15, 15, 14, 15]


func _zip_png(pack: ZIPReader, filename: String, expected: Vector2i) -> Image:
	var png := Image.new()
	var status := png.load_png_from_buffer(pack.read_file(filename))
	if status != OK or png.get_size() != expected:
		printerr("Missing or incompatible frame: ", filename)
		return null
	png.convert(Image.FORMAT_RGBA8)
	return png


func _frames(cat: bool) -> Array[Image]:
	var zip := ZIPReader.new()
	var path := downloads.path_join(CAT_PACK if cat else ADVENTURER)
	if zip.open(path) != OK:
		printerr("Cannot open the original download: ", path)
		return []
	var poses: Array[Image] = []
	if cat:
		var files := {"1_Cat_Idle": 8, "2_Cat_Run": 10, "3_Cat_Jump": 4, "4_Cat_Fall": 4}
		for file in files:
			var sheet := "FreeCatCharacterAnimations/%s-Sheet.png" % file
			var strip := _zip_png(zip, sheet, Vector2i(files[file] * 32, 32))
			if not strip:
				return []
			for i in files[file]:
				poses.append(strip.get_region(Rect2i(i * 32, 0, 32, 32)))
	else:
		var counts := {"idle": 4, "run": 6, "jump": 4, "fall": 2}
		for action in counts:
			for i in counts[action]:
				var file := "Individual Sprites/adventurer-%s-%02d.png" % [action, i]
				var pose := _zip_png(zip, file, Vector2i(50, 37))
				if not pose:
					return []
				poses.append(pose)
	zip.close()
	return poses

# Registration points on the apprentice's shoulder strap, in atlas pixels.
# The falling scarf passes in front of the key on the last two drawings.
const STRAP := [
	Vector2i(12, 13), Vector2i(12, 12), Vector2i(12, 12), Vector2i(12, 13),
	Vector2i(20, 15), Vector2i(21, 16), Vector2i(20, 18), Vector2i(18, 15),
	Vector2i(18, 16), Vector2i(21, 18), Vector2i(14, 17), Vector2i(14, 18),
	Vector2i(16, 13), Vector2i(16, 12), Vector2i(15, 15), Vector2i(15, 15),
]
const WINDING_KEY := [
	".....cc..",
	"....b00b.",
	"....b00a.",
	"....bbb..",
	".cbbba...",
	"b00baab..",
	"b00b.abba",
	".aa...aab",
	".......aa",
]


func _key(painted: Image, frame: int, echo: bool) -> void:
	var origin: Vector2i = STRAP[frame] - Vector2i(8, 8)
	for y in WINDING_KEY.size():
		for x in WINDING_KEY[y].length():
			var symbol: String = WINDING_KEY[y][x]
			if symbol == ".":
				continue
			var index := symbol.hex_to_int()
			var point := origin + Vector2i(x, y)
			_ink(painted, point, ECHO[index] if echo and index != 0 else index)


func _ink(painted: Image, point: Vector2i, index: int) -> void:
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if painted.get_pixelv(point + side).a == 0:
			painted.set_pixelv(point + side, SWATCHES[0])
	painted.set_pixelv(point, SWATCHES[index])


func _sprite(picture: Image, cat: bool, echo: bool, frame: int) -> Image:
	var native := Vector2i(16, 28) if cat else Vector2i(26, 36)
	var offset := Layout.FEET - native
	var materials := CAT if cat else COURIER
	var painted := Image.create_empty(Layout.FRAME.x, Layout.FRAME.y, false, Image.FORMAT_RGBA8)
	if not cat and frame >= 14:
		_key(painted, frame, echo)
	var bounds := picture.get_used_rect()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var color := picture.get_pixel(x, y)
			if color.a < ALPHA:
				continue
			var index: int = materials.get(color.to_html(false), -1)
			if index < 0:
				index = SWATCHES.find(_nearest(color))
			_ink(painted, Vector2i(x, y) + offset, ECHO[index] if echo else index)
	if not cat and frame < 14:
		_key(painted, frame, echo)
	return painted


func _cast(cat: bool) -> Image:
	var poses := _frames(cat)
	if poses.is_empty():
		return null
	var rows := ceili(float(poses.size()) / Layout.COLUMNS)
	var size := Layout.FRAME * Vector2i(Layout.COLUMNS, rows)
	var atlas := Image.create_empty(size.x, size.y * 2, false, Image.FORMAT_RGBA8)
	for i in poses.size():
		var at := Vector2i(i % Layout.COLUMNS, i / Layout.COLUMNS) * Layout.FRAME
		for echo in [false, true]:
			var tile := _sprite(poses[i], cat, echo, i)
			var box := tile.get_used_rect()
			assert(box.has_area() and box.end.x < Layout.FRAME.x and box.end.y < Layout.FRAME.y)
			var origin := at + Vector2i(0, size.y if echo else 0)
			atlas.blit_rect(tile, Rect2i(Vector2i.ZERO, Layout.FRAME), origin)
	print("Frames: ", poses.size(), " plus matching echoes")
	return atlas


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply the directory with the two artist ZIPs after --")
		quit(1)
		return
	downloads = args[0]
	var human := _cast(false)
	if not human:
		quit(1)
		return
	var cat := _cast(true)
	if not cat:
		quit(1)
		return
	var images := {
		"hall": _background("hall.png"),
		"belfry": _background("belfry.png"),
		"hardware": _parts(),
		"apprentice": human,
		"cat": cat,
	}
	for name in images:
		var picture: Image = images[name]
		for y in picture.get_height():
			for x in picture.get_width():
				var p := picture.get_pixel(x, y)
				if p.a != 0 and (p.a != 1 or p not in SWATCHES):
					printerr(name, " has an unexpected ink or alpha at ", Vector2i(x, y))
					quit(1)
					return
	for name in images:
		var status: Error = images[name].save_png(OUTPUT + name + ".png")
		if status != OK:
			printerr("Could not save ", name, ": ", error_string(status))
			quit(1)
			return
	print("OK: 16 inks, binary alpha, ", images.size(), " textures")
	quit()
