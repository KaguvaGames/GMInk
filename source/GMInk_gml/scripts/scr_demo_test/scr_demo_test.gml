// The self-test. datafiles/test/conformance.txt holds what inkle's own runtime says to the same commands: tools/reference makes it.

function t_ok(_ok, _text) {
	with (obj_demo_test) {
		if (_ok) passed++;
		else {
			failed++;
			t_log("FAIL " + stage_name + ": " + _text);
		}
	}
	return _ok;
}

function t_is(_got, _want, _text) {
	var _ok = typeof(_got) == typeof(_want) || (is_numeric(_got) && is_numeric(_want));
	if (_ok) _ok = is_array(_want) ? array_equals(_got, _want) : _got == _want;
	return t_ok(_ok, $"{_text}: {string_replace_all(string(_got), "\n", "\\n")} instead of {string_replace_all(string(_want), "\n", "\\n")}");
}

function t_log(_text) {
	show_debug_message("[GMInk autotest] " + _text);
	with (obj_demo_test) lines += _text + "\n";
}

function t_post(_name, _body) {
	var _m = ds_map_create();
	_m[? "Content-Type"] = "text/plain";
	http_request("save?name=" + _name, "POST", _m, _body);
	ds_map_destroy(_m);
}

function t_read(_file) {
	var _b = buffer_load(_file), _text = buffer_read(_b, buffer_text);
	buffer_delete(_b);
	return string_split(_text, "\n");
}

// ------------------------------------------------------------------ the same as inkle's runtime

function t_escape(_t) {
	_t = string_replace_all(string_replace_all(_t, "\\", "\\\\"), "\n", "\\n");
	return string_replace_all(_t, "\r", "\\r");
}

/// As C# writes it
function t_value(_v) {
	if (_v == undefined) return "none";
	if (is_bool(_v)) return _v ? "True" : "False";
	if (is_real(_v)) return __ink_text(__ink_from_gml(_v));
	return t_escape(string(_v));
}

/// The commands and answers of a file, to be gone through piece by piece
function t_same_start(_file, _own) {
	var _r = { lines: t_read(_file), at: 0, count: 0, own: _own, out: buffer_create(65536, buffer_grow, 1), story: undefined, name: "", json: "", said: [], heard: 0,
		stories: 0, commands: 0, good: 0, bad: 0, time: 0 };
	_r.count = array_length(_r.lines);
	if (_r.lines[_r.count - 1] == "") _r.count--;
	return _r;
}

function t_same_wrong(_r, _text) {
	_r.bad++;
	if (_r.bad <= 60) t_log($"FAIL {_r.name} line {_r.at + 1}: {_text}");
}

/// The next line. True at the end
function t_same_next(_r) {
	if (_r.at >= _r.count) return true;
	var _line = _r.lines[_r.at], _t = get_timer();
	if (string_copy(_line, 1, 2) == "@ ") {
		t_same_rest(_r);
		_r.name = string_delete(_line, 1, 2);
		_r.at++;
		_r.json = _r.lines[_r.at];
		_r.stories++;
		buffer_write(_r.out, buffer_text, _line + "\n" + _r.json + "\n");
	} else if (string_char_at(_line, 1) == "=") {
		t_same_rest(_r);
		_r.commands++;
		_line = t_same_do(_r, _line);
		buffer_write(_r.out, buffer_text, _line + "\n");
	} else {
		buffer_write(_r.out, buffer_text, _line + "\n");
		if (_r.heard < array_length(_r.said) && _r.said[_r.heard] == _line) _r.good++;
		else t_same_wrong(_r, $"\n   inkle {_line}\n   GMInk {_r.heard < array_length(_r.said) ? _r.said[_r.heard] : "(nothing)"}");
		_r.heard++;
	}
	_r.at++;
	_r.time += get_timer() - _t;
	if (_r.at >= _r.count) t_same_rest(_r);
	return _r.at >= _r.count;
}

/// After an error that nothing caught: on to the next story
function t_same_skip(_r) {
	_r.said = [];
	_r.heard = 0;
	var i;
	for (i = _r.at + 1; i < _r.count; i++) if (string_copy(_r.lines[i], 1, 2) == "@ ") break;
	return i;
}

function t_same_rest(_r) {
	for (var i = _r.heard; i < array_length(_r.said); i++) t_same_wrong(_r, "one line more: " + _r.said[i]);
	_r.said = [];
	_r.heard = 0;
}

