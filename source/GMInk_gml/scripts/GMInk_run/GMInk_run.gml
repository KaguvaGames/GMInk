// GMInk: runs a story step by step.
// Internal: nothing in this file is meant to be called by a game.
// Follows inkle's own runtime (C#, MIT licence) function by function, so that the same story gives the same text: see LICENSE-THIRD-PARTY.txt.
//
// _s   the story: what was read from the file, the variables, the callbacks
// _st  its state (_s.st): where it is, what it has said, its choices. A second one exists between a line's end and the proof that the line is over
// A place in the story is a container and an index: pc and pi in an element of the call stack, dc and di for a divert, vc and vi for the previous place

// ------------------------------------------------------------------ paths

/// "knot.stitch.0" as an array of names and numbers. A path that starts with a dot is relative
function __ink_path(_s, _text) {
	var _p = _s.paths[$ __INK_KEY + _text];
	if (_p != undefined) return _p;
	_p = { rel: false, parts: [] };
	if (_text != "") {
		var _t = _text, i;
		if (string_char_at(_t, 1) == ".") {
			_p.rel = true;
			_t = string_delete(_t, 1, 1);
		}
		var _a = string_split(_t, ".");
		for (i = 0; i < array_length(_a); i++) array_push(_p.parts, (_a[i] != "" && string_digits(_a[i]) == _a[i]) ? real(_a[i]) : _a[i]);
	}
	_s.paths[$ __INK_KEY + _text] = _p;
	return _p;
}

/// The path of a container, worked out once
function __ink_path_of(_c) {
	if (_c.path == undefined) {
		if (_c.parent == undefined) _c.path = "";
		else {
			var _up = __ink_path_of(_c.parent), _me = (_c.name != undefined && _c.name != "") ? _c.name : string(_c.ix);
			_c.path = _up == "" ? _me : _up + "." + _me;
		}
		_c.key = __INK_KEY + _c.path;
	}
	return _c.path;
}

function __ink_pointer_path(_c, _i) {
	if (_i < 0) return __ink_path_of(_c);
	var _p = __ink_path_of(_c);
	return _p == "" ? string(_i) : _p + "." + string(_i);
}

/// What a place points at; undefined past the end
function __ink_resolve(_c, _i) {
	if (_c == undefined || _i < 0) return _c;
	var _n = array_length(_c.content);
	if (_n == 0) return _c;
	return _i >= _n ? undefined : _c.content[_i];
}

/// Follows a path from _c. Result: { obj, parent (the container obj was found in), approx (true: only a part of the way exists) }
function __ink_find(_c, _parts, _from, _to) {
	var _r = { obj: _c, parent: _c.parent, approx: false }, _in = _c, i, _next, _p;
	for (i = _from; i < _to; i++) {
		_next = undefined;
		_p = _parts[i];
		if (_in != undefined) {
			if (is_real(_p)) _next = _p < array_length(_in.content) ? _in.content[_p] : undefined;
			else if (_p == "^") _next = _in.parent;
			else _next = _in.named[$ __INK_KEY + _p];
		}
		if (_next == undefined || (i < _to - 1 && _next.t != __INK_T.CONTAINER)) {
			_r.approx = true;
			return _r;
		}
		_r.obj = _next;
		if (_next.t == __INK_T.CONTAINER) {
			_in = _next;
			_r.parent = _next.parent;
		} else {
			_r.parent = _in;
			_in = undefined;
		}
	}
	return _r;
}

/// Follows the path that a piece of content holds: relative ones start at the container the piece is in
function __ink_find_from(_s, _owner, _text) {
	var _p = __ink_path(_s, _text);
	if (_p.rel) return __ink_find(_owner.parent, _p.parts, 1, array_length(_p.parts));
	return __ink_find(_s.root, _p.parts, 0, array_length(_p.parts));
}

/// The place at a path: { c, i }. Stops with an error when nothing is there, warns when only a part of the way exists
function __ink_place(_s, _text) {
	var _parts = __ink_path(_s, _text).parts, _n = array_length(_parts), _f, _place = { c: undefined, i: -1 };
	if (_n == 0) return _place;
	if (is_real(_parts[_n - 1])) {
		_n--;
		_f = __ink_find(_s.root, _parts, 0, _n);
		_place.i = _parts[_n];
	} else _f = __ink_find(_s.root, _parts, 0, _n);
	_place.c = _f.obj.t == __INK_T.CONTAINER ? _f.obj : undefined;
	if (_f.obj == _s.root && _n > 0) __ink_throw("Failed to find content at path '" + _text + "', and no approximation of it was possible.");
	if (_f.approx) {
		__ink_add_error(_s, "Failed to find content at path '" + _text + "', so it was approximated to: '"
			+ (_place.c != undefined ? __ink_path_of(_place.c) : __ink_path_of(_f.parent)) + "'.", true);
	}
	return _place;
}

// ------------------------------------------------------------------ call stack

function __ink_element(_type, _c, _i) {
	return { pc: _c, pi: _i, ev: false, temps: undefined, shared: false, type: _type, es_height: 0, out_start: 0 };
}

/// The variables of an element are copied only when one of the two is about to change
function __ink_copy_thread(_t) {
	var _n = array_length(_t.els), _els = array_create(_n), i;
	for (i = 0; i < _n; i++) {
		var _e = _t.els[i];
		if (_e.temps != undefined) _e.shared = true;
		_els[i] = { pc: _e.pc, pi: _e.pi, ev: _e.ev, temps: _e.temps, shared: _e.shared, type: _e.type, es_height: _e.es_height, out_start: _e.out_start };
	}
	return { els: _els, num: _t.num, vc: _t.vc, vi: _t.vi };
}

function __ink_new_calls(_s) {
	return { threads: [{ els: [__ink_element(__INK_PUSH.TUNNEL, _s.root, 0)], num: 0, vc: undefined, vi: -1 }], counter: 0 };
}

function __ink_copy_calls(_cs) {
	var _r = { threads: [], counter: _cs.counter }, i;
	for (i = 0; i < array_length(_cs.threads); i++) array_push(_r.threads, __ink_copy_thread(_cs.threads[i]));
	return _r;
}

function __ink_thread(_st) {
	var _t = _st.flow.cs.threads;
	return _t[array_length(_t) - 1];
}

/// The element on top
function __ink_el(_st) {
	var _t = _st.flow.cs.threads;
	var _e = _t[array_length(_t) - 1].els;
	return _e[array_length(_e) - 1];
}

function __ink_can_pop(_st) { return array_length(__ink_thread(_st).els) > 1; }
function __ink_can_pop_type(_st, _type) { return __ink_can_pop(_st) && __ink_el(_st).type == _type; }
function __ink_can_pop_thread(_st) { return array_length(_st.flow.cs.threads) > 1 && __ink_el(_st).type != __INK_PUSH.GAME; }

function __ink_push_call(_st, _type, _es_height, _out_start) {
	var _el = __ink_el(_st), _new = __ink_element(_type, _el.pc, _el.pi);
	_new.es_height = _es_height;
	_new.out_start = _out_start;
	array_push(__ink_thread(_st).els, _new);
}

