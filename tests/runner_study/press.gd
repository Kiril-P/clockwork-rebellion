extends SceneTree
## Build the clock room from the reference paintings and OboroPixel’s original cat.
## Run with godot --headless --script tests/runner_study/press.gd -- <artist-downloads>

const Layout := preload("res://game/clock_layout.gd")
const SOURCE := "res://tests/runner_study/sources/"
const GAME := "res://assets/art/"
const STUDY := "res://tests/runner_study/art/"
const SWATCHES := Layout.PALETTE
const CAT_PACK := "FreeCatCharacterAnimations.zip"
const CLEAR := Color(0, 0, 0, 0)
const ALPHA := 0.5


func _load_picture(filename: String) -> Image:
	var picture := Image.load_from_file(SOURCE.path_join(filename))
	if not picture or picture.is_empty():
		printerr("Missing image: ", filename)
		return null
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
	if not picture:
		return null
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
	if not sheet:
		return null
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


# Preserve material colours at the native scale and give each echo the same pose.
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


func _original_cat(downloads: String) -> Image:
	var zip := ZIPReader.new()
	var path := downloads.path_join(CAT_PACK)
	if zip.open(path) != OK:
		printerr("Cannot open the original download: ", path)
		return null
	var size := Layout.FRAME * Vector2i(Layout.COLUMNS, 4)
	var atlas := Image.create_empty(size.x, size.y * 2, false, Image.FORMAT_RGBA8)
	var files := {"1_Cat_Idle": 8, "2_Cat_Run": 10, "3_Cat_Jump": 4, "4_Cat_Fall": 4}
	var frame := 0
	for file in files:
		var sheet := "FreeCatCharacterAnimations/%s-Sheet.png" % file
		var strip := _zip_png(zip, sheet, Vector2i(files[file] * 32, 32))
		if not strip:
			return null
		for i in files[file]:
			var pose := strip.get_region(Rect2i(i * 32, 0, 32, 32))
			var origin := Vector2i(frame % Layout.COLUMNS, frame / Layout.COLUMNS) * Layout.FRAME
			var rect := Rect2i(Vector2i.ZERO, Layout.FRAME)
			atlas.blit_rect(_sprite(pose, false), rect, origin)
			atlas.blit_rect(_sprite(pose, true), rect, origin + Vector2i(0, size.y))
			frame += 1
	zip.close()
	return atlas


func _ink(painted: Image, point: Vector2i, index: int) -> void:
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if painted.get_pixelv(point + side).a == 0:
			painted.set_pixelv(point + side, SWATCHES[0])
	painted.set_pixelv(point, SWATCHES[index])


func _sprite(picture: Image, echo: bool) -> Image:
	var offset := Layout.FEET - Vector2i(16, 28)
	var painted := Image.create_empty(Layout.FRAME.x, Layout.FRAME.y, false, Image.FORMAT_RGBA8)
	var bounds := picture.get_used_rect()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var color := picture.get_pixel(x, y)
			if color.a < ALPHA:
				continue
			var index: int = CAT.get(color.to_html(false), -1)
			if index < 0:
				index = SWATCHES.find(_nearest(color))
			_ink(painted, Vector2i(x, y) + offset, ECHO[index] if echo else index)
	return painted


# The sheet has three banks, with 8 columns and 4 rows in each.
# Cells 26 and 27 hold the landing, cell 28 holds a blink.
func _costume(sheet: Image, bank: int) -> Image:
	var size := Layout.FRAME * Vector2i(Layout.COLUMNS, 4)
	var source := Rect2i(Vector2i(0, bank * size.y), size)
	var atlas := Image.create_empty(size.x, size.y * 2, false, Image.FORMAT_RGBA8)
	atlas.blit_rect(sheet, source, Vector2i.ZERO)
	for y in size.y:
		for x in size.x:
			var p := atlas.get_pixel(x, y)
			if p.a == 0:
				continue
			var index := SWATCHES.find(p)
			if index < 0:
				printerr("Unknown colour in costume ", bank, " at ", Vector2i(x, y))
				return null
			var echo: int = 0 if index == 0 else ECHO[index]
			atlas.set_pixel(x, y + size.y, SWATCHES[echo])
	return atlas


# Keep the outline and a glint of warm brass under the glass.
func _silhouette(collar: Image) -> Image:
	var size := Layout.FRAME * Vector2i(Layout.COLUMNS, 4)
	var shadow := collar.get_region(Rect2i(Vector2i.ZERO, size))
	for y in size.y:
		for x in size.x:
			var p := shadow.get_pixel(x, y)
			if p.a > 0:
				shadow.set_pixel(x, y, SWATCHES[3] if p == SWATCHES[10] else SWATCHES[1])
	return shadow


# The window icon uses the same idle drawing and brass dial as the first room.
func _emblem(dusk: Image, collar: Image) -> Image:
	var center := Vector2i(64, 64)
	var icon := dusk.get_region(Rect2i(Vector2i(Layout.AXLE) - center, center * 2))
	for y in icon.get_height():
		for x in icon.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_to(center) > 52.0:
				icon.set_pixel(x, y, CLEAR)
	var idle := collar.get_region(Rect2i(Vector2i.ZERO, Layout.FRAME))
	var cat := idle.get_region(idle.get_used_rect())
	var size := cat.get_size() * 3
	cat.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	icon.blend_rect(cat, Rect2i(Vector2i.ZERO, size), center - size / 2)
	icon.resize(512, 512, Image.INTERPOLATE_NEAREST)
	return icon


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply the directory with the artist ZIP after --")
		quit(1)
		return
	var cat := _original_cat(args[0])
	if not cat:
		quit(1)
		return
	var drawings := _load_picture("costumes.png")
	if not drawings or drawings.get_size() != Layout.FRAME * Vector2i(Layout.COLUMNS, 12):
		printerr("Expected three complete cat banks in costumes.png")
		quit(1)
		return
	var collar := _costume(drawings, 0)
	var dusk := _background("hall.png")
	if not collar or not dusk:
		quit(1)
		return
	var images := {
		GAME + "dusk.png": dusk,
		GAME + "emblem.png": _emblem(dusk, collar),
		STUDY + "belfry.png": _background("belfry.png"),
		GAME + "hardware.png": _parts(),
		STUDY + "cat.png": cat,
		GAME + "collar.png": collar,
		GAME + "winder.png": _silhouette(collar),
		STUDY + "watchmaker.png": _costume(drawings, 1),
		STUDY + "courier.png": _costume(drawings, 2),
	}
	for name in images:
		var picture: Image = images[name]
		if not picture:
			quit(1)
			return
		for y in picture.get_height():
			for x in picture.get_width():
				var p := picture.get_pixel(x, y)
				if p.a != 0 and (p.a != 1 or p not in SWATCHES):
					printerr(name, " has an unexpected ink or alpha at ", Vector2i(x, y))
					quit(1)
					return
	for name in images:
		var status: Error = images[name].save_png(name)
		if status != OK:
			printerr("Could not save ", name, ": ", error_string(status))
			quit(1)
			return
	print("OK: 16 inks, binary alpha, ", images.size(), " textures")
	quit()
