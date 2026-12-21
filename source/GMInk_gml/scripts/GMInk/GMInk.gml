// GMInk 1.0.0: stories written in ink, inkle's scripting language, in GameMaker. By Kaguva Games. Not made or endorsed by inkle.
// Everything a game calls is in this script. The guide is docs/GUIDE.md, the list of functions docs/API.md.
//
//     story = ink_load("story.ink.json");
//     while (ink_can_continue(story)) show_debug_message(ink_continue(story));
//     choices = ink_choices(story);              // [{ text, tags, index }, ...]
//     ink_choose(story, 0);

#macro INK_VERSION "1.0.0"
#macro INK_STEP_LIMIT 250000    // steps without a finished line before a story is stopped, so that an endless loop in it can't hang the game

// for ink_on
#macro INK_ON_ERROR "error"         // function(message, is_warning)
#macro INK_ON_CONTINUE "continued"  // function()
#macro INK_ON_CHOICE "chosen"       // function(choice)
#macro INK_ON_GOTO "went"           // function(path, arguments)
#macro INK_ON_CALL "calling"        // function(name, arguments)
#macro INK_ON_CALLED "called"       // function(name, arguments, text, result)
#macro INK_ON_RESTORE "restored"    // function()

/// @desc A running story. Made by ink_load, ink_load_string and ink_load_buffer; the ink_ functions take it as their first argument. Nothing to free
function InkStory() constructor {
	// what was read from the file
	version = undefined;
	root = undefined;
	defs = [];
	def_by_name = {};
	items = {};
	item_by_name = {};
	external_names = [];
	newline = __ink_v_string("\n");
	paths = {};
	// variables
	vars = {};
	var_names = [];
	defaults = undefined;
	batch = false;
	changed = undefined;
	observers = {};
	// the game's functions
	externals = {};
	fallbacks = false;
	checked = false;
	events = {};
	on_error = undefined;
	// running
	st = undefined;
	snapshot = undefined;
	unsafe_seen = false;
	busy = false;
	depth = 0;
	errors = [];
	warnings = [];
	load_warnings = [];
	call_text = "";
	static toString = function() { return "InkStory"; }
}

// ------------------------------------------------------------------ inside

function __ink_make_story(_r) {
	var _s = new InkStory(), _error = undefined;
	global.__ink_error = "";
	try {
		__ink_read_story(_s, _r);
		__ink_start(_s);
	} catch (_e) { _error = _e; }
	buffer_delete(_r.b);
	if (_error == undefined) return _s;
	global.__ink_error = __ink_error_text(_error);
	show_debug_message("GMInk: " + global.__ink_error);
	return undefined;
}

/// From the beginning: gives the global variables their first values
function __ink_start(_s) {
	_s.st = __ink_new_state(_s);
	_s.snapshot = undefined;
	_s.busy = false;
	_s.depth = 0;
	_s.vars = {};
	_s.var_names = [];
	_s.defaults = undefined;
	if (_s.root.named[$ __INK_KEY + "global decl"] != undefined) {
		__ink_choose_path(_s, "global decl", false);
		__ink_continue(_s, 0);
		var _el = __ink_el(_s.st);
		_el.pc = _s.root;
		_el.pi = 0;
	}
	_s.defaults = __ink_copy_struct(_s.vars);
}

/// For the catch of a public function: a story error is reported, a mistake in the game's own code goes on to GameMaker
function __ink_caught(_s, _e) {
	if (!__ink_is_error(_e)) throw _e;
	__ink_report(_s, _e.__ink_message, false);
}

/// Refuses what can't be done in the middle of ink_continue_timed
function __ink_not_now(_s, _what) {
	if (_s.busy) __ink_throw("Can't " + _what + ". Story is in the middle of ink_continue_timed. Call it again until it returns true, or call ink_continue once.");
}

function __ink_push_arguments(_s, _args) {
	var i, _v;
	if (!is_array(_args)) _args = _args == undefined ? [] : [_args];
	for (i = 0; i < array_length(_args); i++) {
		_v = __ink_from_gml(_args[i]);
		if (_v == undefined) __ink_throw("ink arguments must be a number, a bool, a string or a list of ink. Argument was " + typeof(_args[i]));
		__ink_push(_s, _v);
	}
}