/// Leaves a function or tunnel. A function's last line end and spaces don't count
function __ink_pop_call(_st) {
	var _el = __ink_el(_st), _out = _st.flow.out, i;
	if (_el.type == __INK_PUSH.FUNC) {
		for (i = array_length(_out) - 1; i >= max(_el.out_start, 0); i--) {
			if (_out[i].t != __INK_T.STRING) continue;
			if (!_out[i].nl && !_out[i].ws) break;
			array_delete(_out, i, 1);
			_st.fresh = false;
			_st.tags_fresh = false;
		}
	}
	if (!__ink_can_pop(_st)) __ink_throw("Mismatched push/pop in Callstack");
	array_pop(__ink_thread(_st).els);
}

function __ink_fork_thread(_cs) {
	var _t = __ink_copy_thread(_cs.threads[array_length(_cs.threads) - 1]);
	_cs.counter++;
	_t.num = _cs.counter;
	return _t;
}

function __ink_thread_numbered(_cs, _num) {
	for (var i = 0; i < array_length(_cs.threads); i++) if (_cs.threads[i].num == _num) return _cs.threads[i];
	return undefined;
}

// ------------------------------------------------------------------ state

function __ink_new_flow(_s, _name) { return { name: _name, cs: __ink_new_calls(_s), out: [], choices: [] }; }

function __ink_new_state(_s) {
	return { flow: __ink_new_flow(_s, __INK_FLOW), flows: undefined, es: [], dc: undefined, di: -1, turn: -1,
		seed: __ink_random_next(__ink_random_new(floor(current_time) mod 1000)) mod 100, rnd: 0, safe: false, visits: {}, turns: {}, patch: undefined,
		errors: undefined, warnings: undefined, said: "", fresh: false, tags: [], tags_fresh: false };
}

/// A copy that runs on while the original waits: what it changes goes to a patch, so throwing it away costs nothing
function __ink_copy_state(_st) {
	var _f = _st.flow, _p = _st.patch, _flow, _flows = undefined, i;
	_flow = { name: _f.name, cs: __ink_copy_calls(_f.cs), out: __ink_copy_array(_f.out), choices: __ink_copy_array(_f.choices) };
	if (_st.flows != undefined) {
		_flows = __ink_copy_array(_st.flows);
		for (i = 0; i < array_length(_flows); i++) if (_flows[i].name == _f.name) _flows[i] = _flow;
	}
	return { flow: _flow, flows: _flows, es: __ink_copy_array(_st.es), dc: _st.dc, di: _st.di, turn: _st.turn, seed: _st.seed, rnd: _st.rnd, safe: _st.safe,
		visits: _st.visits, turns: _st.turns,
		patch: { vars: _p == undefined ? {} : __ink_copy_struct(_p.vars), changed: _p == undefined ? [] : __ink_copy_array(_p.changed),
			visits: _p == undefined ? {} : __ink_copy_struct(_p.visits), turns: _p == undefined ? {} : __ink_copy_struct(_p.turns) },
		errors: _st.errors == undefined ? undefined : __ink_copy_array(_st.errors), warnings: _st.warnings == undefined ? undefined : __ink_copy_array(_st.warnings),
		said: "", fresh: false, tags: [], tags_fresh: false };
}

function __ink_copy_struct(_a) {
	var _r = {};
	__ink_pour(_a, _r);
	return _r;
}

function __ink_pour(_from, _to) {
	var _k = variable_struct_get_names(_from), i;
	for (i = 0; i < array_length(_k); i++) _to[$ _k[i]] = _from[$ _k[i]];
}

/// What the running copy changed becomes real
function __ink_apply_patch(_s) {
	var _st = _s.st, _p = _st.patch, i;
	if (_p == undefined) return;
	var _k = variable_struct_get_names(_p.vars);
	for (i = 0; i < array_length(_k); i++) {
		if (!variable_struct_exists(_s.vars, _k[i])) array_push(_s.var_names, string_delete(_k[i], 1, 1));
		_s.vars[$ _k[i]] = _p.vars[$ _k[i]];
	}
	if (_s.changed != undefined) for (i = 0; i < array_length(_p.changed); i++) if (!array_contains(_s.changed, _p.changed[i])) array_push(_s.changed, _p.changed[i]);
	__ink_pour(_p.visits, _st.visits);
	__ink_pour(_p.turns, _st.turns);
	_st.patch = undefined;
}

function __ink_can(_st) { return __ink_el(_st).pc != undefined && _st.errors == undefined; }

function __ink_force_end(_s) {
	var _f = _s.st.flow;
	_f.cs.threads = __ink_new_calls(_s).threads;
	_f.choices = [];
	__ink_el(_s.st).pc = undefined;
	__ink_el(_s.st).pi = -1;
	_s.st.safe = true;
}

/// Notes an error or a warning with the place it happened. After an error the story can't go on by itself
function __ink_add_error(_s, _message, _warning = false) {
	var _st = _s.st, _el = __ink_el(_st);
	_message = "RUNTIME " + (_warning ? "WARNING" : "ERROR") + ": " + (_el.pc != undefined ? "(" + __ink_pointer_path(_el.pc, _el.pi) + "): " : "") + _message;
	if (_warning) {
		if (_st.warnings == undefined) _st.warnings = [];
		array_push(_st.warnings, _message);
	} else {
		if (_st.errors == undefined) _st.errors = [];
		array_push(_st.errors, _message);
		__ink_force_end(_s);
	}
}

/// Hands a message to the game: to its callback, or else to the output window. ink_errors and ink_warnings keep the last ones
function __ink_report(_s, _message, _warning) {
	var _list = _warning ? _s.warnings : _s.errors;
	if (array_length(_list) >= 100) array_delete(_list, 0, 1);
	array_push(_list, _message);
	if (_s.on_error != undefined) __ink_run(_s.on_error, [_message, _warning]);
	else show_debug_message("GMInk: " + _message);
}

// ------------------------------------------------------------------ visits

function __ink_visit_count(_s, _c) {
	if (!_c.visits) __ink_throw("Read count for target (" + (_c.name == undefined ? "" : _c.name) + " - on ) unknown.");
	var _st = _s.st, _n = undefined;
	if (_c.key == undefined) __ink_path_of(_c);
	if (_st.patch != undefined) _n = _st.patch.visits[$ _c.key];
	if (_n == undefined) _n = _st.visits[$ _c.key];
	return _n == undefined ? 0 : _n;
}

function __ink_turns_since(_s, _c) {
	if (!_c.turns) __ink_throw("TURNS_SINCE() for target (" + (_c.name == undefined ? "" : _c.name) + " - on ) unknown.");
	var _st = _s.st, _n = undefined;
	if (_c.key == undefined) __ink_path_of(_c);
	if (_st.patch != undefined) _n = _st.patch.turns[$ _c.key];
	if (_n == undefined) _n = _st.turns[$ _c.key];
	return _n == undefined ? -1 : _st.turn - _n;
}

