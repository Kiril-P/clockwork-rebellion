class_name KitAssert
extends RefCounted
## Checks that a test can't fake.
##   KitAssert.on_screen(node) -> String   "" when the player can actually see it, else why not
##   KitAssert.Invariants                  always-on physics limits for bots (speed, teleport, bounds)


## "" if `node` is visible in the tree, not faded out (its own and every parent's alpha), not clipped away by a
## clip_contents parent, and its rect overlaps the camera's view. Otherwise a reason, for the failure message.
static func on_screen(node: CanvasItem, min_alpha := 0.05) -> String:
	if node == null or not node.is_inside_tree():
		return "not in the tree"
	if not node.is_visible_in_tree():
		return "hidden (it or a parent has visible = false)"
	var a := 1.0
	var n: Node = node
	while n:
		if n is CanvasItem:
			a *= n.modulate.a
			if n == node:
				a *= n.self_modulate.a
		elif n is CanvasLayer and not n.visible:
			return "its CanvasLayer is hidden"
		n = n.get_parent()
	if a < min_alpha:
		return "faded out (alpha %.2f)" % a
	var r := _screen_rect(node)
	var view := Rect2(Vector2.ZERO, node.get_viewport().get_visible_rect().size)
	if r.size == Vector2.ZERO:
		if not view.has_point(r.position):
			return "outside the view (at %s, view %s)" % [r.position, view.size]
	elif not view.intersects(r):
		return "outside the view (%s, view %s)" % [r, view.size]
	n = node.get_parent()
	while n:
		if n is Control and n.clip_contents:
			if not _screen_rect(n).intersects(r if r.size != Vector2.ZERO else Rect2(r.position, Vector2.ONE)):
				return "clipped away by %s" % n.name
		n = n.get_parent()
	return ""


## The node's rect in viewport (screen) pixels: Controls by their rect, sprites by get_rect, others a point.
static func _screen_rect(node: CanvasItem) -> Rect2:
	var xf := node.get_global_transform_with_canvas()
	var local := Rect2()
	if node is Control:
		local = Rect2(Vector2.ZERO, node.size)
	elif node.has_method("get_rect"):
		local = node.get_rect()
	return xf * local


## Physics limits every bot run obeys. Feed it the body each sim tick; read `violations` at the end.
## A legit warp (respawn, door, floor change) calls warped() first.
class Invariants:
	extends RefCounted
	var max_speed: float  # px per second
	var max_step: float  # px moved in one tick (catches teleports)
	var bounds: Rect2  # empty = no bounds check
	var violations: Array[String] = []
	var _last := {}  # key -> position
	var _warp := {}

	func _init(speed: float, step: float, area := Rect2()) -> void:
		max_speed = speed
		max_step = step
		bounds = area

	func warped(key: Variant) -> void:
		_warp[key] = true

	## One sim tick moved a body from `from` to `to`: judge only what the tick did (a test that sets a position
	## between ticks is not the bot cheating).
	func step(from: Vector2, to: Vector2, vel: Vector2, tick: int) -> void:
		if violations.size() >= 20:
			return
		if vel.length() > max_speed:
			violations.append("tick %d: speed %.0f px/s > %.0f" % [tick, vel.length(), max_speed])
		if from.distance_to(to) > max_step:
			violations.append("tick %d: one tick moved %.0f px (> %.0f) from %s to %s" % [
				tick, from.distance_to(to), max_step, from, to])
		if bounds.has_area() and not bounds.has_point(to):
			violations.append("tick %d: at %s, outside %s" % [tick, to, bounds])

	func observe(key: Variant, pos: Vector2, vel: Vector2, tick: int) -> void:
		if violations.size() >= 20:
			return
		if vel.length() > max_speed:
			violations.append("tick %d: speed %.0f px/s > %.0f" % [tick, vel.length(), max_speed])
		if _last.has(key) and not _warp.has(key) and pos.distance_to(_last[key]) > max_step:
			violations.append("tick %d: moved %.0f px in one tick (> %.0f) from %s to %s" % [
				tick, pos.distance_to(_last[key]), max_step, _last[key], pos])
		if bounds.has_area() and not bounds.has_point(pos):
			violations.append("tick %d: at %s, outside %s" % [tick, pos, bounds])
		_last[key] = pos
		_warp.erase(key)