/// Every EXTERNAL of the story must have a function of the game, or be a function in ink when ink_allow_fallbacks is on
function __ink_check_externals(_s) {
	if (_s.checked) return true;
	_s.checked = true;
	var _missing = [], i;
	for (i = 0; i < array_length(_s.external_names); i++) {
		var _k = __INK_KEY + _s.external_names[i];
		if (_s.externals[$ _k] == undefined && !(_s.fallbacks && _s.root.named[$ _k] != undefined)) array_push(_missing, _s.external_names[i]);
	}
	if (array_length(_missing) == 0) return true;
	__ink_report(_s, "ERROR: Missing function binding for external" + (array_length(_missing) > 1 ? "s" : "") + ": '" + string_join_ext("', '", _missing) + "' "
		+ (_s.fallbacks ? ", and no fallback ink function found." : " (ink fallbacks disabled)"), false);
	return false;
}

// ------------------------------------------------------------------ loading

/// @desc Reads a compiled story (.ink.json) from a file, usually an included file. Returns undefined when that fails: ink_load_error tells why
/// @param {String} filename
/// @returns {Struct.InkStory}
function ink_load(_filename) {
	if (!file_exists(_filename)) {
		global.__ink_error = "No file called " + string(_filename);
		show_debug_message("GMInk: " + global.__ink_error);
		return undefined;
	}
	var _b = buffer_load(_filename);
	if (_b < 0) {
		global.__ink_error = "Can't read " + string(_filename);
		return undefined;
	}
	var _s = ink_load_buffer(_b);
	buffer_delete(_b);
	return _s;
}

/// @desc Reads a compiled story from text
/// @param {String} json
/// @returns {Struct.InkStory}
function ink_load_string(_json) { return __ink_make_story(__ink_reader_text(string(_json))); }

/// @desc Reads a compiled story from a buffer, for instance one filled by buffer_load_async. The buffer stays yours
/// @param {Id.Buffer} buffer
/// @returns {Struct.InkStory}
function ink_load_buffer(_buffer) { return __ink_make_story(__ink_reader_buffer(_buffer)); }

/// @desc Why the last ink_load, ink_load_string or ink_load_buffer returned undefined; "" when it went well
/// @returns {String}
function ink_load_error() { return global.__ink_error; }

/// @desc Is this a story?
/// @param {Any} story
/// @returns {Bool}
function ink_is_story(_story) { return is_struct(_story) && is_instanceof(_story, InkStory); }

// ------------------------------------------------------------------ telling the story

/// @desc Is there more text before the next choice or the end?
/// @param {Struct.InkStory} story
/// @returns {Bool}
function ink_can_continue(_story) { return __ink_can(_story.st); }

/// @desc Runs the story up to the end of the next line and returns that line, with its line end. "" when there is no more
/// @param {Struct.InkStory} story
/// @returns {String}
function ink_continue(_story) {
	if (!__ink_check_externals(_story)) return "";
	if (!__ink_can(_story.st)) {
		__ink_report(_story, "Can't continue - should check ink_can_continue before calling ink_continue", false);
		return "";
	}
	__ink_continue(_story, 0);
	return __ink_said(_story.st);
}

/// @desc Runs the story up to the next choice or the end and returns all the text. Tags are lost this way: ask for them line by line
/// @param {Struct.InkStory} story
/// @returns {String}
function ink_continue_all(_story) {
	var _t = "";
	if (_story.busy) {
		__ink_report(_story, "Can't call ink_continue_all now. Story is in the middle of ink_continue_timed.", false);
		return "";
	}
	while (__ink_can(_story.st)) {
		if (!__ink_check_externals(_story)) return _t;
		__ink_continue(_story, 0);
		_t += __ink_said(_story.st);
	}
	return _t;
}

/// @desc Like ink_continue, but stops after some milliseconds so that a long stretch of logic doesn't stop the picture. True: the line is ready, get it with ink_text. False: call again
/// @param {Struct.InkStory} story
/// @param {Real} milliseconds
/// @returns {Bool}
function ink_continue_timed(_story, _milliseconds) {
	if (!_story.busy) {
		if (!__ink_check_externals(_story)) return true;
		if (!__ink_can(_story.st)) {
			__ink_report(_story, "Can't continue - should check ink_can_continue before calling ink_continue_timed", false);
			return true;
		}
	}
	__ink_continue(_story, max(_milliseconds, 0.001));
	return !_story.busy;
}

/// @desc The line of the last ink_continue
/// @param {Struct.InkStory} story
/// @returns {String}
function ink_text(_story) { return __ink_said(_story.st); }