function __ink_visit(_s, _c, _at_start) {
	if (_c.startonly && !_at_start) return;
	if (!_c.visits && !_c.turns) return;
	var _st = _s.st, _to = _st.patch == undefined ? _st : _st.patch;
	if (_c.key == undefined) __ink_path_of(_c);
	if (_c.visits) _to.visits[$ _c.key] = __ink_visit_count(_s, _c) + 1;
	if (_c.turns) _to.turns[$ _c.key] = _st.turn;
}

/// After a jump: counts every container that was entered by it
function __ink_visit_changed(_s) {
	var _st = _s.st, _el = __ink_el(_st), _th = __ink_thread(_st);
	if (_el.pc == undefined || _el.pi == -1) return;
	var _before = [], _c, _o = __ink_resolve(_el.pc, _el.pi), _first, _at_start = true;
	if (_o == undefined) return;
	if (_th.vc != undefined) {
		_c = __ink_resolve(_th.vc, _th.vi);
		if (_c == undefined || _c.t != __INK_T.CONTAINER) _c = _th.vc;
		while (_c != undefined) {
			array_push(_before, _c);
			_c = _c.parent;
		}
	}
	// the first step up starts at the piece pointed at, which may be the container itself when that is empty
	if (_o == _el.pc) {
		_first = _o.ix == 0;
		_c = _o.parent;
	} else {
		_first = _el.pi == 0;
		_c = _el.pc;
	}
	while (_c != undefined && (_c.startonly || !array_contains(_before, _c))) {
		if (!_first) _at_start = false;
		__ink_visit(_s, _c, _at_start);
		_first = _c.ix == 0;
		_c = _c.parent;
	}
}

// ------------------------------------------------------------------ variables

function __ink_is_global(_s, _key) {
	return variable_struct_exists(_s.vars, _key) || (_s.defaults != undefined && variable_struct_exists(_s.defaults, _key));
}

/// The value of a variable as it is kept, maybe a pointer to another one. _at: -1 anywhere, 0 global, above 0 in that element of the call stack
function __ink_get_raw(_s, _key, _at) {
	var _st = _s.st, _v = undefined, _els;
	if (_at <= 0) {
		if (_st.patch != undefined) _v = _st.patch.vars[$ _key];
		if (_v == undefined) _v = _s.vars[$ _key];
		if (_v == undefined && _s.defaults != undefined) _v = _s.defaults[$ _key];
		if (_v != undefined) return _v;
		_v = _s.item_by_name[$ _key];
		if (_v != undefined) {
			// always the same value, as in inkle's runtime: giving it to a variable twice isn't a change
			if (_v.alone == undefined) _v.alone = __ink_v_list(__ink_list_of(_v));
			return _v.alone;
		}
	}
	_els = __ink_thread(_st).els;
	if (_at == -1) _at = array_length(_els);
	if (_at < 1 || _at > array_length(_els)) return undefined;
	_v = _els[_at - 1].temps;
	return _v == undefined ? undefined : _v[$ _key];
}

function __ink_get(_s, _key, _at) {
	var _v = __ink_get_raw(_s, _key, _at);
	repeat (100) {
		if (_v == undefined || _v.t != __INK_T.POINTER) return _v;
		_v = __ink_get_raw(_s, _v.key, _v.ci);
	}
	return undefined;
}

function __ink_set_global(_s, _key, _name, _v) {
	var _p = _s.st.patch, _old = undefined;
	if (_p != undefined) _old = _p.vars[$ _key];
	if (_old == undefined) _old = _s.vars[$ _key];
	__ink_keep_origins(_old, _v);
	if (_p != undefined) _p.vars[$ _key] = _v;
	else {
		if (!variable_struct_exists(_s.vars, _key)) array_push(_s.var_names, _name);
		_s.vars[$ _key] = _v;
	}
	if (_v == _old) return;
	if (!_s.batch) __ink_tell_observers(_s, _name, _v);
	else if (_p != undefined) {
		if (!array_contains(_p.changed, _name)) array_push(_p.changed, _name);
	} else if (_s.changed != undefined && !array_contains(_s.changed, _name)) array_push(_s.changed, _name);
}

function __ink_tell_observers(_s, _name, _v) {
	var _o = _s.observers[$ __INK_KEY + _name], i;
	if (_o == undefined) return;
	_o = __ink_copy_array(_o);
	for (i = 0; i < array_length(_o); i++) __ink_run(_o[i], [_name, __ink_to_gml(_v)]);
}

function __ink_set_temp(_s, _key, _v, _isnew, _at) {
	var _els = __ink_thread(_s.st).els;
	if (_at == -1) _at = array_length(_els);
	if (_at < 1 || _at > array_length(_els)) __ink_throw("Could not find temporary variable to set: " + string_delete(_key, 1, 1));
	var _el = _els[_at - 1], _old = _el.temps == undefined ? undefined : _el.temps[$ _key];
	if (!_isnew && _old == undefined) __ink_throw("Could not find temporary variable to set: " + string_delete(_key, 1, 1));
	__ink_keep_origins(_old, _v);
	if (_el.temps == undefined) _el.temps = {};
	else if (_el.shared) _el.temps = __ink_copy_struct(_el.temps);
	_el.shared = false;
	_el.temps[$ _key] = _v;
}

function __ink_assign(_s, _ass, _v) {
	var _key = _ass.key, _name = _ass.name, _at = -1, _global;
	if (_ass.isnew) {
		_global = _ass.isglobal;
		if (_v.t == __INK_T.POINTER) {
			// a pointer to a pointer is no use after this function: point at the last one
			var _ci = _v.ci;
			if (_ci == -1) _ci = __ink_is_global(_s, _v.key) ? 0 : array_length(__ink_thread(_s.st).els) - 1;
			var _to = __ink_get_raw(_s, _v.key, _ci);
			_v = (_to != undefined && _to.t == __INK_T.POINTER) ? _to : { t: __INK_T.POINTER, v: _v.v, key: _v.key, ci: _ci };
		}
	} else {
		_global = __ink_is_global(_s, _key);
		repeat (100) {
			var _ptr = __ink_get_raw(_s, _key, _at);
			if (_ptr == undefined || _ptr.t != __INK_T.POINTER) break;
			_name = _ptr.v;
			_key = _ptr.key;
			_at = _ptr.ci;
			_global = _at == 0;
		}
	}
	if (_global) __ink_set_global(_s, _key, _name, _v);
	else __ink_set_temp(_s, _key, _v, _ass.isnew, _at);
}

// ------------------------------------------------------------------ output

