extends GutTest

func test_remove_more_than_value_clamps_to_zero():
	var bar := StatBar.new(100.0, 30.0)
	bar.remove(50.0)
	assert_eq(bar.value, 0.0)
	assert_true(bar.is_empty())

func test_add_past_max_clamps_to_max():
	var bar := StatBar.new(100.0, 90.0)
	bar.add(50.0)
	assert_eq(bar.value, 100.0)
	assert_true(bar.is_full())

func test_emptied_signal_fires_once():
	var bar := StatBar.new(100.0, 10.0)
	watch_signals(bar)
	bar.remove(20.0)
	bar.remove(20.0)
	assert_signal_emit_count(bar, "emptied", 1)

func test_negative_amounts_are_ignored():
	var bar := StatBar.new(100.0, 50.0)
	bar.add(-30.0)
	bar.remove(-30.0)
	assert_eq(bar.value, 50.0)