/// @desc The tags of the last line: "Hello # happy" has the tag "happy"
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_tags(_story) { return __ink_copy_array(__ink_tags(_story.st)); }

/// @desc What the player can choose now: an array of { text, tags, index, source (its path), target (the path it leads to) }. Empty while the story can continue
/// @param {Struct.InkStory} story
/// @returns {Array<Struct>}
function ink_choices(_story) {
	var _r = [], i, _c;
	if (__ink_can(_story.st)) return _r;
	var _all = _story.st.flow.choices;
	for (i = 0; i < array_length(_all); i++) {
		_c = _all[i];
		if (_c.hidden) continue;
		_c.index = array_length(_r);
		array_push(_r, { text: _c.text, tags: __ink_copy_array(_c.tags), index: _c.index, source: _c.source, target: _c.target });
	}
	return _r;
}

/// @desc How many choices there are now
/// @param {Struct.InkStory} story
/// @returns {Real}
function ink_choice_count(_story) { return array_length(ink_choices(_story)); }

/// @desc Takes a choice. Then the story can continue. False when there is no such choice
/// @param {Struct.InkStory} story
/// @param {Real} index The place in ink_choices, from 0
/// @returns {Bool}
function ink_choose(_story, _index) {
	var _list = ink_choices(_story), i, _all = _story.st.flow.choices, _c = undefined;
	if (!is_numeric(_index) || _index < 0 || _index >= array_length(_list)) {
		__ink_report(_story, "choice out of range: " + string(_index) + " of " + string(array_length(_list)), false);
		return false;
	}
	for (i = 0; i < array_length(_all); i++) if (!_all[i].hidden && _all[i].index == _index) _c = _all[i];
	__ink_event(_story, INK_ON_CHOICE, [_list[_index]]);
	try {
		_story.st.flow.cs.threads = [_c.thread];
		__ink_choose_path(_story, _c.target);
	} catch (_e) {
		__ink_caught(_story, _e);
		return false;
	}
	return true;
}

/// @desc Is the story over: no more text and no choices?
/// @param {Struct.InkStory} story
/// @returns {Bool}
function ink_is_over(_story) { return !_story.busy && !__ink_can(_story.st) && ink_choice_count(_story) == 0; }

/// @desc Goes back to the very beginning. The game's functions, observers and events stay
/// @param {Struct.InkStory} story
function ink_reset(_story) {
	try { __ink_start(_story); } catch (_e) { __ink_caught(_story, _e); }
}

// ------------------------------------------------------------------ jumping

/// @desc Goes to a knot or stitch: "knot", "knot.stitch" or "knot.stitch.label". The next ink_continue tells it. False when there is no such place
/// @param {Struct.InkStory} story
/// @param {String} path
/// @param {Array} [arguments] For a knot with parameters
/// @param {Bool} [forget] true: leaves the tunnels and threads the story is in; false: comes back to them
/// @returns {Bool}
function ink_goto(_story, _path, _arguments = [], _forget = true) {
	try {
		__ink_not_now(_story, "call ink_goto right now");
		if (!ink_has_path(_story, _path)) __ink_throw("There is no knot or stitch called '" + string(_path) + "' in the story");
		__ink_event(_story, INK_ON_GOTO, [_path, _arguments]);
		if (_forget) __ink_force_end(_story);
		else if (__ink_el(_story.st).type == __INK_PUSH.FUNC) __ink_throw("Story was running a function when you called ink_goto(" + _path + ") - this is almost certainly not what you want!");
		__ink_push_arguments(_story, _arguments);
		__ink_choose_path(_story, _path);
	} catch (_e) {
		__ink_caught(_story, _e);
		return false;
	}
	__ink_flush_errors(_story);
	return true;
}

/// @desc Is there a knot, stitch or label at this path?
/// @param {Struct.InkStory} story
/// @param {String} path
/// @returns {Bool}
function ink_has_path(_story, _path) {
	if (!is_string(_path) || _path == "") return false;
	var _p = __ink_path(_story, _path), _f = __ink_find(_story.root, _p.parts, 0, array_length(_p.parts));
	return !_p.rel && !_f.approx;
}

/// @desc The names of all knots and functions, in the order of the file
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_knots(_story) {
	var _r = [], i, _n = _story.root.names;
	for (i = 0; i < array_length(_n); i++) if (_n[i] != "global decl" && _story.root.named[$ __INK_KEY + _n[i]].ix < 0) array_push(_r, _n[i]);
	return _r;
}