/// Runs of spaces become one; none are left at the start and end of a line
function __ink_clean(_t) {
	if (string_pos("\t", _t) > 0) _t = string_replace_all(_t, "\t", " ");
	if (string_pos(" ", _t) == 0) return _t;
	while (string_pos("  ", _t) > 0) _t = string_replace_all(_t, "  ", " ");
	if (string_pos("\n", _t) > 0) _t = string_replace_all(string_replace_all(_t, " \n", "\n"), "\n ", "\n");
	if (string_char_at(_t, 1) == " ") _t = string_delete(_t, 1, 1);
	var _n = string_length(_t);
	return (_n > 0 && string_char_at(_t, _n) == " ") ? string_delete(_t, _n, 1) : _t;
}

function __ink_said(_st) {
	if (!_st.fresh) {
		var _out = _st.flow.out, _n = array_length(_out), i, _t = "", _tag = false, _o;
		for (i = 0; i < _n; i++) {
			_o = _out[i];
			if (_o.t == __INK_T.STRING) {
				if (!_tag) _t += _o.v;
			} else if (_o.t == __INK_T.CMD) {
				if (_o.c == __INK_C.TAG) _tag = true;
				else if (_o.c == __INK_C.TAG_END) _tag = false;
			}
		}
		_st.said = __ink_clean(_t);
		_st.fresh = true;
	}
	return _st.said;
}

function __ink_tags(_st) {
	if (!_st.tags_fresh) {
		var _out = _st.flow.out, _n = array_length(_out), i, _t = "", _tag = false, _o, _r = [];
		for (i = 0; i < _n; i++) {
			_o = _out[i];
			if (_o.t == __INK_T.CMD) {
				if (_o.c == __INK_C.TAG || _o.c == __INK_C.TAG_END) {
					if (_t != "" && (_tag || _o.c == __INK_C.TAG_END)) {
						array_push(_r, __ink_clean(_t));
						_t = "";
					}
					_tag = _o.c == __INK_C.TAG;
				}
			} else if (_tag) {
				if (_o.t == __INK_T.STRING) _t += _o.v;
			} else if (_o.t == __INK_T.TAG && _o.v != "") array_push(_r, _o.v);
		}
		if (_t != "") array_push(_r, __ink_clean(_t));
		_st.tags = _r;
		_st.tags_fresh = true;
	}
	return _st.tags;
}

function __ink_dirty(_st) {
	_st.fresh = false;
	_st.tags_fresh = false;
}

/// Adds to the text. Line ends at the start and end of a text become pieces of their own, so that glue can take them away
function __ink_say(_s, _o) {
	var _st = _s.st;
	__ink_dirty(_st);
	if (_o.t != __INK_T.STRING || _o.nl || string_pos("\n", _o.v) == 0) {
		__ink_say_one(_s, _st, _o);
		return;
	}
	var _t = _o.v, _n = string_length(_t), i, _c, _h1 = 0, _h2 = 0, _t1 = 0, _t2 = 0;
	for (i = 1; i <= _n; i++) {
		_c = string_char_at(_t, i);
		if (_c == "\n") {
			if (_h1 == 0) _h1 = i;
			_h2 = i;
		} else if (_c != " " && _c != "\t") break;
	}
	for (i = _n; i >= 1; i--) {
		_c = string_char_at(_t, i);
		if (_c == "\n") {
			if (_t2 == 0) _t2 = i;
			_t1 = i;
		} else if (_c != " " && _c != "\t") break;
	}
	if (_h1 == 0 && _t2 == 0) {
		__ink_say_one(_s, _st, _o);
		return;
	}
	var _start = 1, _end = _n + 1;    // the text between the line ends
	if (_h1 > 0) {
		if (_h1 > 1) __ink_say_one(_s, _st, __ink_v_string(string_copy(_t, 1, _h1 - 1)));
		__ink_say_one(_s, _st, _s.newline);
		_start = _h2 + 1;
	}
	if (_t2 > 0) _end = _t1;
	if (_end > _start) __ink_say_one(_s, _st, __ink_v_string(string_copy(_t, _start, _end - _start)));
	if (_t2 > 0 && _t1 > _h2) {
		__ink_say_one(_s, _st, _s.newline);
		if (_t2 < _n) __ink_say_one(_s, _st, __ink_v_string(string_copy(_t, _t2 + 1, _n - _t2)));
	}
}

function __ink_say_one(_s, _st, _o) {
	var _out = _st.flow.out, i, _p;
	if (_o.t == __INK_T.GLUE) {
		// glue takes the line ends before it away
		var _from = -1;
		for (i = array_length(_out) - 1; i >= 0; i--) {
			_p = _out[i];
			if (_p.t == __INK_T.CMD || (_p.t == __INK_T.STRING && !_p.nl && !_p.ws)) break;
			if (_p.t == __INK_T.STRING && _p.nl) _from = i;
		}
		if (_from >= 0) for (i = array_length(_out) - 1; i >= _from; i--) if (_out[i].t == __INK_T.STRING) array_delete(_out, i, 1);
	} else if (_o.t == __INK_T.STRING) {
		var _el = __ink_el(_st), _func = _el.type == __INK_PUSH.FUNC ? _el.out_start : -1, _glue = -1, _trim;
		for (i = array_length(_out) - 1; i >= 0; i--) {
			_p = _out[i];
			if (_p.t == __INK_T.GLUE) {
				_glue = i;
				break;
			}
			if (_p.t == __INK_T.CMD && _p.c == __INK_C.STR) {
				if (i >= _func) _func = -1;
				break;
			}
		}
		_trim = (_glue != -1 && _func != -1) ? min(_func, _glue) : (_glue != -1 ? _glue : _func);
		if (_trim != -1) {
			if (_o.nl) return;
			if (!_o.ws) {
				if (_glue > -1) {
					for (i = array_length(_out) - 1; i >= 0; i--) {
						if (_out[i].t == __INK_T.GLUE) array_delete(_out, i, 1);
						else if (_out[i].t == __INK_T.CMD) break;
					}
				}
				if (_func > -1) {
					var _els = __ink_thread(_st).els;
					for (i = array_length(_els) - 1; i >= 0; i--) {
						if (_els[i].type != __INK_PUSH.FUNC) break;
						_els[i].out_start = -1;
					}
				}
			}
		} else if (_o.nl) {
			if (__ink_ends_line(_st)) return;
			for (i = array_length(_out) - 1; i >= 0; i--) if (_out[i].t == __INK_T.STRING) break;
			if (i < 0) return;    // no line end before the first text
		}
	}
	array_push(_out, _o);
}

function __ink_ends_line(_st) {
	var _out = _st.flow.out, i, _o;
	for (i = array_length(_out) - 1; i >= 0; i--) {
		_o = _out[i];
		if (_o.t == __INK_T.CMD) return false;
		if (_o.t == __INK_T.STRING) {
			if (_o.nl) return true;
			if (!_o.ws) return false;
		}
	}
	return false;
}

function __ink_in_string(_st) {
	var _out = _st.flow.out, i;
	for (i = array_length(_out) - 1; i >= 0; i--) if (_out[i].t == __INK_T.CMD && _out[i].c == __INK_C.STR) return true;
	return false;
}

// ------------------------------------------------------------------ evaluation stack