function t_same_do(_r, _line) {
	var _c = string_char_at(_line, 2), _a = string_delete(_line, 1, 3), _s = _r.story, i, k, _v, _p;
	switch (_c) {
		case "W":
			_p = string_split(_a, " ");
			_s = ink_load_string(_r.json);
			_r.story = _s;
			if (_s == undefined) {
				t_same_wrong(_r, "not loaded: " + ink_load_error());
				_r.story = ink_load_string("{\"inkVersion\":21,\"root\":[[\"done\",null],\"done\",null],\"listDefs\":{}}");
				return _line;
			}
			ink_on(_s, INK_ON_ERROR, method({ r: _r }, function(_message, _warning) { array_push(r.said, (_warning ? "W " : "E ") + t_escape(_message)); }));
			ink_allow_fallbacks(_s, true);
			_v = ink_externals(_s);
			for (i = 0; i < array_length(_v); i++) {
				if (ink_has_function(_s, _v[i])) continue;
				ink_bind(_s, _v[i], method({ r: _r, called: _v[i] }, function() {
					var _t = "F " + called + "(", k;
					for (k = 0; k < argument_count; k++) _t += (k > 0 ? "," : "") + t_value(argument[k]);
					array_push(r.said, _t + ")");
					return (argument_count > 0 && is_string(argument[0])) ? "<" + argument[0] + ">" : argument_count;
				}), _p[1] == "1");
			}
			ink_set_seed(_s, real(_p[0]));
			ink_observe(_s, ink_variables(_s), method({ r: _r }, function(_name, _value) { array_push(r.said, "O " + _name + " " + t_value(_value)); }));
			break;
		case "C":
			_v = "T " + t_escape(ink_continue(_s));
			array_push(_r.said, _v);
			_v = ink_tags(_s);
			for (i = 0; i < array_length(_v); i++) array_push(_r.said, "# " + t_escape(_v[i]));
			break;
		case "?":
			array_push(_r.said, ink_can_continue(_s) ? "? more" : "? stop");
			_v = ink_choices(_s);
			for (i = 0; i < array_length(_v); i++) {
				array_push(_r.said, $"? {_v[i].index} {t_escape(_v[i].text)}");
				for (k = 0; k < array_length(_v[i].tags); k++) array_push(_r.said, "? # " + t_escape(_v[i].tags[k]));
			}
			break;
		case "P": ink_choose(_s, real(_a)); break;
		case "G":
			_v = string_split(_a, " ");
			_p = [];
			for (i = 1; i < array_length(_v); i++) array_push(_p, real(_v[i]));
			ink_goto(_s, _v[0], _p);
			break;
		case "F":
			_v = "R " + t_value(ink_call(_s, _a));
			array_push(_r.said, _v);
			array_push(_r.said, "T " + t_escape(ink_call_text(_s)));
			break;
		case "V":
			_v = ink_variables(_s);
			for (i = 0; i < array_length(_v); i++) array_push(_r.said, "V " + _v[i] + " " + t_value(ink_get(_s, _v[i])));
			array_push(_r.said, $"V turn {ink_turn(_s)}");
			_v = ink_knots(_s);
			for (i = 0; i < array_length(_v); i++) if (ink_visits(_s, _v[i]) > 0) array_push(_r.said, $"V at {_v[i]} {ink_visits(_s, _v[i])}");
			break;
		case "S":
			_v = ink_save(_s);
			ink_restore(_s, _r.own ? _v : _a);
			return "=S " + _v;
	}
	return _line;
}

// ------------------------------------------------------------------ what a game does

/// The small stories of these tests, compiled: datafiles/test/small.txt, made from tools/reference/small
function t_story(_name) {
	static _all = undefined;
	if (_all == undefined) {
		_all = {};
		var _l = t_read("test/small.txt"), i;
		for (i = 0; i + 1 < array_length(_l); i += 2) _all[$ "$" + string_delete(_l[i], 1, 2)] = _l[i + 1];
	}
	var _s = ink_load_string(_all[$ "$" + _name]);
	t_ok(_s != undefined, "story " + _name + ": " + ink_load_error());
	ink_set_seed(_s, 1);
	return _s;
}

/// From here on errors are expected: they are only kept
function t_quiet(_s) {
	ink_on(_s, INK_ON_ERROR, function(_m, _w) { });
	return _s;
}

function t_error(_s, _part, _text) {
	var _e = ink_errors(_s);
	t_ok(array_length(_e) > 0 && (_part == "" || string_pos(_part, _e[array_length(_e) - 1]) > 0), $"{_text}: the errors are {_e} instead of {_part}");
	ink_clear_errors(_s);
}