/// @desc The names of the stitches of a knot
/// @param {Struct.InkStory} story
/// @param {String} knot
/// @returns {Array<String>}
function ink_stitches(_story, _knot) {
	var _k = _story.root.named[$ __INK_KEY + string(_knot)], _r = [], i;
	if (_k == undefined) return _r;
	for (i = 0; i < array_length(_k.names); i++) if (_k.named[$ __INK_KEY + _k.names[i]].ix < 0) array_push(_r, _k.names[i]);
	return _r;
}

/// @desc The tags at the top of the story file, before any text: "# author: someone"
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_global_tags(_story) { return __ink_tags_at_start(_story, _story.root); }

/// @desc The tags at the top of a knot or stitch, without going there
/// @param {Struct.InkStory} story
/// @param {String} path
/// @returns {Array<String>}
function ink_tags_at(_story, _path) {
	if (!ink_has_path(_story, _path)) {
		__ink_report(_story, "There is no knot or stitch called '" + string(_path) + "' in the story", false);
		return [];
	}
	var _p = __ink_path(_story, _path).parts, _c = __ink_find(_story.root, _p, 0, array_length(_p)).obj;
	return _c.t == __INK_T.CONTAINER ? __ink_tags_at_start(_story, _c) : [];
}

function __ink_tags_at_start(_story, _c) {
	var _r = [], i, _o, _in = false;
	while (array_length(_c.content) > 0 && _c.content[0].t == __INK_T.CONTAINER) _c = _c.content[0];
	for (i = 0; i < array_length(_c.content); i++) {
		_o = _c.content[i];
		if (_o.t == __INK_T.CMD) {
			if (_o.c == __INK_C.TAG) _in = true;
			else if (_o.c == __INK_C.TAG_END) _in = false;
		} else if (!_in) break;
		else if (_o.t == __INK_T.STRING) array_push(_r, _o.v);
		else {
			__ink_report(_story, "Tag contained non-text content. Only plain text is allowed when using ink_global_tags or ink_tags_at. If you want to evaluate dynamic content, you need to use ink_continue.", false);
			break;
		}
	}
	return _r;
}

/// @desc How often the player has been at a knot, stitch or label. ink counts only the places that the story itself asks about, unless it was compiled with -c
/// @param {Struct.InkStory} story
/// @param {String} path
/// @returns {Real}
function ink_visits(_story, _path) {
	var _n = undefined, _k = __INK_KEY + string(_path);
	if (_story.st.patch != undefined) _n = _story.st.patch.visits[$ _k];
	if (_n == undefined) _n = _story.st.visits[$ _k];
	return _n == undefined ? 0 : _n;
}

/// @desc How many choices the player has made since the start; -1 before the first
/// @param {Struct.InkStory} story
/// @returns {Real}
function ink_turn(_story) { return _story.st.turn; }

// ------------------------------------------------------------------ variables

/// @desc The value of a global variable (VAR): a number, bool, string, InkList, or the path of a divert target as a string. undefined when the story has no such variable
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {Any}
function ink_get(_story, _name) {
	var _k = __INK_KEY + string(_name), _v = undefined;
	if (_story.st.patch != undefined) _v = _story.st.patch.vars[$ _k];
	if (_v == undefined) _v = _story.vars[$ _k];
	return __ink_to_gml(_v);
}

/// @desc The kind of a global variable: "bool", "int", "float", "string", "list", "target", or "" when there is no such variable
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {String}
function ink_type(_story, _name) {
	static _kinds = ["bool", "int", "float", "list", "string", "target"];
	var _v = _story.vars[$ __INK_KEY + string(_name)];
	return (_v == undefined || _v.t > __INK_T.TARGET) ? "" : _kinds[_v.t];
}

/// @desc Changes a global variable. The story must have declared it with VAR. A whole number stays whole (an int in ink) unless the variable holds a float: see ink_float
/// @param {Struct.InkStory} story
/// @param {String} name
/// @param {Any} value
/// @returns {Bool}
function ink_set(_story, _name, _value) {
	var _k = __INK_KEY + string(_name);
	if (_story.defaults == undefined || !variable_struct_exists(_story.defaults, _k)) {
		__ink_report(_story, "Cannot assign to a variable (" + string(_name) + ") that hasn't been declared in the story", false);
		return false;
	}
	var _old = _story.vars[$ _k], _v = __ink_from_gml(_value, _old);
	if (_v == undefined) {
		__ink_report(_story, "Invalid value passed to ink_set for " + string(_name) + ": " + typeof(_value), false);
		return false;
	}
	__ink_set_global(_story, _k, _name, _v);
	return true;
}