function __ink_push(_s, _o) {
	if (_o.t == __INK_T.LIST) {
		// a list always knows the definitions of the lists it came from
		var _l = _o.v, _names = __ink_list_names(_l), i;
		if (_names != undefined) {
			_l.defs = [];
			for (i = 0; i < array_length(_names); i++) {
				var _d = _s.def_by_name[$ __INK_KEY + _names[i]];
				if (_d != undefined && !array_contains(_l.defs, _d)) array_push(_l.defs, _d);
			}
		}
	}
	array_push(_s.st.es, _o);
}

function __ink_pop(_s) {
	var _es = _s.st.es;
	if (array_length(_es) == 0) __ink_throw("trying to pop too many objects");
	return array_pop(_es);
}

// ------------------------------------------------------------------ running

/// Runs until a line of text is complete. _ms above 0: at most that long, then goes on with the next call
function __ink_continue(_s, _ms) {
	var _line = false, _foreign = undefined, _until = _ms > 0 ? real(get_timer()) + _ms * 1000 : infinity, _left = global.__ink_step_limit, _tell = undefined, i;
	_s.depth++;
	if (!_s.busy) {
		_s.busy = _ms > 0;
		_s.st.safe = false;
		_s.st.flow.out = [];
		__ink_dirty(_s.st);
		if (_s.depth == 1) {
			_s.batch = true;
			_s.changed = [];
		}
	} else if (_ms <= 0) _s.busy = false;
	_s.unsafe_seen = false;
	try {
		do {
			_line = __ink_single_step(_s);
			_left--;
			if (_left <= 0) __ink_throw("The story ran " + string(global.__ink_step_limit) + " steps without finishing a line. Does it go round in circles? (INK_STEP_LIMIT)");
		} until (_line || !__ink_can(_s.st) || (_s.busy && real(get_timer()) > _until));
	} catch (_e) {
		if (__ink_is_error(_e)) __ink_add_error(_s, _e.__ink_message);
		else _foreign = _e;
	}
	if (_foreign != undefined) {
		// a mistake in a function of the game: tidy up and let GameMaker show it
		_s.depth = 0;
		_s.busy = false;
		_s.batch = false;
		__ink_drop_snapshot(_s);
		throw _foreign;
	}
	if (_line || !__ink_can(_s.st)) {
		if (_s.snapshot != undefined) __ink_restore_snapshot(_s);
		var _st = _s.st;
		if (!__ink_can(_st)) {
			if (__ink_can_pop_thread(_st)) __ink_add_error(_s, "Thread available to pop, threads should always be flat by the end of evaluation?");
			if (array_length(_st.flow.choices) == 0 && !_st.safe) {
				if (__ink_can_pop_type(_st, __INK_PUSH.TUNNEL)) __ink_add_error(_s, "unexpectedly reached end of content. Do you need a '->->' to return from a tunnel?");
				else if (__ink_can_pop_type(_st, __INK_PUSH.FUNC)) __ink_add_error(_s, "unexpectedly reached end of content. Do you need a '~ return'?");
				else if (!__ink_can_pop(_st)) __ink_add_error(_s, "ran out of content. Do you need a '-> DONE' or '-> END'?");
				else __ink_add_error(_s, "unexpectedly reached end of content for unknown reason. Please debug compiler!");
			}
		}
		_st.safe = false;
		_s.unsafe_seen = false;
		if (_s.depth == 1) _tell = __ink_changed_variables(_s);
		_s.busy = false;
		__ink_event(_s, "continued", []);
	}
	_s.depth--;
	__ink_flush_errors(_s);
	if (_tell != undefined) for (i = 0; i < array_length(_tell); i++) __ink_tell_observers(_s, _tell[i].name, _tell[i].value);
}

function __ink_flush_errors(_s) {
	var _e = _s.st.errors, _w = _s.st.warnings, i;
	_s.st.errors = undefined;
	_s.st.warnings = undefined;
	if (_e != undefined) for (i = 0; i < array_length(_e); i++) __ink_report(_s, _e[i], false);
	if (_w != undefined) for (i = 0; i < array_length(_w); i++) __ink_report(_s, _w[i], true);
}

function __ink_event(_s, _name, _args) {
	var _f = _s.events[$ _name];
	if (_f != undefined) __ink_run(_f, _args);
}

/// Ends the time in which changes are only noted: [{ name, value }]
function __ink_changed_variables(_s) {
	var _r = [], i, _p = _s.st.patch, _names = _s.changed == undefined ? [] : _s.changed;
	_s.batch = false;
	if (_p != undefined) for (i = 0; i < array_length(_p.changed); i++) if (!array_contains(_names, _p.changed[i])) array_push(_names, _p.changed[i]);
	for (i = 0; i < array_length(_names); i++) {
		var _v = __ink_get_raw(_s, __INK_KEY + _names[i], 0);
		if (_v != undefined) array_push(_r, { name: _names[i], value: _v });
	}
	_s.changed = undefined;
	return _r;
}

function __ink_restore_snapshot(_s) {
	_s.st = _s.snapshot;
	_s.snapshot = undefined;
	__ink_apply_patch(_s);
}

function __ink_drop_snapshot(_s) {
	__ink_apply_patch(_s);
	_s.snapshot = undefined;
}

/// One step, and then: is the line over? A line end counts only when text follows it, because glue may still join the two.
/// So at a line end the state is kept, the story runs on, and goes back to there when more text comes. True: the line is complete
function __ink_single_step(_s) {
	__ink_step(_s);
	var _st = _s.st;
	if (!__ink_can(_st) && __ink_el(_st).type != __INK_PUSH.GAME) __ink_default_choice(_s);
	if (__ink_in_string(_st)) return false;
	if (_s.snapshot != undefined) {
		var _old = __ink_said(_s.snapshot), _new = __ink_said(_st), _told = array_length(__ink_tags(_s.snapshot)), _tnew = array_length(__ink_tags(_st)), _change = 0;
		var _lo = string_length(_old), _ln = string_length(_new);
		if (!(_told == _tnew && _old == _new && _lo > 0)) {
			if (!(_ln >= _lo && _lo > 0 && string_char_at(_new, _lo) == "\n")) _change = -1;
			else if (_tnew > _told) _change = 1;
			else if (_ln > _lo && !__ink_blank(string_delete(_new, 1, _lo))) _change = 1;
		}
		if (_change == 1 || _s.unsafe_seen) {
			__ink_restore_snapshot(_s);
			return true;
		}
		if (_change == -1) __ink_drop_snapshot(_s);
	}
	if (__ink_ends_line(_st)) {
		if (!__ink_can(_st)) __ink_drop_snapshot(_s);
		else if (_s.snapshot == undefined) {
			_s.snapshot = _st;
			_s.st = __ink_copy_state(_st);
		}
	}
	return false;
}

