extends MissionTest
## Every job, on every day, by every way in: played from start to end by a bot
## through the real controls, with the crowd and the wardens there. One test is
## one combination, so `--shard=i/n` spreads them evenly.


func test_first_wash_front_0() -> void:
	await complete("first_wash", 0, "front")

func test_first_wash_front_1() -> void:
	await complete("first_wash", 1, "front")

func test_first_wash_front_2() -> void:
	await complete("first_wash", 2, "front")

func test_first_wash_hatch_0() -> void:
	await complete("first_wash", 0, "hatch")

func test_first_wash_hatch_1() -> void:
	await complete("first_wash", 1, "hatch")

func test_first_wash_hatch_2() -> void:
	await complete("first_wash", 2, "hatch")

func test_first_wash_porters_0() -> void:
	await complete("first_wash", 0, "porters")

func test_first_wash_porters_1() -> void:
	await complete("first_wash", 1, "porters")

func test_first_wash_porters_2() -> void:
	await complete("first_wash", 2, "porters")

func test_before_noon_crowd_0() -> void:
	await complete("before_noon", 0, "crowd")

func test_before_noon_crowd_1() -> void:
	await complete("before_noon", 1, "crowd")

func test_before_noon_crowd_2() -> void:
	await complete("before_noon", 2, "crowd")

func test_before_noon_over_0() -> void:
	await complete("before_noon", 0, "over")

func test_before_noon_over_1() -> void:
	await complete("before_noon", 1, "over")

func test_before_noon_over_2() -> void:
	await complete("before_noon", 2, "over")

func test_before_noon_cut_0() -> void:
	await complete("before_noon", 0, "cut")

func test_before_noon_cut_1() -> void:
	await complete("before_noon", 1, "cut")

func test_before_noon_cut_2() -> void:
	await complete("before_noon", 2, "cut")

func test_swinging_crane_dockhand_0() -> void:
	await complete("swinging_crane", 0, "dockhand")

func test_swinging_crane_dockhand_1() -> void:
	await complete("swinging_crane", 1, "dockhand")

func test_swinging_crane_dockhand_2() -> void:
	await complete("swinging_crane", 2, "dockhand")

func test_swinging_crane_rigging_0() -> void:
	await complete("swinging_crane", 0, "rigging")

func test_swinging_crane_rigging_1() -> void:
	await complete("swinging_crane", 1, "rigging")

func test_swinging_crane_rigging_2() -> void:
	await complete("swinging_crane", 2, "rigging")

func test_swinging_crane_loft_0() -> void:
	await complete("swinging_crane", 0, "loft")

func test_swinging_crane_loft_1() -> void:
	await complete("swinging_crane", 1, "loft")

func test_swinging_crane_loft_2() -> void:
	await complete("swinging_crane", 2, "loft")

func test_high_wind_gangplank_0() -> void:
	await complete("high_wind", 0, "gangplank")

func test_high_wind_gangplank_1() -> void:
	await complete("high_wind", 1, "gangplank")

func test_high_wind_gangplank_2() -> void:
	await complete("high_wind", 2, "gangplank")

func test_high_wind_masts_0() -> void:
	await complete("high_wind", 0, "masts")

func test_high_wind_masts_1() -> void:
	await complete("high_wind", 1, "masts")

func test_high_wind_masts_2() -> void:
	await complete("high_wind", 2, "masts")

func test_high_wind_traders_0() -> void:
	await complete("high_wind", 0, "traders")

func test_high_wind_traders_1() -> void:
	await complete("high_wind", 1, "traders")

func test_high_wind_traders_2() -> void:
	await complete("high_wind", 2, "traders")

func test_under_glass_door_0() -> void:
	await complete("under_glass", 0, "door")

func test_under_glass_door_1() -> void:
	await complete("under_glass", 1, "door")

func test_under_glass_door_2() -> void:
	await complete("under_glass", 2, "door")

func test_under_glass_ribs_0() -> void:
	await complete("under_glass", 0, "ribs")

func test_under_glass_ribs_1() -> void:
	await complete("under_glass", 1, "ribs")

func test_under_glass_ribs_2() -> void:
	await complete("under_glass", 2, "ribs")

func test_under_glass_back_0() -> void:
	await complete("under_glass", 0, "back")

func test_under_glass_back_1() -> void:
	await complete("under_glass", 1, "back")

func test_under_glass_back_2() -> void:
	await complete("under_glass", 2, "back")