/// @desc The names of all global variables, in the order of the story
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_variables(_story) { return __ink_copy_array(_story.var_names); }

/// @desc Calls function(name, value) when a variable changes: once per ink_continue, after it, with the last value; at once for ink_set
/// @param {Struct.InkStory} story
/// @param {String|Array<String>} names One name or an array
/// @param {Function} callback
/// @returns {Bool}
function ink_observe(_story, _names, _callback) {
	var i, _ok = true;
	if (!is_array(_names)) _names = [_names];
	for (i = 0; i < array_length(_names); i++) {
		var _k = __INK_KEY + string(_names[i]);
		if (!variable_struct_exists(_story.vars, _k)) {
			__ink_report(_story, "Cannot observe variable '" + string(_names[i]) + "' because it wasn't declared in the ink story.", false);
			_ok = false;
			continue;
		}
		if (_story.observers[$ _k] == undefined) _story.observers[$ _k] = [];
		array_push(_story.observers[$ _k], _callback);
	}
	return _ok;
}

/// @desc Stops ink_observe: for one function, for one variable, or for both together. undefined means every one
/// @param {Struct.InkStory} story
/// @param {Function} [callback]
/// @param {String} [name]
function ink_unobserve(_story, _callback = undefined, _name = undefined) {
	var _keys = _name == undefined ? variable_struct_get_names(_story.observers) : [__INK_KEY + string(_name)], i, k;
	for (i = 0; i < array_length(_keys); i++) {
		var _list = _story.observers[$ _keys[i]];
		if (_list == undefined) continue;
		if (_callback == undefined) _list = [];
		else for (k = array_length(_list) - 1; k >= 0; k--) if (_list[k] == _callback) array_delete(_list, k, 1);
		if (array_length(_list) == 0) variable_struct_remove(_story.observers, _keys[i]);
	}
}

/// @desc A number that ink takes as a float, also when it is whole: ink_set(story, "speed", ink_float(2)). In ink 7 / 2 is 3, but 7 / 2.0 is 3.5
/// @param {Real} value
/// @returns {Struct}
function ink_float(_value) { return new __InkTyped(__INK_T.FLOAT, real(_value)); }

/// @desc A number that ink takes as an int, without its fraction, also when the variable holds a float
/// @param {Real} value
/// @returns {Struct}
function ink_int(_value) { return new __InkTyped(__INK_T.INT, real(_value)); }

/// @desc A divert target (-> knot) for a variable or an argument
/// @param {String} path
/// @returns {Struct}
function ink_target(_path) { return new __InkTyped(__INK_T.TARGET, string(_path)); }

// ------------------------------------------------------------------ functions

/// @desc Gives the story a function of the game for EXTERNAL name(...). What it returns is the value in ink; its arguments are numbers, bools, strings and InkLists
/// @param {Struct.InkStory} story
/// @param {String} name
/// @param {Function} function
/// @param {Bool} [ahead] true: it only works something out, so ink may call it early, while it looks past the end of a line. false: it does something (a sound, a prize), so it runs only when its line comes
/// @returns {Bool}
function ink_bind(_story, _name, _function, _ahead = false) {
	var _k = __INK_KEY + string(_name);
	if (_story.externals[$ _k] != undefined) {
		__ink_report(_story, "Function '" + string(_name) + "' has already been bound.", false);
		return false;
	}
	_story.externals[$ _k] = { call: _function, ahead: _ahead };
	return true;
}

/// @desc Takes back ink_bind
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {Bool}
function ink_unbind(_story, _name) {
	var _k = __INK_KEY + string(_name);
	if (_story.externals[$ _k] == undefined) {
		__ink_report(_story, "Function '" + string(_name) + "' has not been bound.", false);
		return false;
	}
	variable_struct_remove(_story.externals, _k);
	return true;
}

/// @desc May the story use its own ink function of the same name for an EXTERNAL that isn't bound? Off at the start
/// @param {Struct.InkStory} story
/// @param {Bool} allow
function ink_allow_fallbacks(_story, _allow) { _story.fallbacks = _allow; }

/// @desc The names of all EXTERNAL functions that the story uses
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_externals(_story) { return __ink_copy_array(_story.external_names); }