function t_values() {
	var _s = t_story("variables");
	t_is(ink_continue_all(_s), "5\n", "first");
	t_is(ink_get(_s, "x"), 5, "get");
	t_is(ink_type(_s, "x"), "int", "type");
	ink_set(_s, "x", 10);
	ink_choose(_s, 0);
	t_is(ink_continue_all(_s), "10\n", "a whole number");
	ink_set(_s, "x", 8.5);
	ink_choose(_s, 0);
	t_is(ink_continue_all(_s), "8.5\n", "a fraction");
	t_is(ink_type(_s, "x"), "float", "type of a fraction");
	ink_set(_s, "x", "a string");
	ink_choose(_s, 0);
	t_is(ink_continue_all(_s), "a string\n", "text");
	t_is(ink_get(_s, "x"), "a string", "get text");
	t_is(ink_get(_s, "z"), undefined, "no such variable");
	t_is(ink_type(_s, "z"), "", "type of no such variable");
	t_ok(ink_is_over(_s), "over");
	t_is(array_length(ink_errors(_s)), 0, "no errors");
	_s = t_story("division");
	t_is(ink_get(_s, "f"), 2, "a float variable");
	t_is(ink_type(_s, "f"), "float", "its type");
	ink_set(_s, "f", 4);
	ink_set(_s, "n", 7);
	t_is(ink_type(_s, "f"), "float", "a whole number in a float variable");
	t_is(ink_continue(_s), "3 1.75 true\n", "7 / 2, 7 / 4.0");
	ink_goto(_s, "again");
	ink_set(_s, "n", ink_float(7));
	ink_set(_s, "f", ink_int(4.9));
	t_is(ink_continue(_s), "3.5 1.75 true\n", "ink_float and ink_int");
	t_is(ink_type(_s, "f"), "int", "ink_int");
	ink_set(_s, "b", false);
	t_is(ink_type(_s, "b"), "bool", "a bool");
	t_ok(is_bool(ink_get(_s, "b")) && !ink_get(_s, "b"), "a bool back");
	t_is(ink_type(_s, "to"), "target", "a divert target");
	t_is(ink_get(_s, "to"), "again", "a divert target as text");
	ink_set(_s, "to", ink_target("there"));
	ink_goto(_s, "go");
	t_is(ink_continue(_s), "There.\n", "a new target");
	ink_set(_s, "n", 3000000000);
	t_is(ink_type(_s, "n"), "float", "too big for an int");
	t_is(ink_variables(_s), ["n", "f", "b", "to"], "all variables");
	ink_set(_s, "n", int64(12));
	t_is(ink_get(_s, "n"), 12, "an int64");
}

function t_game() {
	var _s = t_story("tour"), _seen = [], _all;
	t_is(ink_global_tags(_s), ["title: Tour", "author: Kaguva Games"], "tags of the story");
	t_is(ink_tags_at(_s, "garden"), ["place: garden"], "tags of a knot");
	t_is(ink_tags_at(_s, "garden.pond"), ["wet"], "tags of a stitch");
	t_is(ink_knots(_s), ["garden", "cellar", "add", "shout"], "knots");
	t_is(ink_stitches(_s, "garden"), ["pond"], "stitches");
	t_is(ink_stitches(_s, "nowhere"), [], "stitches of nothing");
	ink_observe(_s, ["gold", "name"], method({ seen: _seen }, function(_name, _value) { array_push(seen, $"{_name}={_value}"); }));
	t_ok(ink_can_continue(_s), "can continue");
	t_ok(!ink_is_over(_s), "not over");
	t_is(ink_continue(_s), "Welcome, Ada.\n", "the first line");
	t_is(ink_tags(_s), ["title: Tour", "author: Kaguva Games", "voice: guide"], "tags of the line");
	t_is(ink_text(_s), "Welcome, Ada.\n", "the line again");
	t_is(ink_choice_count(_s), 0, "no choices in the middle");
	t_is(ink_continue(_s), "You have 3 gold.\n", "the second line");
	t_is(ink_turn(_s), -1, "turn");
	_all = ink_choices(_s);
	t_is(array_length(_all), 2, "two choices");
	t_is(_all[1].text, "Garden", "text of a choice");
	t_is(_all[1].tags, ["key: g"], "tags of a choice");
	t_is(_all[1].index, 1, "place of a choice");
	ink_set(_s, "gold", 8);
	t_is(_seen, ["gold=8"], "observed at once");
	t_ok(ink_choose(_s, 1), "choose");
	t_is(ink_turn(_s), 0, "turn after a choice");
	t_is(ink_continue(_s), "Garden\n", "the choice as text");
	t_is(ink_continue(_s), "Roses. 8 gold, then 9.\n", "in the garden");
	t_is(_seen, ["gold=8", "gold=9"], "observed after the line");
	t_is(ink_visits(_s, "garden"), 1, "visits");
	t_is(ink_visits(_s, "cellar"), 0, "visits of nothing");
	ink_unobserve(_s, undefined, "gold");
	ink_set(_s, "gold", 1);
	ink_set(_s, "name", "Bo");
	t_is(_seen, ["gold=8", "gold=9", "name=Bo"], "one observer less");
	ink_unobserve(_s);
	ink_set(_s, "name", "Cy");
	t_is(array_length(_seen), 3, "no observers");
	t_ok(ink_goto(_s, "garden.pond"), "goto a stitch");
	t_is(ink_continue_all(_s), "Fish.\n", "at the stitch");
	t_ok(ink_goto(_s, "cellar", [2, "bats"]), "goto with arguments");
	t_is(ink_continue_all(_s), "2 bats.\n", "arguments");
	t_ok(ink_has_path(_s, "garden.pond") && ink_has_path(_s, "garden") && !ink_has_path(_s, "garden.lake") && !ink_has_path(_s, "") && !ink_has_path(_s, undefined), "ink_has_path");
	ink_reset(_s);
	t_is(ink_get(_s, "gold"), 3, "reset");
	t_is(ink_continue(_s), "Welcome, Ada.\n", "from the start");
	// two stories at the same time
	var _a = t_story("tour"), _b = t_story("tour"), _two;
	ink_set(_a, "name", "Uno");
	ink_set(_b, "name", "Due");
	_two = ink_continue(_a);
	_two += ink_continue(_b);
	t_is(_two, "Welcome, Uno.\nWelcome, Due.\n", "two stories");
	// a line in pieces
	var _n = 0;
	_s = t_story("long");
	while (!ink_continue_timed(_s, 0.2) && _n < 100000) _n++;
	t_is(ink_text(_s), "Total 4950 after 2000.\n", "a line in pieces");
	t_ok(_n > 0, $"in more than one piece ({_n})");
	_s = t_quiet(t_story("long"));
	ink_continue_timed(_s, 0.01);
	t_is(ink_save(_s), "", "no saving in the middle");
	t_error(_s, "in the middle", "saving in the middle");
	t_is(ink_goto(_s, "after"), false, "no jump in the middle");
	ink_clear_errors(_s);
	t_is(ink_continue(_s), "Total 4950 after 2000.\n", "the rest at once");
}

