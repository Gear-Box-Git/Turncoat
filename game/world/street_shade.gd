class_name StreetShade
extends RefCounted
## How deep each place lies between the houses: a map the walls and the paving read
## to keep the sky's light out of narrow streets. Made from the houses themselves,
## so it is right for every layout and every day. shaders/city_common.gdshaderinc uses it.

const SPAN := 256.0 ## metres across, the square in the middle
const FINE := 512
const COARSE := 64 ## texels of four metres, about half a street
const OUT := 128
const LEVELS := 4 ## at the ground and above each of three storeys


static func texture(houses: Array) -> ImageTexture:
	var maps: Array[PackedByteArray] = []
	for i in LEVELS:
		var img := Image.create_empty(FINE, FINE, false, Image.FORMAT_L8)
		for b: Dictionary in houses:
			if CityBuilding.height(b) > i * CityBuilding.FH + 0.5:
				var r := CityGraph.rect_of(b)
				img.fill_rect(Rect2i(Vector2i(((r.position / SPAN + Vector2(0.5, 0.5)) * FINE).round()), Vector2i((r.size / SPAN * FINE).round())), Color.WHITE)
		while img.get_width() > COARSE:
			img.shrink_x2()
		img.resize(OUT, OUT, Image.INTERPOLATE_CUBIC)
		maps.append(img.get_data())
	var all := PackedByteArray()
	all.resize(OUT * OUT * LEVELS)
	for i in LEVELS:
		var m := maps[i]
		for k in OUT * OUT:
			all[k * LEVELS + i] = m[k]
	return ImageTexture.create_from_image(Image.create_from_data(OUT, OUT, false, Image.FORMAT_RGBA8, all))