/// @desc Is there a function (or knot) of this name in the story?
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {Bool}
function ink_has_function(_story, _name) { return _story.root.named[$ __INK_KEY + string(_name)] != undefined; }

/// @desc Calls a function that is written in ink, without moving the story. Returns its value; undefined when it returned nothing. The text it printed: ink_call_text
/// @param {Struct.InkStory} story
/// @param {String} name
/// @param {Array} [arguments]
/// @returns {Any}
function ink_call(_story, _name, _arguments = []) {
	var _c = _story.root.named[$ __INK_KEY + string(_name)], _st, _el, _text = "", _result = undefined, _got = undefined, _height, _before;
	_story.call_text = "";
	try {
		__ink_not_now(_story, "call ink_call right now");
		if (_c == undefined) __ink_throw("Function doesn't exist: '" + string(_name) + "'");
		__ink_event(_story, INK_ON_CALL, [_name, _arguments]);
		if (!__ink_check_externals(_story)) return undefined;
		_st = _story.st;
		_before = __ink_copy_array(_st.flow.out);
		_st.flow.out = [];
		__ink_dirty(_st);
		__ink_push_call(_st, __INK_PUSH.GAME, array_length(_st.es), 0);
		_el = __ink_el(_st);
		_el.pc = _c;
		_el.pi = 0;
		__ink_push_arguments(_story, _arguments);
		while (__ink_can(_story.st)) {
			__ink_continue(_story, 0);
			_text += __ink_said(_story.st);
		}
		_st = _story.st;
		_st.flow.out = _before;
		__ink_dirty(_st);
		_el = __ink_el(_st);
		if (_el.type != __INK_PUSH.GAME) __ink_throw("Expected external function evaluation to be complete.");
		_height = _el.es_height;
		while (array_length(_st.es) > _height) {
			var _o = array_pop(_st.es);
			if (_got == undefined) _got = _o;
		}
		__ink_pop_call(_st);
		_result = __ink_to_gml(_got);
	} catch (_e) { __ink_caught(_story, _e); }
	_story.call_text = _text;
	__ink_event(_story, INK_ON_CALLED, [_name, _arguments, _text, _result]);
	return _result;
}

/// @desc The text that the function of the last ink_call printed
/// @param {Struct.InkStory} story
/// @returns {String}
function ink_call_text(_story) { return _story.call_text; }

// ------------------------------------------------------------------ saving

/// @desc The state of the story as text (JSON, the same as inkle's runtimes write): where it is, its variables, visits, choices. Keep it in your save file
/// @param {Struct.InkStory} story
/// @returns {String} "" when it can't be saved now
function ink_save(_story) {
	try {
		__ink_not_now(_story, "save");
		return __ink_state_to_text(_story);
	} catch (_e) { __ink_caught(_story, _e); }
	return "";
}

/// @desc Goes back to a state of ink_save. False, and nothing changes, when the text is no good
/// @param {Struct.InkStory} story
/// @param {String} text
/// @returns {Bool}
function ink_restore(_story, _text) {
	try {
		__ink_state_from_text(_story, string(_text));
	} catch (_e) {
		__ink_caught(_story, _e);
		return false;
	}
	__ink_event(_story, INK_ON_RESTORE, []);
	return true;
}

/// @desc Sets the start of the row of random numbers, so that shuffles, RANDOM and LIST_RANDOM come out the same every time. Without it the row is another one on every start
/// @param {Struct.InkStory} story
/// @param {Real} seed A whole number
function ink_set_seed(_story, _seed) {
	_story.st.seed = __ink_f2i(_seed);
	_story.st.rnd = 0;
}

// ------------------------------------------------------------------ flows

/// @desc Goes to another flow, or starts one: a second conversation in the same story, with its own place, text and choices. The variables are shared
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {Bool}
function ink_switch_flow(_story, _name) {
	try { __ink_not_now(_story, "switch flow"); } catch (_e) {
		__ink_caught(_story, _e);
		return false;
	}
	var _st = _story.st, i, _to = undefined;
	_name = string(_name);
	if (_st.flows == undefined) _st.flows = [_st.flow];
	for (i = 0; i < array_length(_st.flows); i++) if (_st.flows[i].name == _name) _to = _st.flows[i];
	if (_to == undefined) {
		_to = __ink_new_flow(_story, _name);
		array_push(_st.flows, _to);
	}
	_st.flow = _to;
	__ink_dirty(_st);
	return true;
}