/// When nothing but a hidden choice (one without text) is left, the story takes it by itself
function __ink_default_choice(_s) {
	var _all = _s.st.flow.choices, i, _n = array_length(_all);
	if (_n == 0) return;
	for (i = 0; i < _n; i++) if (!_all[i].hidden) return;
	var _cs = _s.st.flow.cs, _choice = _all[0];
	_cs.threads = [_choice.thread];
	if (_s.snapshot != undefined) _cs.threads = [__ink_fork_thread(_cs)];    // the state that waits must keep its own
	__ink_choose_path(_s, _choice.target, false);
}

function __ink_choose_path(_s, _path, _turn = true) {
	var _st = _s.st;
	_st.flow.choices = [];
	var _p = __ink_place(_s, _path), _el = __ink_el(_st);
	_el.pc = _p.c;
	_el.pi = (_p.c != undefined && _p.i == -1) ? 0 : _p.i;
	if (_turn) _st.turn++;
	__ink_visit_changed(_s);
}

function __ink_step(_s) {
	var _st = _s.st, _el = __ink_el(_st), _c = _el.pc, _i = _el.pi, _o;
	if (_c == undefined) return;
	_o = __ink_resolve(_c, _i);
	while (_o != undefined && _o.t == __INK_T.CONTAINER) {
		__ink_visit(_s, _o, true);
		if (array_length(_o.content) == 0) break;
		_c = _o;
		_i = 0;
		_o = _c.content[0];
	}
	_el.pc = _c;
	_el.pi = _i;
	if (_o != undefined) {
		switch (_o.t) {
			case __INK_T.CONTAINER: break;
			case __INK_T.CMD:
				__ink_command(_s, _st, _o);
				break;
			case __INK_T.DIVERT:
				__ink_divert(_s, _st, _o);
				break;
			case __INK_T.NATIVE:
				var _es = _st.es, _p;
				if (array_length(_es) < _o.args) __ink_throw("trying to pop too many objects");
				if (_o.args == 2) {
					_p = [undefined, array_pop(_es)];
					_p[0] = array_pop(_es);
				} else _p = [array_pop(_es)];
				__ink_push(_s, __ink_native(_o, _p));
				break;
			case __INK_T.VARREF:
				var _v;
				if (_o.count) {
					if (_o.target == undefined) {
						_v = __ink_find_from(_s, _o, _o.name).obj;
						if (_v.t != __INK_T.CONTAINER) __ink_throw("Failed to find content at path '" + _o.name + "'");
						_o.target = _v;
					}
					_v = __ink_v_int(__ink_visit_count(_s, _o.target));
				} else {
					_v = __ink_get(_s, _o.key, -1);
					if (_v == undefined) {
						__ink_add_error(_s, "Variable not found: '" + _o.name + "'. Using default value of 0 (false). This can happen with temporary variables if the declaration hasn't yet been hit. Globals are always given a default value on load if a value doesn't exist in the save state.", true);
						_v = __ink_v_int(0);
					}
				}
				__ink_push(_s, _v);
				break;
			case __INK_T.VARASS:
				__ink_assign(_s, _o, __ink_pop(_s));
				break;
			case __INK_T.CHOICE:
				var _choice = __ink_offer(_s, _o);
				if (_choice != undefined) array_push(_st.flow.choices, _choice);
				break;
			default:
				if (_o.t == __INK_T.POINTER && _o.ci == -1) {
					var _here = _el.temps != undefined && variable_struct_exists(_el.temps, _o.key);
					_o = { t: __INK_T.POINTER, v: _o.v, key: _o.key, ci: _here ? array_length(__ink_thread(_st).els) : 0 };
				}
				if (_el.ev) __ink_push(_s, _o);
				else __ink_say(_s, _o);
		}
		if (__ink_el(_st).pc == undefined) return;    // the story ended here
	}
	__ink_next(_s, _st);
	if (_o != undefined && _o.t == __INK_T.CMD && _o.c == __INK_C.THREAD) {
		var _cs = _st.flow.cs;
		array_push(_cs.threads, __ink_fork_thread(_cs));
	}
}

/// Moves on to the next piece of content, or to where a divert points
function __ink_next(_s, _st) {
	while (true) {    // each round but the last leaves an element or a thread
		var _el = __ink_el(_st), _th = __ink_thread(_st);
		_th.vc = _el.pc;
		_th.vi = _el.pi;
		if (_st.dc != undefined) {
			_el.pc = _st.dc;
			_el.pi = _st.di;
			_st.dc = undefined;
			_st.di = -1;
			__ink_visit_changed(_s);
			return;
		}
		// the next one here, or after the container this one is in, and so on
		var _c = _el.pc, _i = _el.pi + 1;
		while (_c != undefined && _i >= array_length(_c.content)) {
			if (_c.parent == undefined || _c.ix < 0) _c = undefined;
			else {
				_i = _c.ix + 1;
				_c = _c.parent;
			}
		}
		_el.pc = _c;
		_el.pi = _c == undefined ? -1 : _i;
		if (_c != undefined) return;
		if (__ink_can_pop_type(_st, __INK_PUSH.FUNC)) {
			__ink_pop_call(_st);
			if (__ink_el(_st).ev) __ink_push(_s, __ink_word("void"));    // the function returned nothing
		} else if (__ink_can_pop_thread(_st)) array_pop(_st.flow.cs.threads);
		else {
			__ink_try_exit(_st);
			return;
		}
		if (__ink_el(_st).pc == undefined) return;
	}
}

/// At the end of a function that the game called
function __ink_try_exit(_st) {
	var _el = __ink_el(_st);
	if (_el.type != __INK_PUSH.GAME) return false;
	_el.pc = undefined;
	_el.pi = -1;
	_st.safe = true;
	return true;
}

function __ink_divert(_s, _st, _o) {
	if (_o.cond && !__ink_is_true(__ink_pop(_s))) return;
	if (_o.isvar) {
		var _v = __ink_get(_s, _o.key, -1);
		if (_v == undefined) __ink_throw("Tried to divert using a target from a variable that could not be found (" + _o.raw + ")");
		if (_v.t != __INK_T.TARGET) {
			__ink_throw("Tried to divert to a target from a variable, but the variable (" + _o.raw + ") didn't contain a divert target, it "
				+ ((_v.t == __INK_T.INT && _v.v == 0) ? "was empty/null (the value 0)." : "contained '" + __ink_text(_v) + "'."));
		}
		var _p = __ink_place(_s, _v.v);
		_st.dc = _p.c;
		_st.di = _p.i;
	} else if (_o.ext) {
		__ink_call_external(_s, _st, _o.raw, _o.args);
		return;
	} else {
		if (!_o.found) {
			var _f = __ink_find_from(_s, _o, _o.raw), _parts = __ink_path(_s, _o.raw).parts, _n = array_length(_parts);
			if (_n > 0 && is_real(_parts[_n - 1])) {
				_o.pc = _f.parent;
				_o.pi = _parts[_n - 1];
			} else if (_f.obj.t == __INK_T.CONTAINER) {
				_o.pc = _f.obj;
				_o.pi = 0;
			}
			_o.found = true;
		}
		_st.dc = _o.pc;
		_st.di = _o.pi;
	}
	if (_o.push) __ink_push_call(_st, _o.type, 0, array_length(_st.flow.out));
	if (_st.dc == undefined) __ink_throw("Divert resolution failed: " + _o.raw);
}

