# A QR code for a short line of text (the phone page's address beside the iPad): version 3 (29 x 29), error
# correction M, bytes, mask 0 - enough for 42 characters. Checked against third_party/qrcodegen (the launcher's).
extends RefCounted

const SIZE := 29
const DATA := 44      # data codewords
const ECC := 26       # error correction codewords


# The code as SIZE * SIZE bytes, rows from the top (1 = dark). Empty: the text is too long.
static func make(text: String) -> PackedByteArray:
	var bytes := text.to_utf8_buffer()
	if bytes.size() > 42: return PackedByteArray()
	# the bits: mode 0100, the count, the bytes, the end, then padding
	var bits := PackedByteArray()
	_put(bits, 4, 4)
	_put(bits, bytes.size(), 8)
	for b in bytes: _put(bits, b, 8)
	_put(bits, 0, mini(4, DATA * 8 - bits.size()))
	_put(bits, 0, (8 - bits.size() % 8) % 8)
	var pad := 0xEC
	while bits.size() < DATA * 8:
		_put(bits, pad, 8)
		pad ^= 0xEC ^ 0x11
	var words := PackedByteArray()
	for i in DATA:
		var v := 0
		for j in 8: v = v << 1 | bits[i * 8 + j]
		words.append(v)
	words.append_array(_reed_solomon(words))

	var m := PackedByteArray()
	var fixed := PackedByteArray()   # the modules that are not data
	m.resize(SIZE * SIZE)
	fixed.resize(SIZE * SIZE)
	for i in SIZE:                   # the timing rows
		_fix(m, fixed, 6, i, i % 2 == 0)
		_fix(m, fixed, i, 6, i % 2 == 0)
	for c in [Vector2i(3, 3), Vector2i(SIZE - 4, 3), Vector2i(3, SIZE - 4)]:   # the three finders
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = c.x + dx
				var y: int = c.y + dy
				if x < 0 or x >= SIZE or y < 0 or y >= SIZE: continue
				var d := maxi(absi(dx), absi(dy))
				_fix(m, fixed, x, y, d != 2 and d != 4)
	for dy in range(-2, 3):          # the alignment mark
		for dx in range(-2, 3):
			_fix(m, fixed, 22 + dx, 22 + dy, maxi(absi(dx), absi(dy)) != 1)
	# the format: M (00), mask 0
	var data := 0
	var rem := data
	for i in 10: rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	var f := (data << 10 | rem) ^ 0x5412
	for i in 6: _fix(m, fixed, 8, i, (f >> i) & 1 == 1)
	_fix(m, fixed, 8, 7, (f >> 6) & 1 == 1)
	_fix(m, fixed, 8, 8, (f >> 7) & 1 == 1)
	_fix(m, fixed, 7, 8, (f >> 8) & 1 == 1)
	for i in range(9, 15): _fix(m, fixed, 14 - i, 8, (f >> i) & 1 == 1)
	for i in 8: _fix(m, fixed, SIZE - 1 - i, 8, (f >> i) & 1 == 1)
	for i in range(8, 15): _fix(m, fixed, 8, SIZE - 15 + i, (f >> i) & 1 == 1)
	_fix(m, fixed, 8, SIZE - 8, true)
	# the codewords, zigzagging up and down from the right
	var n := 0
	var right := SIZE - 1
	while right >= 1:
		if right == 6: right = 5
		for vert in SIZE:
			for j in 2:
				var x := right - j
				var up := ((right + 1) & 2) == 0
				var y := SIZE - 1 - vert if up else vert
				if fixed[y * SIZE + x] == 0 and n < words.size() * 8:
					m[y * SIZE + x] = (words[n >> 3] >> (7 - (n & 7))) & 1
					n += 1
		right -= 2
	for y in SIZE:                   # mask 0
		for x in SIZE:
			if fixed[y * SIZE + x] == 0 and (x + y) % 2 == 0: m[y * SIZE + x] ^= 1
	return m


# The code as a picture: white, a quiet edge of `quiet` modules, `scale` pixels a module.
static func image(text: String, scale := 8, quiet := 3) -> Image:
	var m := make(text)
	if m.is_empty(): return null
	var side := (SIZE + quiet * 2) * scale
	var img := Image.create(side, side, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in SIZE:
		for x in SIZE:
			if m[y * SIZE + x] == 1:
				img.fill_rect(Rect2i((x + quiet) * scale, (y + quiet) * scale, scale, scale), Color.BLACK)
	return img


static func _put(bits: PackedByteArray, value: int, count: int) -> void:
	for i in range(count - 1, -1, -1): bits.append((value >> i) & 1)


static func _fix(m: PackedByteArray, fixed: PackedByteArray, x: int, y: int, dark: bool) -> void:
	m[y * SIZE + x] = 1 if dark else 0
	fixed[y * SIZE + x] = 1


static func _mul(x: int, y: int) -> int:   # in GF(2^8), the polynomial 0x11D
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		z ^= ((y >> i) & 1) * x
	return z


static func _reed_solomon(data: PackedByteArray) -> PackedByteArray:
	var gen := PackedByteArray()
	gen.resize(ECC)
	gen[ECC - 1] = 1
	var r := 1
	for i in ECC:
		for j in ECC:
			gen[j] = _mul(gen[j], r)
			if j + 1 < ECC: gen[j] ^= gen[j + 1]
		r = _mul(r, 2)
	var out := PackedByteArray()
	out.resize(ECC)
	for b in data:
		var factor := b ^ out[0]
		out.remove_at(0)
		out.append(0)
		for i in ECC: out[i] ^= _mul(gen[i], factor)
	return out