function t_multiply(_a, _b) { return _a * _b; }

function t_functions() {
	var _s = t_story("evaluate");
	t_is(ink_call(_s, "func1"), 5, "a function");
	t_is(ink_call_text(_s), "This is a function\n", "its text");
	t_is(ink_continue(_s), "One\n", "the story didn't move");
	t_is(ink_call(_s, "func2"), undefined, "no value");
	t_is(ink_call_text(_s), "This is a function without a return value\n", "text without value");
	t_is(ink_continue(_s), "Two\n", "the story goes on");
	t_is(ink_call(_s, "add", [1, 2]), 3, "arguments");
	t_is(ink_call_text(_s), "x = 1, y = 2\n", "text with arguments");
	t_is(ink_call(_s, "add", ["a", 2.5]), "a2.5", "text and a fraction");
	t_is(ink_call(_s, "target"), "somewhere.here", "a divert target");
	t_is(ink_continue(_s), "Three\n", "to the end");
	t_ok(ink_has_function(_s, "add") && !ink_has_function(_s, "sub"), "ink_has_function");
	_s = t_story("bindings");
	var _got = [];
	t_is(ink_externals(_s), ["message", "multiply", "times", "nothing"], "externals");
	ink_bind(_s, "message", method({ got: _got }, function(_t) { array_push(got, "MESSAGE: " + _t); }));
	ink_bind(_s, "multiply", function(_a, _b) { return _a * _b; }, true);
	ink_bind(_s, "times", function(_n, _t) { return string_repeat(_t, _n); }, true);
	ink_bind(_s, "nothing", function() { }, true);
	t_is(ink_continue(_s), "15\n", "multiply");
	t_is(ink_continue(_s), "knock knock knock\n", "times");
	t_is(_got, ["MESSAGE: hello world"], "message");
	t_is(ink_continue(_s), "[]\n", "nothing");
	// game -> ink -> game -> ink
	_s = t_story("backandforth");
	ink_bind(_s, "gameInc", method({ s: _s }, function(_n) { return ink_call(s, "inkInc", [_n + 1]); }));
	t_is(ink_call(_s, "topExternal", [5]), 7, "back and forth");
	t_is(ink_call_text(_s), "In top external\n", "text of back and forth");
	// when functions may run early
	_s = t_story("ahead");
	var _c = { n: 0 };
	ink_bind(_s, "myAction", method(_c, function() { n++; }), true);
	ink_continue_all(_s);
	t_is(_c.n, 2, "called ahead and again");
	_c.n = 0;
	ink_reset(_s);
	t_ok(ink_unbind(_s, "myAction"), "unbind");
	ink_bind(_s, "myAction", method(_c, function() { n++; }));
	t_is(ink_continue(_s), "One\n", "stops before the call");
	t_is(_c.n, 0, "not called yet");
	ink_continue_all(_s);
	t_is(_c.n, 1, "called once");
	// script functions and built-in ones
	_s = t_story("bindings");
	ink_bind(_s, "message", string_length);
	ink_bind(_s, "multiply", t_multiply, true);
	ink_bind(_s, "times", function(_n, _t) { return string_repeat(_t, _n); }, true);
	ink_bind(_s, "nothing", function() { }, true);
	t_is(ink_continue(_s), "15\n", "a script function");
}