/// @desc Goes back to the flow the story started in
/// @param {Struct.InkStory} story
/// @returns {Bool}
function ink_default_flow(_story) { return ink_switch_flow(_story, __INK_FLOW); }

/// @desc Forgets a flow. When the story is in it, it goes back to the first one
/// @param {Struct.InkStory} story
/// @param {String} name
/// @returns {Bool}
function ink_remove_flow(_story, _name) {
	if (_name == __INK_FLOW || !array_contains(ink_flows(_story), _name)) {
		__ink_report(_story, _name == __INK_FLOW ? "Cannot destroy default flow" : "There is no flow called '" + string(_name) + "'", false);
		return false;
	}
	if (_story.st.flow.name == _name && !ink_default_flow(_story)) return false;
	var _f = _story.st.flows, i;
	for (i = array_length(_f) - 1; i >= 0; i--) if (_f[i].name == _name) array_delete(_f, i, 1);
	return true;
}

/// @desc The name of the present flow; "" for the one the story started in
/// @param {Struct.InkStory} story
/// @returns {String}
function ink_flow(_story) { return _story.st.flow.name == __INK_FLOW ? "" : _story.st.flow.name; }

/// @desc The names of all flows but the first one
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_flows(_story) {
	var _r = [], i, _f = _story.st.flows;
	if (_f != undefined) for (i = 0; i < array_length(_f); i++) if (_f[i].name != __INK_FLOW) array_push(_r, _f[i].name);
	return _r;
}

// ------------------------------------------------------------------ lists

/// @desc A new list value (LIST) for ink_set or an argument. Names are "item" or "list.item"
/// @param {Struct.InkStory} story
/// @param {String|Array<String>} [names] Nothing: an empty list
/// @returns {Struct.InkList}
function ink_list(_story, _names = []) {
	var _l = new InkList(), i;
	if (!is_array(_names)) _names = [_names];
	for (i = 0; i < array_length(_names); i++) ink_list_add(_story, _l, _names[i]);
	return _l;
}

/// @desc A list with every item that a LIST of the story defines
/// @param {Struct.InkStory} story
/// @param {String} name The name after LIST
/// @returns {Struct.InkList}
function ink_list_whole(_story, _name) {
	var _l = new InkList(), _d = _story.def_by_name[$ __INK_KEY + string(_name)];
	if (_d == undefined) __ink_report(_story, "Failed to find LIST called " + string(_name), false);
	else {
		_l.items = __ink_copy_array(_d.items);
		_l.defs = [_d];
	}
	return _l;
}

/// @desc The names of all LISTs of the story
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_list_definitions(_story) {
	var _r = [], i;
	for (i = 0; i < array_length(_story.defs); i++) array_push(_r, _story.defs[i].name);
	return _r;
}

/// @desc Is this a list value?
/// @param {Any} value
/// @returns {Bool}
function ink_is_list(_value) { return is_struct(_value) && is_instanceof(_value, InkList); }

/// @desc Puts an item in a list. The story's variable changes only with ink_set
/// @param {Struct.InkStory} story
/// @param {Struct.InkList} list
/// @param {String} name "item" or "list.item"
/// @returns {Bool}
function ink_list_add(_story, _list, _name) {
	var _it = undefined, i;
	// a short name: first in the lists this one came from, then in all
	if (_list.defs != undefined && string_pos(".", string(_name)) == 0) {
		for (i = 0; i < array_length(_list.defs); i++) if (_it == undefined) _it = _story.item_by_name[$ __INK_KEY + _list.defs[i].name + "." + string(_name)];
	}
	if (_it == undefined) _it = _story.item_by_name[$ __INK_KEY + string(_name)];
	if (_it == undefined) {
		__ink_report(_story, "There is no list item called '" + string(_name) + "' in the story", false);
		return false;
	}
	if (!array_contains(_list.items, _it)) array_push(_list.items, _it);
	var _d = _story.def_by_name[$ __INK_KEY + _it.origin];
	if (_list.defs == undefined) _list.defs = [];
	if (!array_contains(_list.defs, _d)) array_push(_list.defs, _d);
	return true;
}

/// @desc Takes an item out of a list. False when it wasn't in it
/// @param {Struct.InkList} list
/// @param {String} name "item" or "list.item"
/// @returns {Bool}
function ink_list_remove(_list, _name) {
	var i, _found = false;
	__ink_list_names(_list);    // an emptied list still knows where it came from
	for (i = array_length(_list.items) - 1; i >= 0; i--) {
		if (_list.items[i].name != _name && _list.items[i].full != _name) continue;
		array_delete(_list.items, i, 1);
		_found = true;
	}
	return _found;
}