function __ink_is_true(_v) { return _v.t <= __INK_T.POINTER && __ink_truthy(_v); }

function __ink_call_external(_s, _st, _name, _args) {
	var _f = _s.externals[$ __INK_KEY + _name], _list = [], _r;
	if (_f != undefined && !_f.ahead) {
		if (__ink_in_string(_st)) {
			__ink_throw("External function " + _name + " could not be called because 1) it wasn't marked as lookaheadSafe when BindExternalFunction was called and 2) the story is in the middle of string generation, either because choice text is being generated, or because you have ink like \"hello {func()}\". You can work around this by generating the result of your function into a temporary variable before the string or choice gets generated: ~ temp x = " + _name + "()");
		}
		if (_s.snapshot != undefined) {    // the line may be over already: stop before the call, and make it with the next line
			_s.unsafe_seen = true;
			return;
		}
	}
	if (_f == undefined) {
		if (!_s.fallbacks) __ink_throw("Trying to call EXTERNAL function '" + _name + "' which has not been bound (and ink fallbacks disabled).");
		_f = _s.root.named[$ __INK_KEY + _name];
		if (_f == undefined) __ink_throw("Trying to call EXTERNAL function '" + _name + "' which has not been bound, and fallback ink function could not be found.");
		__ink_push_call(_st, __INK_PUSH.FUNC, 0, array_length(_st.flow.out));
		_st.dc = _f;
		_st.di = 0;
		return;
	}
	repeat (_args) array_insert(_list, 0, __ink_to_gml(__ink_pop(_s)));
	_r = __ink_run(_f.call, _list);
	if (_r == undefined) _r = __ink_word("void");
	else {
		var _v = __ink_from_gml(_r);
		if (_v == undefined) __ink_throw("Could not create ink value from what the external function '" + _name + "' returned: " + typeof(_r));
		_r = _v;
	}
	__ink_push(_s, _r);
}

function __ink_push_text_and_tags(_s, _tags) {
	var _es = _s.st.es, _t = __ink_pop(_s);
	while (array_length(_es) > 0 && _es[array_length(_es) - 1].t == __INK_T.TAG) array_insert(_tags, 0, array_pop(_es).v);
	return __ink_text(_t);
}

/// The choice at this point, or undefined when it isn't offered now
function __ink_offer(_s, _o) {
	var _show = true, _start = "", _only = "", _tags = [], _t, _a, _b;
	if (_o.cond) _show = __ink_is_true(__ink_pop(_s));
	if (_o.only) _only = __ink_push_text_and_tags(_s, _tags);
	if (_o.start) _start = __ink_push_text_and_tags(_s, _tags);
	if (_o.target == undefined) {
		var _f = __ink_find_from(_s, _o, _o.raw);
		if (_f.obj.t != __INK_T.CONTAINER) __ink_throw("Failed to find content at path '" + _o.raw + "'");
		_o.target = _f.obj;
		_o.target_path = __ink_path(_s, _o.raw).rel ? __ink_path_of(_o.target) : _o.raw;
		_o.path = __ink_pointer_path(_o.parent, _o.ix);
	}
	if (_o.once && __ink_visit_count(_s, _o.target) > 0) _show = false;
	if (!_show) return undefined;
	_t = _start + _only;
	_a = 1;
	_b = string_length(_t);
	while (_a <= _b && (string_char_at(_t, _a) == " " || string_char_at(_t, _a) == "\t")) _a++;
	while (_b >= _a && (string_char_at(_t, _b) == " " || string_char_at(_t, _b) == "\t")) _b--;
	return { text: string_copy(_t, _a, _b - _a + 1), tags: _tags, index: 0, source: _o.path, target: _o.target_path, hidden: _o.hidden, num: 0,
		thread: __ink_fork_thread(_s.st.flow.cs) };
}