function t_lists() {
	var _s = t_story("lists"), _l, _m;
	t_is(ink_continue(_s), "a, x, c\n", "text of a list");
	_l = ink_get(_s, "t");
	t_ok(ink_is_list(_l) && !ink_is_list(5) && !ink_is_list({}) && !ink_is_list(undefined), "ink_is_list");
	t_is(string(_l), "a, x, c", "as text");
	t_is(ink_list_count(_l), 3, "count");
	t_ok(ink_list_has(_l, "a") && ink_list_has(_l, "l2.x") && !ink_list_has(_l, "b"), "has");
	t_is(ink_list_max(_l).name, "c", "max");
	t_is(ink_list_min(_l).value, 1, "min");
	t_is(ink_list_items(_l)[1].origin, "l2", "items");
	t_ok(ink_list_add(_s, _l, "z"), "add");
	t_is(string(ink_get(_s, "t")), "a, x, c", "the story's own list didn't change");
	ink_set(_s, "t", _l);
	ink_list_remove(_l, "a");
	ink_goto(_s, "show");
	t_is(ink_continue(_s), "a, x, c, z\n", "changed in the story");
	t_is(string(_l), "x, c, z", "remove");
	t_ok(!ink_list_remove(_l, "a"), "remove twice");
	_m = ink_list(_s, ["b", "l2.y", "z"]);
	t_is(string(_m), "b, y, z", "a new list");
	t_is(string(ink_list_union(_l, _m)), "x, b, y, c, z", "union");
	t_is(string(ink_list_intersect(_l, _m)), "z", "intersect");
	t_is(string(ink_list_without(_l, _m)), "x, c", "without");
	t_is(string(ink_list_invert(ink_list(_s, "b"))), "a, c", "invert");
	t_is(string(ink_list_whole(_s, "l2")), "x, y, z", "whole");
	t_ok(ink_list_equals(ink_list(_s, ["x", "a"]), ink_list(_s, ["a", "x"])), "equals");
	t_is(ink_list_definitions(_s), ["l1", "l2"], "definitions");
	ink_set(_s, "t", ink_list(_s));
	ink_goto(_s, "show");
	t_is(ink_continue(_s), "\n", "an empty list");
	t_is(ink_list_min(ink_list(_s)), undefined, "min of nothing");
	_l = ink_list(_s, "l1.b");
	ink_list_remove(_l, "b");
	t_is(string(ink_list_invert(_l)), "a, b, c", "an emptied list knows where it came from");
	t_is(ink_call(_s, "count", [ink_list(_s, ["a", "b"])]), 2, "a list as argument");
	t_quiet(_s);
	t_is(ink_list_add(_s, _l, "nope"), false, "no such item");
	t_error(_s, "nope", "no such item");
	t_is(ink_list_count(ink_list_whole(_s, "l9")), 0, "no such list");
	t_error(_s, "l9", "no such list");
}

function t_flows() {
	var _s = t_story("flows"), _saved;
	t_is(ink_continue(_s), "Default line 1\n", "default");
	t_is(ink_flow(_s), "", "name of the first flow");
	ink_switch_flow(_s, "Blue Flow");
	ink_goto(_s, "blue");
	t_is(ink_continue(_s), "Hello I'm blue\n", "blue");
	ink_switch_flow(_s, "Red Flow");
	ink_goto(_s, "red");
	t_is(ink_continue(_s), "Hello I'm red\n", "red");
	ink_switch_flow(_s, "Blue Flow");
	t_is(ink_text(_s), "Hello I'm blue\n", "blue is still there");
	t_is(ink_choices(_s)[0].text, "Thread 1 blue choice", "blue's choices");
	ink_switch_flow(_s, "Red Flow");
	t_is(ink_choices(_s)[0].text, "Thread 1 red choice", "red's choices");
	t_is(ink_flows(_s), ["Blue Flow", "Red Flow"], "flows");
	_saved = ink_save(_s);
	ink_choose(_s, 0);
	t_is(ink_continue_all(_s), "Thread 1 red choice\nAfter thread 1 choice (red)\n", "red 1");
	ink_reset(_s);
	t_ok(ink_restore(_s, _saved), "restore flows");
	t_is(ink_flow(_s), "Red Flow", "the same flow");
	ink_choose(_s, 1);
	t_is(ink_continue_all(_s), "Thread 2 red choice\nAfter thread 2 choice (red)\n", "red 2");
	ink_restore(_s, _saved);
	ink_switch_flow(_s, "Blue Flow");
	ink_choose(_s, 0);
	t_is(ink_continue_all(_s), "Thread 1 blue choice\nAfter thread 1 choice (blue)\n", "blue 1");
	ink_restore(_s, _saved);
	ink_switch_flow(_s, "Blue Flow");
	ink_choose(_s, 1);
	t_is(ink_continue_all(_s), "Thread 2 blue choice\nAfter thread 2 choice (blue)\n", "blue 2");
	t_ok(ink_remove_flow(_s, "Blue Flow"), "remove");
	t_is(ink_continue(_s), "Default line 2\n", "back in the first flow");
	t_quiet(_s);
	t_ok(!ink_remove_flow(_s, "Green Flow"), "no such flow");
	t_error(_s, "Green", "no such flow");
	t_ok(!ink_remove_flow(_s, "DEFAULT_FLOW"), "not the first one");
}