func test_hidden_book_lane_0() -> void:
	await complete("hidden_book", 0, "lane")

func test_hidden_book_lane_1() -> void:
	await complete("hidden_book", 1, "lane")

func test_hidden_book_lane_2() -> void:
	await complete("hidden_book", 2, "lane")

func test_hidden_book_walls_0() -> void:
	await complete("hidden_book", 0, "walls")

func test_hidden_book_walls_1() -> void:
	await complete("hidden_book", 1, "walls")

func test_hidden_book_walls_2() -> void:
	await complete("hidden_book", 2, "walls")

func test_hidden_book_ridge_0() -> void:
	await complete("hidden_book", 0, "ridge")

func test_hidden_book_ridge_1() -> void:
	await complete("hidden_book", 1, "ridge")

func test_hidden_book_ridge_2() -> void:
	await complete("hidden_book", 2, "ridge")

func test_running_orange_messenger_0() -> void:
	await complete("running_orange", 0, "messenger")

func test_running_orange_messenger_1() -> void:
	await complete("running_orange", 1, "messenger")

func test_running_orange_messenger_2() -> void:
	await complete("running_orange", 2, "messenger")

func test_running_orange_banners_0() -> void:
	await complete("running_orange", 0, "banners")

func test_running_orange_banners_1() -> void:
	await complete("running_orange", 1, "banners")

func test_running_orange_banners_2() -> void:
	await complete("running_orange", 2, "banners")

func test_running_orange_clerk_0() -> void:
	await complete("running_orange", 0, "clerk")

func test_running_orange_clerk_1() -> void:
	await complete("running_orange", 1, "clerk")

func test_running_orange_clerk_2() -> void:
	await complete("running_orange", 2, "clerk")

func test_letter_writer_visitor_0() -> void:
	await complete("letter_writer", 0, "visitor")

func test_letter_writer_visitor_1() -> void:
	await complete("letter_writer", 1, "visitor")

func test_letter_writer_visitor_2() -> void:
	await complete("letter_writer", 2, "visitor")

func test_letter_writer_skylight_0() -> void:
	await complete("letter_writer", 0, "skylight")

func test_letter_writer_skylight_1() -> void:
	await complete("letter_writer", 1, "skylight")

func test_letter_writer_skylight_2() -> void:
	await complete("letter_writer", 2, "skylight")

func test_letter_writer_order_0() -> void:
	await complete("letter_writer", 0, "order")

func test_letter_writer_order_1() -> void:
	await complete("letter_writer", 1, "order")

func test_letter_writer_order_2() -> void:
	await complete("letter_writer", 2, "order")

func test_purple_room_purple_0() -> void:
	await complete("purple_room", 0, "purple")

func test_purple_room_purple_1() -> void:
	await complete("purple_room", 1, "purple")

func test_purple_room_purple_2() -> void:
	await complete("purple_room", 2, "purple")

func test_purple_room_balcony_0() -> void:
	await complete("purple_room", 0, "balcony")

func test_purple_room_balcony_1() -> void:
	await complete("purple_room", 1, "balcony")

func test_purple_room_balcony_2() -> void:
	await complete("purple_room", 2, "balcony")

func test_purple_room_loud_0() -> void:
	await complete("purple_room", 0, "loud")

func test_purple_room_loud_1() -> void:
	await complete("purple_room", 1, "loud")

func test_purple_room_loud_2() -> void:
	await complete("purple_room", 2, "loud")

func test_everyones_colours_crowd_0() -> void:
	await complete("everyones_colours", 0, "crowd")

func test_everyones_colours_crowd_1() -> void:
	await complete("everyones_colours", 1, "crowd")

func test_everyones_colours_crowd_2() -> void:
	await complete("everyones_colours", 2, "crowd")

func test_everyones_colours_roofs_0() -> void:
	await complete("everyones_colours", 0, "roofs")

func test_everyones_colours_roofs_1() -> void:
	await complete("everyones_colours", 1, "roofs")

func test_everyones_colours_roofs_2() -> void:
	await complete("everyones_colours", 2, "roofs")

func test_everyones_colours_stair_0() -> void:
	await complete("everyones_colours", 0, "stair")

func test_everyones_colours_stair_1() -> void:
	await complete("everyones_colours", 1, "stair")

func test_everyones_colours_stair_2() -> void:
	await complete("everyones_colours", 2, "stair")
