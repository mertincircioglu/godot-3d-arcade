class_name LevelData
extends RefCounted


static func get_level_count() -> int:
	return 3


static func get_level(level_index: int) -> Dictionary:
	var idx := clampi(level_index, 0, 2)
	match idx:
		0:
			return {
				"index": 0,
				"name": "Bölüm 1: Güneş Terası",
				"subtitle": "Temel Ayna & Savak Bulmacası",
				"duration": 90.0,
				"par_moves": 14,
				"star3_time": 30.0,
				"star2_time": 15.0,
				"sun_origin": Vector2(-7.0, -6.0),
				"sun_dir": Vector2(1.0, 0.0),
				"fountain_pos": Vector2(2.0, 1.0),
				"spirit_start": Vector2(-4.0, 2.0),
				"mirrors": [
					{"pos": Vector2(0.0, -6.0), "init_rot": 3, "solved_rot": 0},
					{"pos": Vector2(0.0, 5.0), "init_rot": 0, "solved_rot": 2},
					{"pos": Vector2(7.0, 5.0), "init_rot": 2, "solved_rot": 1},
					{"pos": Vector2(7.0, -4.0), "init_rot": 2, "solved_rot": 0},
				],
				"flowers": [
					{"pos": Vector2(0.0, -1.0), "req_color": "gold", "terminal": false},
					{"pos": Vector2(4.0, 5.0), "req_color": "gold", "terminal": false},
					{"pos": Vector2(4.0, -4.0), "req_color": "gold", "terminal": true},
				],
				"sluices": [
					{"pos": Vector2(1.0, -1.0), "axis": "x"},
					{"pos": Vector2(3.0, 3.0), "axis": "x"},
					{"pos": Vector2(4.0, -2.0), "axis": "z"},
				],
				"branches": [
					{
						"up": [[Vector2(2, 1), Vector2(2, -1)], [Vector2(2, -1), Vector2(1, -1)]],
						"down": [[Vector2(1, -1), Vector2(0, -1)]],
					},
					{
						"up": [[Vector2(2, 1), Vector2(2, 3)], [Vector2(2, 3), Vector2(3, 3)]],
						"down": [[Vector2(3, 3), Vector2(4, 3)], [Vector2(4, 3), Vector2(4, 5)]],
					},
					{
						"up": [[Vector2(2, 1), Vector2(4, 1)], [Vector2(4, 1), Vector2(4, -2)]],
						"down": [[Vector2(4, -2), Vector2(4, -4)]],
					},
				],
				"clouds": [],
				"prisms": [],
				"pickups": [
					{"pos": Vector2(-5.0, -2.0), "bonus_time": 15.0, "speed_boost": 8.0, "bonus_score": 50},
				],
			}
		1:
			return {
				"index": 1,
				"name": "Bölüm 2: Gölge Bulutu",
				"subtitle": "5 Ayna & Işını Kesen Hareketli Bulut",
				"duration": 105.0,
				"par_moves": 16,
				"star3_time": 32.0,
				"star2_time": 15.0,
				"sun_origin": Vector2(-7.0, -7.0),
				"sun_dir": Vector2(1.0, 0.0),
				"fountain_pos": Vector2(2.0, 2.0),
				"spirit_start": Vector2(-5.0, -2.0),
				"mirrors": [
					{"pos": Vector2(-1.0, -7.0), "init_rot": 2, "solved_rot": 0},
					{"pos": Vector2(-1.0, 6.0), "init_rot": 3, "solved_rot": 2},
					{"pos": Vector2(7.0, 6.0), "init_rot": 0, "solved_rot": 1},
					{"pos": Vector2(7.0, -1.0), "init_rot": 1, "solved_rot": 0},
					{"pos": Vector2(3.0, -1.0), "init_rot": 0, "solved_rot": 2},
				],
				"flowers": [
					{"pos": Vector2(-1.0, -2.0), "req_color": "gold", "terminal": false},
					{"pos": Vector2(3.0, 6.0), "req_color": "gold", "terminal": false},
					{"pos": Vector2(3.0, -6.0), "req_color": "gold", "terminal": true},
				],
				"sluices": [
					{"pos": Vector2(0.5, 0.0), "axis": "x"},
					{"pos": Vector2(2.5, 4.0), "axis": "x"},
					{"pos": Vector2(5.0, -3.0), "axis": "z"},
				],
				"branches": [
					{
						"up": [[Vector2(2, 2), Vector2(2, 0)], [Vector2(2, 0), Vector2(0.5, 0)]],
						"down": [[Vector2(0.5, 0), Vector2(-1, 0)], [Vector2(-1, 0), Vector2(-1, -2)]],
					},
					{
						"up": [[Vector2(2, 2), Vector2(2, 4)], [Vector2(2, 4), Vector2(2.5, 4)]],
						"down": [[Vector2(2.5, 4), Vector2(3, 4)], [Vector2(3, 4), Vector2(3, 6)]],
					},
					{
						"up": [[Vector2(2, 2), Vector2(5, 2)], [Vector2(5, 2), Vector2(5, -3)]],
						"down": [[Vector2(5, -3), Vector2(5, -6)], [Vector2(5, -6), Vector2(3, -6)]],
					},
				],
				"clouds": [
					{
						"start": Vector2(-4.8, 2.5),
						"end": Vector2(1.4, 2.5),
						"radius": 1.15,
						"speed": 0.65,
						"phase": 0.0,
					},
				],
				"prisms": [],
				"pickups": [
					{"pos": Vector2(-5.2, 4.2), "bonus_time": 15.0, "speed_boost": 8.0, "bonus_score": 50},
				],
			}
		_:
			return {
				"index": 2,
				"name": "Bölüm 3: Prizma Mabedi",
				"subtitle": "Renkli Prizma Filtreleri & 5 Ayna",
				"duration": 120.0,
				"par_moves": 18,
				"star3_time": 35.0,
				"star2_time": 18.0,
				"sun_origin": Vector2(-7.0, -7.0),
				"sun_dir": Vector2(1.0, 0.0),
				"fountain_pos": Vector2(1.0, 1.0),
				"spirit_start": Vector2(-5.5, -1.0),
				"mirrors": [
					{"pos": Vector2(-2.0, -7.0), "init_rot": 2, "solved_rot": 0},
					{"pos": Vector2(-2.0, 6.0), "init_rot": 1, "solved_rot": 2},
					{"pos": Vector2(7.0, 6.0), "init_rot": 3, "solved_rot": 1},
					{"pos": Vector2(7.0, -6.0), "init_rot": 1, "solved_rot": 0},
					{"pos": Vector2(3.0, -6.0), "init_rot": 2, "solved_rot": 3},
				],
				"flowers": [
					{"pos": Vector2(-2.0, -3.0), "req_color": "gold", "terminal": false},
					{"pos": Vector2(2.5, 6.0), "req_color": "cyan", "terminal": false},
					{"pos": Vector2(3.0, -2.0), "req_color": "magenta", "terminal": true},
				],
				"sluices": [
					{"pos": Vector2(-0.5, -3.0), "axis": "x"},
					{"pos": Vector2(1.0, 3.0), "axis": "z"},
					{"pos": Vector2(3.0, -0.2), "axis": "z"},
				],
				"branches": [
					{
						"up": [[Vector2(1, 1), Vector2(1, -3)], [Vector2(1, -3), Vector2(-0.5, -3)]],
						"down": [[Vector2(-0.5, -3), Vector2(-2, -3)]],
					},
					{
						"up": [[Vector2(1, 1), Vector2(1, 3)]],
						"down": [[Vector2(1, 3), Vector2(1, 4.5)], [Vector2(1, 4.5), Vector2(2.5, 4.5)], [Vector2(2.5, 4.5), Vector2(2.5, 6)]],
					},
					{
						"up": [[Vector2(1, 1), Vector2(3, 1)], [Vector2(3, 1), Vector2(3, -0.2)]],
						"down": [[Vector2(3, -0.2), Vector2(3, -2)]],
					},
				],
				"clouds": [],
				"prisms": [
					{"pos": Vector2(-2.0, 1.5), "out_color": "cyan", "axis": "z"},
					{"pos": Vector2(7.0, 0.8), "out_color": "magenta", "axis": "z"},
				],
				"pickups": [
					{"pos": Vector2(-5.5, 3.2), "bonus_time": 15.0, "speed_boost": 8.0, "bonus_score": 50},
					{"pos": Vector2(5.2, -3.5), "bonus_time": 15.0, "speed_boost": 8.0, "bonus_score": 50},
				],
			}