function t_saves() {
	var _s = t_story("forking"), _saved, _n = t_story("forking"), i;
	ink_continue(_s);
	_saved = ink_save(_s);
	t_ok(ink_restore(_n, _saved), "restore in a new story");
	ink_choose(_n, 0);
	t_is(ink_continue_all(_n), "A choice\nValue of local var is: 1\n", "the choice kept its thread");
	t_is(array_length(ink_warnings(_n)), 0, "no warnings");
	t_is(ink_save(_s), _saved, "saving changes nothing");
	ink_restore(_n, _saved);
	t_is(ink_save(_n), _saved, "the same save again");
	_s = t_story("lists");
	ink_continue_all(_s);
	_n = t_story("lists");
	ink_restore(_n, ink_save(_s));
	ink_goto(_n, "elsewhere");
	t_is(ink_continue_all(_n), "a, x, c, z\n", "a list in a save");
	// bad saves change nothing
	_s = t_quiet(t_story("tour"));
	ink_continue(_s);
	_saved = ink_save(_s);
	var _bad = ["", "hello", "{}", "[]", "null", "{\"inkSaveVersion\":7}", "{\"inkSaveVersion\":10}", "{\"inkSaveVersion\":10,\"flows\":{}}", string_copy(_saved, 1, 200),
		string_replace(_saved, "\"visitCounts\"", "\"visits\""), string_replace(_saved, "\"threads\":[", "\"threads\":[5,"), string_replace(_saved, "\"flows\":{", "\"flows\":{\"x\":3,"),
		string_replace(_saved, "\"turnIdx\":", "\"turnIdx\":\"a\",\"b\":"), "{\"inkSaveVersion\":" + string_repeat("[", 5000)];
	for (i = 0; i < array_length(_bad); i++) {
		t_ok(!ink_restore(_s, _bad[i]), $"a bad save ({i})");
		t_ok(array_length(ink_errors(_s)) > 0, $"an error for a bad save ({i})");
		ink_clear_errors(_s);
		t_is(ink_save(_s), _saved, $"nothing changed ({i})");
	}
	t_ok(!ink_restore(_s, undefined), "no save");
	// a save of another story
	_n = t_quiet(t_story("lists"));
	ink_restore(_n, _saved);
	ink_continue_all(_n);
	ink_reset(_n);
	t_is(ink_continue(_n), "a, x, c\n", "a save of another story doesn't stop the game");
	// numbers and special letters
	var _odd = "quote \" back \\ line\nnew\ttab ü 日 🎲";
	_s = t_story("variables");
	ink_set(_s, "x", _odd);
	_n = t_story("variables");
	ink_restore(_n, ink_save(_s));
	t_is(ink_get(_n, "x"), _odd, "special letters");
	ink_set(_s, "x", ink_float(3));
	ink_restore(_n, ink_save(_s));
	t_is(ink_type(_n, "x"), "float", "a whole float stays a float");
	ink_set(_s, "x", 0.1);
	ink_restore(_n, ink_save(_s));
	t_ok(string_pos("\"x\":0.1", ink_save(_n)) > 0, "a fraction");
}

function t_mistakes() {
	var _s = t_quiet(t_story("tour")), _t;
	t_is(ink_choose(_s, 0), false, "choose too early");
	t_error(_s, "out of range", "choose too early");
	ink_continue_all(_s);
	t_is(ink_continue(_s), "", "continue without more");
	t_error(_s, "Can't continue", "continue without more");
	t_is(ink_choose(_s, 9), false, "no such choice");
	t_is(ink_choose(_s, -1), false, "a choice below 0");
	t_is(ink_choose(_s, undefined), false, "undefined as a choice");
	t_is(ink_choose(_s, "0"), false, "text as a choice");
	ink_clear_errors(_s);
	t_is(ink_choice_count(_s), 2, "the choices are still there");
	t_is(ink_set(_s, "silver", 1), false, "no such variable");
	t_error(_s, "silver", "no such variable");
	t_is(ink_set(_s, "gold", {}), false, "a struct as value");
	t_error(_s, "Invalid value", "a struct as value");
	t_is(ink_set(_s, "gold", undefined), false, "undefined as value");
	t_is(ink_set(_s, "gold", [1]), false, "an array as value");
	ink_clear_errors(_s);
	t_is(ink_observe(_s, "silver", function() { }), false, "observe nothing");
	t_error(_s, "silver", "observe nothing");
	t_is(ink_goto(_s, "attic"), false, "goto nowhere");
	t_error(_s, "attic", "goto nowhere");
	t_is(ink_goto(_s, 5), false, "goto a number");
	t_is(ink_call(_s, "attic"), undefined, "call nothing");
	ink_clear_errors(_s);
	t_is(ink_tags_at(_s, "attic"), [], "tags of nothing");
	t_is(ink_unbind(_s, "nope"), false, "unbind nothing");
	ink_clear_errors(_s);
	t_is(ink_choice_count(_s), 2, "still there after all this");
	t_ok(ink_goto(_s, "cellar"), "goto without its arguments");
	ink_continue_all(_s);
	t_error(_s, "", "too few arguments");
	ink_reset(_s);
	t_is(ink_continue(_s), "Welcome, Ada.\n", "reset after errors");
	// externals that nobody gave
	_s = t_quiet(t_story("bindings"));
	t_is(ink_continue(_s), "", "no functions");
	t_error(_s, "Missing function binding for externals: 'message', 'multiply', 'times', 'nothing'", "missing functions");
	ink_continue(_s);
	t_error(_s, "has not been bound", "a call without its function");
	_s = t_quiet(t_story("bindings"));
	ink_bind(_s, "message", function() { return {}; });
	t_is(ink_bind(_s, "message", function() { }), false, "bound twice");
	ink_continue_all(_s);
	ink_clear_errors(_s);
	ink_reset(_s);
	ink_continue(_s);
	t_error(_s, "returned", "a struct as result");
	// a mistake in the game's own function goes to GameMaker, and the story still works
	_s = t_story("ahead");
	ink_bind(_s, "myAction", function() { throw "mine"; });
	ink_continue(_s);
	_t = "";
	try { ink_continue(_s); } catch (_e) { _t = _e; }
	t_is(_t, "mine", "the game's own error");
	ink_reset(_s);
	ink_unbind(_s, "myAction");
	ink_bind(_s, "myAction", function() { });
	t_is(ink_continue_all(_s), "One\nTwo\n", "after the game's own error");
	// errors in the story
	_s = t_quiet(t_story("division"));
	ink_set(_s, "f", ink_int(0));
	ink_continue(_s);
	t_error(_s, "zero", "division by zero");
	_s = t_quiet(t_story("endless"));
	ink_continue(_s);
	t_error(_s, "INK_STEP_LIMIT", "an endless loop");
}

