if (ended) exit;
if (stage < array_length(stages)) {
	stage_name = stages[stage][0];
	var _t = get_timer(), _f = failed, _p = passed;
	try { stages[stage][1](); }
	catch (_e) {
		failed++;
		t_log($"FAIL {stage_name}: {is_struct(_e) ? _e.longMessage : _e}");
	}
	t_log($"{failed == _f ? "ok  " : "BAD "} {stage_name}: {passed - _p} good, {failed - _f} bad, {round((get_timer() - _t) / 1000)} ms");
	stage++;
	exit;
}
if (pass_number < 2) {
	stage_name = "the same as inkle's runtime";
	if (bench == undefined) bench = t_same_start("test/conformance.txt", pass_number == 1);
	var _until = get_timer() + 30000;
	try { while (get_timer() < _until && !t_same_next(bench)) { } }
	catch (_e) {
		t_same_wrong(bench, is_struct(_e) ? _e.longMessage : string(_e));
		bench.at = t_same_skip(bench);
	}
	if (bench.at < bench.count) exit;
	t_log($"{bench.bad == 0 ? "ok  " : "BAD "} {pass_number == 0 ? "inkle's saves" : "own saves"}: {bench.stories} stories, {bench.commands} commands, {bench.good} lines the same, {bench.bad} not, {round(bench.time / 1000)} ms");
	passed += bench.good;
	failed += bench.bad;
	if (pass_number == 1) exchange = bench.out;
	else buffer_delete(bench.out);
	bench = undefined;
	pass_number++;
	exit;
}
ended = true;
t_log($"done pass={passed} fail={failed} in {round((get_timer() - began) / 1000000)} s");
t_log("RESULT=" + (failed == 0 ? "PASS" : "FAIL"));
if (os_browser != browser_not_a_browser) t_post("gmink_autotest_log.txt", lines);
else {
	buffer_save_ext(exchange, "gmink_autotest_saves.txt", 0, buffer_tell(exchange));    // for tools/reference: inkle's runtime goes on with these saves
	var _file = file_text_open_write("gmink_autotest_log.txt");
	file_text_write_string(_file, lines);
	file_text_close(_file);
	game_end(failed == 0 ? 0 : 1);
}
buffer_delete(exchange);
