extends SceneTree
## Dựng assets/world/tiles/village_tiles.tres từ ảnh tools/build_terrain_tiles.py ghép ra.
## Terrain set 0 (Match Corners and Sides): 0 Grass, 1 Cobble, 2 Sand. Nguồn: 0 đất, 1 nước (4 khung), 2 cỏ trơn,
## 3 cát trơn, 10 cỏ viền, 11 đá cuội viền, 12 cát bờ, 13 nước có mép (terrain 3, 4 khung). Sau đó tô bằng cọ Terrain trong editor.
##   Godot --headless --path . --script res://tools/build_village_tileset.gd

const DIR := "res://assets/world/tiles/"
const BITS := {
	"right_side": TileSet.CELL_NEIGHBOR_RIGHT_SIDE, "bottom_right_corner": TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
	"bottom_side": TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, "bottom_left_corner": TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	"left_side": TileSet.CELL_NEIGHBOR_LEFT_SIDE, "top_left_corner": TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	"top_side": TileSet.CELL_NEIGHBOR_TOP_SIDE, "top_right_corner": TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
}


func _init() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
	var names := ["Grass", "Cobble", "Sand", "Water"]
	var cols := [Color(0.39, 0.78, 0.30), Color(0.35, 0.41, 0.53), Color(0.89, 0.65, 0.45), Color(0.0, 0.6, 0.86)]
	for i in names.size():
		ts.add_terrain(0)
		ts.set_terrain_name(0, i, names[i])
		ts.set_terrain_color(0, i, cols[i])
	_plain(ts, 0, "dirt.png")
	var water := _plain(ts, 1, "water_anim.png")
	var wd := water
	wd.set_tile_animation_columns(Vector2i.ZERO, 4)
	wd.set_tile_animation_frames_count(Vector2i.ZERO, 4)
	for f in 4:
		wd.set_tile_animation_frame_duration(Vector2i.ZERO, f, 0.35)
	_plain(ts, 2, "grass.png")
	_plain(ts, 3, "sand.png")
	_blob(ts, 10, "grass_blob", 0)
	_blob(ts, 11, "cobble_blob", 1)
	_blob(ts, 12, "sand_shore_blob", 2)
	_blob(ts, 13, "water_blob", 3, 4)
	var err := ResourceSaver.save(ts, DIR + "village_tiles.tres")
	print("saved village_tiles.tres ", err)
	quit()


func _plain(ts: TileSet, id: int, file: String) -> TileSetAtlasSource:
	var src := TileSetAtlasSource.new()
	src.texture = load(DIR + file)
	src.texture_region_size = Vector2i(32, 32)
	src.create_tile(Vector2i.ZERO)
	ts.add_source(src, id)
	return src


func _blob(ts: TileSet, id: int, name: String, terrain: int, frames := 1) -> void:
	var src := TileSetAtlasSource.new()
	src.texture = load(DIR + name + ".png")
	src.texture_region_size = Vector2i(32, 32)
	ts.add_source(src, id)
	var meta: Array = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	for m in meta:
		var c := Vector2i(int(m.x), int(m.y))
		src.create_tile(c)
		if frames > 1:   # khung hoạt hình nằm ngang bên phải ô
			src.set_tile_animation_columns(c, frames)
			src.set_tile_animation_frames_count(c, frames)
			for f in frames:
				src.set_tile_animation_frame_duration(c, f, 0.35)
		var td := src.get_tile_data(c, 0)
		td.terrain_set = 0
		td.terrain = terrain
		for k in m.on:
			td.set_terrain_peering_bit(BITS[k], terrain)
		# ô ruột (đủ 8 hướng) hay gặp nhất: ưu tiên
		if m.on.size() == 8:
			td.probability = 1.0