function t_broken() {
	var _good = "{\"inkVersion\":21,\"root\":[[\"^Hi\",\"\\n\",\"done\",null],\"done\",null],\"listDefs\":{}}", i, _s, _n, _step;
	_s = ink_load_string(_good);
	t_is(ink_continue(_s), "Hi\n", "the smallest story");
	_s = ink_load_string(chr(65279) + _good);
	t_ok(_s != undefined, "with a byte order mark");
	var _bad = ["", " ", "x", "{", "[]", "{}", "null", "5", "{\"inkVersion\":21}", "{\"root\":[]}", "{\"inkVersion\":17,\"root\":[\"done\",null],\"listDefs\":{}}",
		"{\"inkVersion\":99,\"root\":[\"done\",null],\"listDefs\":{}}", "{\"inkVersion\":21,\"root\":5,\"listDefs\":{}}", "{\"inkVersion\":21,\"root\":[[\"what\",null],null],\"listDefs\":{}}",
		"{\"inkVersion\":21,\"root\":[{\"odd\":1},null],\"listDefs\":{}}", "VAR x = 5\nHello"];
	for (i = 0; i < array_length(_bad); i++) {
		_s = ink_load_string(_bad[i]);
		t_ok(_s == undefined && ink_load_error() != "", $"broken story {i} is refused");
	}
	t_is(ink_load("no_such_file.json"), undefined, "no such file");
	t_ok(string_pos("no_such_file", ink_load_error()) > 0, "its error");
	// cut off anywhere, and with letters changed: never a crash, never a hang
	var _l = t_read("test/small.txt"), _text = "", _ran = 0, _refused = 0, _tries = 0;
	for (i = 0; i < array_length(_l); i++) if (_l[i] == "@ tour") _text = _l[i + 1];
	_n = string_length(_text);
	for (i = 1; i < _n; i += 37) {
		_tries++;
		if (ink_load_string(string_copy(_text, 1, i)) == undefined) _refused++;
	}
	t_is(_refused, _tries, "every cut story is refused");
	random_set_seed(3);
	global.__ink_step_limit = 3000;    // some of them go round in circles
	var _chars = "{}[]\",:^0-9anull# \\>";
	repeat (400) {
		var _at = 20 + irandom(_n - 30), _t = string_delete(_text, _at, irandom(2)), _pick = 1 + irandom(string_length(_chars) - 1);
		_t = string_insert(string_char_at(_chars, _pick), _t, _at);
		_s = ink_load_string(_t);
		if (_s == undefined) continue;
		_ran++;
		t_quiet(_s);
		_step = 0;
		while (!ink_is_over(_s) && _step < 12) {
			ink_continue_all(_s);
			if (ink_choice_count(_s) == 0) break;
			ink_choose(_s, _step mod ink_choice_count(_s));
			_step++;
		}
		ink_restore(_s, ink_save(_s));
	}
	global.__ink_step_limit = INK_STEP_LIMIT;
	t_ok(_ran > 0, "damaged stories");
	t_log($"{_ran} of 400 damaged stories ran without stopping the game, the others were refused");
}

