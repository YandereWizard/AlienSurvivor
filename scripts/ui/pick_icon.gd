class_name PickIcon
extends RefCounted
## Tiny navy-outline weapon glyphs for level-up cards. Cached ImageTextures.

const S := 64
const NAVY := Color("1A2433")
const CREAM := Color("F4E8D1")

static var _cache: Dictionary = {}


static func texture_for(id: StringName) -> Texture2D:
	var key := String(id)
	if _cache.has(key):
		return _cache[key]
	var img := _draw(id)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _draw(id: StringName) -> Image:
	var im := Image.create(S, S, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	match String(id):
		"zapper":
			_zapper(im)
		"grenade":
			_grenade(im)
		"disc":
			_disc(im)
		"probe":
			_probe(im)
		"cryo":
			_cryo(im)
		"goo":
			_goo(im)
		"probe_rain":
			_rain(im)
		"saucer":
			_saucer(im)
		"telekinesis":
			_tk(im)
		"heal":
			_heal(im)
		"crate":
			_crate(im)
		_:
			_crate(im)
	return im


static func _zapper(im: Image) -> void:
	var teal := Color("51BFB4")
	_rect(im, 14, 28, 38, 14, NAVY)
	_rect(im, 16, 30, 34, 10, teal)
	_rect(im, 20, 38, 12, 16, NAVY)
	_rect(im, 22, 40, 8, 12, teal)
	_disk(im, 22, 26, 10, NAVY)
	_disk(im, 22, 26, 7, Color("8CE8FF"))
	_px(im, 40, 34, Color("EF765E"))
	_px(im, 41, 34, Color("EF765E"))
	_px(im, 40, 35, Color("EF765E"))
	_px(im, 41, 35, Color("EF765E"))


static func _grenade(im: Image) -> void:
	var coral := Color("EF765E")
	_disk(im, 32, 38, 18, NAVY)
	_disk(im, 32, 38, 14, coral)
	_disk(im, 32, 18, 8, NAVY)
	_disk(im, 32, 18, 5, Color("F48FB1"))
	_rect(im, 30, 22, 5, 8, coral)


static func _disc(im: Image) -> void:
	var pink := Color("F48FB1")
	_disk(im, 32, 32, 20, NAVY)
	_disk(im, 32, 32, 16, pink)
	_disk(im, 32, 32, 6, Color("F4E8D1"))
	_disk(im, 24, 24, 4, Color(1, 1, 1, 0.55))


static func _probe(im: Image) -> void:
	var purple := Color("8879C4")
	_disk(im, 32, 30, 14, NAVY)
	_disk(im, 32, 30, 11, purple)
	_rect(im, 18, 40, 28, 8, NAVY)
	_rect(im, 20, 42, 24, 4, Color("C8A0FF"))
	_px(im, 32, 28, CREAM)
	_px(im, 31, 28, CREAM)
	_px(im, 33, 28, CREAM)


static func _cryo(im: Image) -> void:
	var ice := Color("8CE8FF")
	_rect(im, 28, 12, 8, 40, NAVY)
	_rect(im, 30, 14, 4, 36, ice)
	_rect(im, 16, 28, 32, 8, NAVY)
	_rect(im, 18, 30, 28, 4, ice)
	_rect(im, 20, 18, 24, 6, NAVY)
	_rect(im, 22, 20, 20, 2, ice)
	_disk(im, 32, 12, 5, NAVY)
	_disk(im, 32, 12, 3, CREAM)


static func _goo(im: Image) -> void:
	var green := Color("8EE046")
	_disk(im, 32, 36, 16, NAVY)
	_disk(im, 32, 36, 13, green)
	_disk(im, 24, 22, 8, NAVY)
	_disk(im, 24, 22, 6, green)
	_disk(im, 40, 24, 6, NAVY)
	_disk(im, 40, 24, 4, Color("C6F07A"))


static func _rain(im: Image) -> void:
	var cyan := Color("3EC8E8")
	_rect(im, 22, 18, 20, 14, NAVY)
	_rect(im, 24, 20, 16, 10, cyan)
	_rect(im, 30, 30, 4, 10, NAVY)
	_disk(im, 22, 44, 4, cyan)
	_disk(im, 32, 48, 4, cyan)
	_disk(im, 42, 44, 4, cyan)


static func _saucer(im: Image) -> void:
	var gold := Color("F3C75E")
	_disk(im, 32, 30, 10, NAVY)
	_disk(im, 32, 30, 7, Color("8CE8FF"))
	_rect(im, 10, 32, 44, 10, NAVY)
	_rect(im, 12, 34, 40, 6, gold)
	_rect(im, 20, 30, 24, 4, gold)


static func _tk(im: Image) -> void:
	var violet := Color("9B7AE8")
	_disk(im, 32, 32, 18, NAVY)
	_disk(im, 32, 32, 14, violet)
	_disk(im, 32, 32, 6, Color("C9A0FF"))
	_disk(im, 32, 32, 3, CREAM)


static func _heal(im: Image) -> void:
	_disk(im, 32, 28, 16, NAVY)
	_disk(im, 32, 28, 13, Color("8CE8FF"))
	_rect(im, 28, 24, 8, 20, Color("F3C75E"))
	_rect(im, 22, 30, 20, 8, Color("F3C75E"))


static func _crate(im: Image) -> void:
	var gold := Color("F3C75E")
	_rect(im, 14, 18, 36, 32, NAVY)
	_rect(im, 16, 20, 32, 28, gold)
	_rect(im, 14, 30, 36, 6, NAVY)
	_rect(im, 30, 18, 4, 32, NAVY)


static func _disk(im: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or y < 0 or x >= S or y >= S:
				continue
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				im.set_pixel(x, y, col)


static func _rect(im: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx < 0 or yy < 0 or xx >= S or yy >= S:
				continue
			im.set_pixel(xx, yy, col)


static func _px(im: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= S or y >= S:
		return
	im.set_pixel(x, y, col)
