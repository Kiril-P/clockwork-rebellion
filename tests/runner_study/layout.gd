extends RefCounted
## Pixel dimensions in the finished room. The two arch states share a pivot.
const PALETTE := [
	Color("0d0e21"), Color("15132d"), Color("28264c"), Color("424374"),
	Color("52618b"), Color("385e75"), Color("598591"), Color("86b99f"),
	Color("6d3748"), Color("b45b47"), Color("ef9046"), Color("fde18d"),
	Color("fff5c3"), Color("ff4351"), Color("1cc7cd"), Color("a6ffed"),
]
const SCREEN := Vector2i(320, 180)
const AXLE := Vector2(160, 64)
const HARDWARE := {
	"closed": Rect2i(0, 0, 33, 41),
	"open": Rect2i(34, 0, 33, 41),
	"wheel": Rect2i(68, 0, 39, 39),
	"stone": Rect2i(0, 42, 46, 16),
	"switch": Rect2i(48, 42, 20, 8),
	"ivy": Rect2i(108, 0, 19, 23),
}
const FRAME := Vector2i(40, 40)
const FEET := Vector2i(20, 37)
const COLUMNS := 8