/// @desc Does a list hold an item, or every item of another list?
/// @param {Struct.InkList} list
/// @param {String|Struct.InkList} what "item", "list.item" or a list
/// @returns {Bool}
function ink_list_has(_list, _what) {
	if (ink_is_list(_what)) return __ink_list_contains(_list, _what);
	for (var i = 0; i < array_length(_list.items); i++) if (_list.items[i].name == _what || _list.items[i].full == _what) return true;
	return false;
}

/// @desc How many items a list holds
/// @param {Struct.InkList} list
/// @returns {Real}
function ink_list_count(_list) { return array_length(_list.items); }

/// @desc The items of a list, lowest value first: an array of { name, origin (the name of its LIST), value }
/// @param {Struct.InkList} list
/// @returns {Array<Struct>}
function ink_list_items(_list) {
	var _a = __ink_list_sorted(_list), _r = [], i;
	for (i = 0; i < array_length(_a); i++) array_push(_r, { name: _a[i].name, origin: _a[i].origin, value: _a[i].value });
	return _r;
}

/// @desc The item with the lowest value as { name, origin, value }, or undefined for an empty list
/// @param {Struct.InkList} list
/// @returns {Struct}
function ink_list_min(_list) {
	var _m = __ink_list_min(_list);
	return _m == undefined ? undefined : { name: _m.name, origin: _m.origin, value: _m.value };
}

/// @desc The item with the highest value as { name, origin, value }, or undefined for an empty list
/// @param {Struct.InkList} list
/// @returns {Struct}
function ink_list_max(_list) {
	var _m = __ink_list_max(_list);
	return _m == undefined ? undefined : { name: _m.name, origin: _m.origin, value: _m.value };
}

/// @desc A new list with the items of both
/// @param {Struct.InkList} a
/// @param {Struct.InkList} b
/// @returns {Struct.InkList}
function ink_list_union(_a, _b) { return __ink_list_union(_a, _b); }

/// @desc A new list with the items that are in both
/// @param {Struct.InkList} a
/// @param {Struct.InkList} b
/// @returns {Struct.InkList}
function ink_list_intersect(_a, _b) { return __ink_list_intersect(_a, _b); }

/// @desc A new list with the items of a that aren't in b
/// @param {Struct.InkList} a
/// @param {Struct.InkList} b
/// @returns {Struct.InkList}
function ink_list_without(_a, _b) { return __ink_list_without(_a, _b); }

/// @desc A new list with everything the list doesn't hold, from the LISTs it came from
/// @param {Struct.InkList} list
/// @returns {Struct.InkList}
function ink_list_invert(_list) { return __ink_list_all(_list, true); }

/// @desc Do two lists hold the same items?
/// @param {Struct.InkList} a
/// @param {Struct.InkList} b
/// @returns {Bool}
function ink_list_equals(_a, _b) { return __ink_list_equals(_a, _b); }

// ------------------------------------------------------------------ events and errors

/// @desc Calls a function of the game when something happens: INK_ON_ERROR (message, is_warning), INK_ON_CONTINUE (), INK_ON_CHOICE (choice), INK_ON_GOTO (path, arguments),
/// INK_ON_CALL (name, arguments), INK_ON_CALLED (name, arguments, text, result), INK_ON_RESTORE (). One function per event; undefined takes it back.
/// Without an INK_ON_ERROR function, messages go to the output window
/// @param {Struct.InkStory} story
/// @param {String} event
/// @param {Function} callback
function ink_on(_story, _event, _callback) {
	if (_event == INK_ON_ERROR) _story.on_error = _callback;
	else _story.events[$ _event] = _callback;
}

/// @desc The errors since the start or the last ink_clear_errors, at most 100. An error in the story ends it; go on with ink_goto, ink_restore or ink_reset
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_errors(_story) { return __ink_copy_array(_story.errors); }

/// @desc The warnings since the start or the last ink_clear_errors, at most 100
/// @param {Struct.InkStory} story
/// @returns {Array<String>}
function ink_warnings(_story) { return __ink_copy_array(_story.warnings); }

/// @desc Forgets the errors and warnings
/// @param {Struct.InkStory} story
function ink_clear_errors(_story) {
	_story.errors = [];
	_story.warnings = [];
}