function t_odd() {
	// words that GameMaker or a browser knows too
	var _s = t_story("names"), _n = ink_variables(_s), i;
	t_is(ink_continue(_s), "1 2 3 4 5 6 7 8 9\n", "names of built-in things");
	for (i = 0; i < array_length(_n); i++) ink_set(_s, _n[i], 10 + i);
	ink_goto(_s, "constructor");
	t_is(ink_continue(_s), "10 11 12 13 14 15 16 17 18\n", "set by name");
	t_is(ink_visits(_s, "constructor"), 2, "visits of an odd name");
	ink_restore(_s, ink_save(_s));
	t_is(ink_get(_s, "x"), 11, "saved by name");
	t_is(ink_get(_s, "toString"), undefined, "a name that isn't there");
	t_ok(!ink_has_function(_s, "hasOwnProperty") && !ink_has_path(_s, "valueOf"), "names of the browser");
	t_is(string(_s), "InkStory", "a story as text");
	t_ok(ink_is_story(_s) && !ink_is_story({}) && !ink_is_story(undefined), "ink_is_story");
	// GameMaker calls numbers equal that are less than 0.00001 apart, ink doesn't
	t_is(ink_call(_s, "tiny"), 0, "1.000001 == 1 is false in ink");
}

function t_events() {
	var _s = t_story("tour"), _got = [], _c = { got: _got };
	ink_on(_s, INK_ON_CONTINUE, method(_c, function() { array_push(got, "line"); }));
	ink_on(_s, INK_ON_CHOICE, method(_c, function(_x) { array_push(got, "choice " + _x.text); }));
	ink_on(_s, INK_ON_GOTO, method(_c, function(_p, _a) { array_push(got, $"goto {_p} {array_length(_a)}"); }));
	ink_on(_s, INK_ON_CALL, method(_c, function(_n, _a) { array_push(got, $"call {_n} {array_length(_a)}"); }));
	ink_on(_s, INK_ON_CALLED, method(_c, function(_n, _a, _t, _r) { array_push(got, $"called {_n} {string_trim(_t)} {_r}"); }));
	ink_on(_s, INK_ON_RESTORE, method(_c, function() { array_push(got, "restored"); }));
	ink_continue_all(_s);
	ink_choose(_s, 0);
	ink_call(_s, "add", [2, 3]);
	ink_call(_s, "shout", ["hey"]);
	ink_goto(_s, "cellar", [1, "cat"]);
	ink_restore(_s, ink_save(_s));
	t_is(_got, ["line", "line", "choice Cellar", "call add 2", "line", "called add  5", "call shout 1", "line", "called shout hey! undefined", "goto cellar 2", "restored"], "events");
	ink_on(_s, INK_ON_CONTINUE, undefined);
	array_resize(_got, 0);
	ink_continue(_s);
	t_is(_got, [], "an event less");
}

function t_long() {
	// many lines, many turns: memory and time must not grow with them
	var _s = t_story("rounds"), i, _first = 0, _last = 0, _size = 0, _t;
	for (i = 0; i < 1500; i++) {
		_t = get_timer();
		ink_continue_all(_s);
		if (!ink_choose(_s, i mod 2)) break;
		_t = get_timer() - _t;
		if (i >= 50 && i < 250) _first += _t;
		if (i >= 1300) _last += _t;
		if (i == 100) _size = string_length(ink_save(_s));
	}
	t_is(ink_get(_s, "round"), 1500, "1500 rounds");
	t_ok(string_length(ink_save(_s)) < _size + 100, "the save doesn't grow");
	t_ok(_last < _first * 3 + 20000, $"not slower at the end: {_first} and {_last}");
	t_is(ink_call(_s, "deep", [150]), 150, "150 calls deep");
	// 1000 labelled gathers in a row: ink puts each of them inside the one before
	_s = ink_load_string("{\"inkVersion\":21,\"root\":[" + string_repeat("[\"^a\",\"\\n\",", 1000) + "\"end\"" + string_repeat(",{\"#f\":5,\"#n\":\"g\"}]", 1000) + ",\"done\",null],\"listDefs\":{}}");
	t_ok(_s != undefined, "a story 1000 levels deep: " + ink_load_error());
	for (i = 0; i < 600; i++) ink_continue(_s);
	t_ok(ink_restore(_s, ink_save(_s)), "saved 600 levels deep");
	t_is(ink_continue_all(_s), string_repeat("a\n", 400), "the rest of it");
	t_is(ink_errors(_s), [], "no errors that deep");
}

function t_speed() {
	var _all = t_read("test/conformance.txt"), i, _t, _bytes = 0, _n = 0, _time = 0;
	for (i = 0; i < array_length(_all); i++) {
		if (string_copy(_all[i], 1, 2) != "@ ") continue;
		_t = get_timer();
		ink_load_string(_all[i + 1]);
		_time += get_timer() - _t;
		_bytes += string_length(_all[i + 1]);
		_n++;
	}
	t_log($"speed: {_n} stories, {round(_bytes / 1024)} KB, read in {round(_time / 1000)} ms");
	var _s = t_story("rounds"), _lines = 0;
	_t = get_timer();
	for (i = 0; i < 300; i++) {
		while (ink_can_continue(_s)) {
			ink_continue(_s);
			_lines++;
		}
		ink_choose(_s, 0);
	}
	_t = get_timer() - _t;
	t_log($"speed: {_lines} lines in {round(_t / 1000)} ms, {round(_t / _lines)} microseconds a line");
	t_ok(true, "speed");
}
