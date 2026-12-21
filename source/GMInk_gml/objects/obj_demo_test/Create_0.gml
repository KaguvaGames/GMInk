/// Runs the self-test, a little in each frame, so that a browser doesn't think it hangs
passed = 0;
failed = 0;
lines = "";
stage = 0;
stage_name = "";
ended = false;
began = get_timer();
stages = [["values", t_values], ["game", t_game], ["functions", t_functions], ["lists", t_lists], ["flows", t_flows], ["saves", t_saves], ["mistakes", t_mistakes], ["broken", t_broken], ["odd", t_odd],
	["events", t_events], ["long", t_long], ["speed", t_speed]];
bench = undefined;      // the comparison with inkle's own runtime: see t_same_start
pass_number = 0;        // 0: goes on with the states that inkle's runtime saved, 1: with its own
exchange = undefined;
t_log($"GMInk {INK_VERSION}, GameMaker {GM_runtime_version}, os {os_type}, browser {os_browser}, compiled {code_is_compiled()}");
// a test that nobody watches must not wait at a message box
exception_unhandled_handler(function(_e) {
	show_debug_message("[GMInk autotest] FAIL unhandled: " + string(_e.longMessage));
	return 1;
});