function __ink_command(_s, _st, _o) {
	var _el = __ink_el(_st), _out = _st.flow.out, i, _v, _w, _t, _p;
	switch (_o.c) {
		case __INK_C.EV:
			if (_el.ev) __ink_throw("Already in expression evaluation?");
			_el.ev = true;
			break;
		case __INK_C.EV_END:
			if (!_el.ev) __ink_throw("Not in expression evaluation mode");
			_el.ev = false;
			break;
		case __INK_C.OUT:
			if (array_length(_st.es) > 0) {
				_v = array_pop(_st.es);
				if (_v.t != __INK_T.VOID) __ink_say(_s, __ink_v_string(__ink_text(_v)));
			}
			break;
		case __INK_C.NOP: break;
		case __INK_C.DU:
			_v = __ink_pop(_s);
			__ink_push(_s, _v);
			__ink_push(_s, _v);
			break;
		case __INK_C.POP: __ink_pop(_s); break;
		case __INK_C.RET: case __INK_C.TUNNEL_RET:
			var _type = _o.c == __INK_C.RET ? __INK_PUSH.FUNC : __INK_PUSH.TUNNEL, _over = undefined;
			if (_type == __INK_PUSH.TUNNEL) {
				_v = __ink_pop(_s);
				if (_v.t == __INK_T.TARGET) _over = _v.v;    // ->-> somewhere else
				else if (_v.t != __INK_T.VOID) __ink_throw("Expected void if ->-> doesn't override target");
			}
			if (__ink_try_exit(_st)) break;
			if (_el.type != _type || !__ink_can_pop(_st)) {
				_w = ["tunnel onwards statement (->->)", "function return statement (~ return)"];
				__ink_throw("Found " + _w[_type] + ", when expected " + (__ink_can_pop(_st) ? _w[_el.type] : "end of flow (-> END or choice)"));
			}
			__ink_pop_call(_st);
			if (_over != undefined) {
				_p = __ink_place(_s, _over);
				_st.dc = _p.c;
				_st.di = _p.i;
			}
			break;
		case __INK_C.STR:
			__ink_say(_s, _o);
			if (!_el.ev) __ink_throw("Expected to be in an expression when evaluating a string");
			_el.ev = false;
			break;
		case __INK_C.TAG: __ink_say(_s, _o); break;
		case __INK_C.TAG_END:
			if (!__ink_in_string(_st)) {
				__ink_say(_s, _o);
				break;
			}
			// inside a choice: the tag goes with the text of the choice
			for (i = array_length(_out) - 1; i >= 0; i--) {
				if (_out[i].t != __INK_T.CMD) continue;
				if (_out[i].c == __INK_C.TAG) break;
				__ink_throw("Unexpected ControlCommand while extracting tag from choice");
			}
			_t = "";
			for (_p = max(i, 0); _p < array_length(_out); _p++) if (_out[_p].t == __INK_T.STRING) _t += _out[_p].v;
			array_resize(_out, max(i, 0));
			__ink_dirty(_st);
			__ink_push(_s, { t: __INK_T.TAG, v: __ink_clean(_t) });
			break;
		case __INK_C.STR_END:
			for (i = array_length(_out) - 1; i >= 0; i--) if (_out[i].t == __INK_T.CMD && _out[i].c == __INK_C.STR) break;
			_t = "";
			_w = [];
			for (_p = max(i, 0); _p < array_length(_out); _p++) {
				if (_out[_p].t == __INK_T.STRING) _t += _out[_p].v;
				else if (_out[_p].t == __INK_T.TAG) array_push(_w, _out[_p]);
			}
			array_resize(_out, max(i, 0));
			__ink_dirty(_st);
			for (i = 0; i < array_length(_w); i++) __ink_say(_s, _w[i]);
			_el.ev = true;
			__ink_push(_s, __ink_v_string(_t));
			break;
		case __INK_C.CHOICES: __ink_push(_s, __ink_v_int(array_length(_st.flow.choices))); break;
		case __INK_C.TURN: __ink_push(_s, __ink_v_int(_st.turn + 1)); break;
		case __INK_C.TURNS: case __INK_C.READC:
			_v = __ink_pop(_s);
			if (_v.t != __INK_T.TARGET) {
				__ink_throw("TURNS_SINCE expected a divert target (knot, stitch, label name), but saw " + __ink_text(_v)
					+ (_v.t == __INK_T.INT ? ". Did you accidentally pass a read count ('knot_name') instead of a target ('-> knot_name')?" : ""));
			}
			_p = __ink_path(_s, _v.v).parts;
			_p = __ink_find(_s.root, _p, 0, array_length(_p));
			if (_p.approx || _p.obj.t != __INK_T.CONTAINER) {
				__ink_add_error(_s, "Failed to find container for " + (_o.c == __INK_C.TURNS ? "TurnsSince" : "ReadCount") + " lookup at " + _v.v, true);
				__ink_push(_s, __ink_v_int(_o.c == __INK_C.TURNS ? -1 : 0));
			} else __ink_push(_s, __ink_v_int(_o.c == __INK_C.TURNS ? __ink_turns_since(_s, _p.obj) : __ink_visit_count(_s, _p.obj)));
			break;
		case __INK_C.RND:
			_w = __ink_pop(_s);
			_v = __ink_pop(_s);
			if (_v.t != __INK_T.INT) __ink_throw("Invalid value for minimum parameter of RANDOM(min, max)");
			if (_w.t != __INK_T.INT) __ink_throw("Invalid value for maximum parameter of RANDOM(min, max)");
			_p = _w.v - _v.v + 1;
			if (_p > 2147483647 || _p < -2147483648) __ink_throw("RANDOM was called with a range that exceeds the size that ink numbers can use.");
			if (_p <= 0) __ink_throw("RANDOM was called with minimum as " + string(_v.v) + " and maximum as " + string(_w.v) + ". The maximum must be larger");
			_t = __ink_random_next(__ink_random_new(__ink_wrap(_st.seed + _st.rnd)));
			__ink_push(_s, __ink_v_int(__ink_wrap((_t mod _p) + _v.v)));
			_st.rnd = _t;
			break;
		case __INK_C.SRND:
			_v = __ink_pop(_s);
			if (_v.t != __INK_T.INT) __ink_throw("Invalid value passed to SEED_RANDOM");
			_st.seed = _v.v;
			_st.rnd = 0;
			__ink_push(_s, __ink_word("void"));
			break;
		case __INK_C.VISIT: __ink_push(_s, __ink_v_int(__ink_visit_count(_s, _el.pc) - 1)); break;
		case __INK_C.SEQ: __ink_push(_s, __ink_v_int(__ink_shuffle(_s, _st, _el.pc))); break;
		case __INK_C.THREAD: break;    // the step makes it, once the place has moved on
		case __INK_C.DONE:
			if (__ink_can_pop_thread(_st)) array_pop(_st.flow.cs.threads);
			else {
				_st.safe = true;
				_el.pc = undefined;
				_el.pi = -1;
			}
			break;
		case __INK_C.END: __ink_force_end(_s); break;
		case __INK_C.LIST_INT:
			_v = __ink_pop(_s);
			_w = __ink_pop(_s);
			if (_v.t != __INK_T.INT) __ink_throw("Passed non-integer when creating a list element from a numerical value.");
			_p = _w.t == __INK_T.STRING ? _s.def_by_name[$ __INK_KEY + _w.v] : undefined;
			if (_p == undefined) __ink_throw("Failed to find LIST called " + __ink_text(_w));
			_t = undefined;
			for (i = 0; i < array_length(_p.items); i++) {
				if (_p.items[i].value != _v.v) continue;
				_t = _p.items[i];
				break;
			}
			__ink_push(_s, __ink_v_list(__ink_list_of(_t)));
			break;
		case __INK_C.RANGE:
			_w = __ink_pop(_s);
			_v = __ink_pop(_s);
			_t = __ink_pop(_s);
			if (_t.t != __INK_T.LIST || _v.t > __INK_T.POINTER || _w.t > __INK_T.POINTER) __ink_throw("Expected list, minimum and maximum for LIST_RANGE");
			__ink_push(_s, __ink_v_list(__ink_list_range(_t.v, _v, _w)));
			break;
		case __INK_C.LRND:
			_v = __ink_pop(_s);
			if (_v.t != __INK_T.LIST) __ink_throw("Expected list for LIST_RANDOM");
			_p = undefined;
			i = array_length(_v.v.items);
			if (i > 0) {
				_t = __ink_random_next(__ink_random_new(__ink_wrap(_st.seed + _st.rnd)));
				_p = _v.v.items[_t mod i];
				_st.rnd = _t;
			}
			__ink_push(_s, __ink_v_list(__ink_list_of(_p)));
			break;
	}
}

/// Which part of a shuffle comes now: the same row every time for the same seed, place and round
function __ink_shuffle(_s, _st, _c) {
	var _num = __ink_pop(_s), _seen = __ink_pop(_s), i, _pool = [], _pick = 0;
	if (_num.t != __INK_T.INT || _num.v <= 0) __ink_throw("expected number of elements in sequence for shuffle index");
	if (_c.hash < 0) {
		var _p = __ink_path_of(_c), _u;
		_c.hash = 0;
		for (i = 1; i <= string_length(_p); i++) {
			_u = string_ord_at(_p, i);
			_c.hash += _u < 65536 ? _u : 55296 + ((_u - 65536) div 1024) + 56320 + ((_u - 65536) mod 1024);
		}
	}
	var _round = _seen.v div _num.v, _turn = _seen.v mod _num.v, _r = __ink_random_new(__ink_wrap(_c.hash + _round + _st.seed));
	for (i = 0; i < _num.v; i++) array_push(_pool, i);
	for (i = 0; i <= _turn; i++) {
		var _at = __ink_random_next(_r) mod array_length(_pool);
		_pick = _pool[_at];
		array_delete(_pool, _at, 1);
	}
	return _pick;
}
