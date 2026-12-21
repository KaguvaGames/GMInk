// GMInk: saved states, in the same JSON that inkle's runtimes write and read (save version 10).
// Internal: a game uses ink_save and ink_restore.
// Follows inkle's own runtime (C#, MIT licence): see LICENSE-THIRD-PARTY.txt.

#macro __INK_SAVE_VERSION 10
#macro __INK_FORMAT_VERSION 21

// ------------------------------------------------------------------ writing

function __ink_w(_b, _text) { buffer_write(_b, buffer_text, _text); }

function __ink_w_string(_b, _text) {
	if (string_pos("\\", _text) > 0) _text = string_replace_all(_text, "\\", "\\\\");
	if (string_pos("\"", _text) > 0) _text = string_replace_all(_text, "\"", "\\\"");
	if (string_pos("\n", _text) > 0) _text = string_replace_all(_text, "\n", "\\n");
	if (string_pos("\t", _text) > 0) _text = string_replace_all(_text, "\t", "\\t");
	if (string_pos("\r", _text) > 0) _text = string_replace_all(_text, "\r", "");
	buffer_write(_b, buffer_text, "\"" + _text + "\"");
}

function __ink_w_object(_b, _o) {
	switch (_o.t) {
		case __INK_T.BOOL: __ink_w(_b, _o.v ? "true" : "false"); return;
		case __INK_T.INT: __ink_w(_b, __ink_int_text(_o.v)); return;
		case __INK_T.FLOAT:
			if (is_nan(_o.v)) __ink_w(_b, "0.0");
			else if (is_infinity(_o.v)) __ink_w(_b, _o.v > 0 ? "3.4E+38" : "-3.4E+38");
			else {
				var _f = __ink_float_text(_o.v);
				__ink_w(_b, (string_pos(".", _f) > 0 || string_pos("E", _f) > 0) ? _f : _f + ".0");
			}
			return;
		case __INK_T.STRING:
			if (_o.nl) __ink_w(_b, "\"\\n\"");
			else __ink_w_string(_b, "^" + _o.v);
			return;
		case __INK_T.TARGET:
			__ink_w(_b, "{\"^->\":");
			__ink_w_string(_b, _o.v);
			__ink_w(_b, "}");
			return;
		case __INK_T.POINTER:
			__ink_w(_b, "{\"^var\":");
			__ink_w_string(_b, _o.v);
			__ink_w(_b, ",\"ci\":" + string(_o.ci) + "}");
			return;
		case __INK_T.TAG:
			__ink_w(_b, "{\"#\":");
			__ink_w_string(_b, _o.v);
			__ink_w(_b, "}");
			return;
		case __INK_T.LIST:
			var _l = _o.v, i, _n = array_length(_l.items);
			__ink_w(_b, "{\"list\":{");
			for (i = 0; i < _n; i++) __ink_w(_b, (i > 0 ? ",\"" : "\"") + _l.items[i].full + "\":" + string(_l.items[i].value));
			__ink_w(_b, "}");
			if (_n == 0 && _l.names != undefined && array_length(_l.names) > 0) {
				__ink_w(_b, ",\"origins\":[");
				for (i = 0; i < array_length(_l.names); i++) __ink_w(_b, (i > 0 ? ",\"" : "\"") + _l.names[i] + "\"");
				__ink_w(_b, "]");
			}
			__ink_w(_b, "}");
			return;
		case __INK_T.GLUE: case __INK_T.VOID: case __INK_T.CMD: case __INK_T.NATIVE: __ink_w(_b, "\"" + _o.word + "\""); return;
	}
	__ink_throw("Failed to write runtime object to JSON");
}

function __ink_w_objects(_b, _a) {
	__ink_w(_b, "[");
	for (var i = 0; i < array_length(_a); i++) {
		if (i > 0) __ink_w(_b, ",");
		__ink_w_object(_b, _a[i]);
	}
	__ink_w(_b, "]");
}

/// Names with values, or with whole numbers (_numbers), in alphabetical order: the same state always gives the same text
function __ink_w_struct(_b, _a, _numbers) {
	var _k = variable_struct_get_names(_a), i;
	array_sort(_k, true);
	__ink_w(_b, "{");
	for (i = 0; i < array_length(_k); i++) {
		if (i > 0) __ink_w(_b, ",");
		__ink_w_string(_b, string_delete(_k[i], 1, 1));
		__ink_w(_b, ":");
		if (_numbers) __ink_w(_b, string(_a[$ _k[i]]));
		else __ink_w_object(_b, _a[$ _k[i]]);
	}
	__ink_w(_b, "}");
}

function __ink_w_thread(_b, _t) {
	var i, _n = array_length(_t.els);
	__ink_w(_b, "{\"callstack\":[");
	for (i = 0; i < _n; i++) {
		var _e = _t.els[i];
		__ink_w(_b, i > 0 ? ",{" : "{");
		if (_e.pc != undefined) {
			__ink_w(_b, "\"cPath\":");
			__ink_w_string(_b, __ink_path_of(_e.pc));
			__ink_w(_b, ",\"idx\":" + string(_e.pi) + ",");
		}
		__ink_w(_b, "\"exp\":" + (_e.ev ? "true" : "false") + ",\"type\":" + string(_e.type));
		if (_e.temps != undefined && variable_struct_names_count(_e.temps) > 0) {
			__ink_w(_b, ",\"temp\":");
			__ink_w_struct(_b, _e.temps, false);
		}
		__ink_w(_b, "}");
	}
	__ink_w(_b, "],\"threadIndex\":" + string(_t.num));
	if (_t.vc != undefined) {
		var _o = __ink_resolve(_t.vc, _t.vi);
		__ink_w(_b, ",\"previousContentObject\":");
		__ink_w_string(_b, (_o != undefined && _o.t == __INK_T.CONTAINER) ? __ink_path_of(_o) : __ink_pointer_path(_t.vc, _t.vi));
	}
	__ink_w(_b, "}");
}

function __ink_w_flow(_b, _f) {
	var i, _any = false, _n = array_length(_f.cs.threads);
	__ink_w(_b, "{\"callstack\":{\"threads\":[");
	for (i = 0; i < _n; i++) {
		if (i > 0) __ink_w(_b, ",");
		__ink_w_thread(_b, _f.cs.threads[i]);
	}
	__ink_w(_b, "],\"threadCounter\":" + string(_f.cs.counter) + "},\"outputStream\":");
	__ink_w_objects(_b, _f.out);
	// a choice goes on in the thread that made it: written here when that one is over
	for (i = 0; i < array_length(_f.choices); i++) {
		var _c = _f.choices[i];
		_c.num = _c.thread.num;
		if (__ink_thread_numbered(_f.cs, _c.num) != undefined) continue;
		__ink_w(_b, (_any ? ",\"" : ",\"choiceThreads\":{\"") + string(_c.num) + "\":");
		_any = true;
		__ink_w_thread(_b, _c.thread);
	}
	__ink_w(_b, (_any ? "}" : "") + ",\"currentChoices\":[");
	for (i = 0; i < array_length(_f.choices); i++) {
		var _d = _f.choices[i], k;
		__ink_w(_b, i > 0 ? ",{\"text\":" : "{\"text\":");
		__ink_w_string(_b, _d.text);
		__ink_w(_b, ",\"index\":" + string(_d.index) + ",\"originalChoicePath\":");
		__ink_w_string(_b, _d.source);
		__ink_w(_b, ",\"originalThreadIndex\":" + string(_d.num) + ",\"targetPath\":");
		__ink_w_string(_b, _d.target);
		if (array_length(_d.tags) > 0) {
			__ink_w(_b, ",\"tags\":[");
			for (k = 0; k < array_length(_d.tags); k++) {
				if (k > 0) __ink_w(_b, ",");
				__ink_w_string(_b, _d.tags[k]);
			}
			__ink_w(_b, "]");
		}
		__ink_w(_b, "}");
	}
	__ink_w(_b, "]}");
}

function __ink_same_value(_a, _b) {
	if (_a == _b) return true;
	if (_a.t != _b.t) return false;
	switch (_a.t) {
		case __INK_T.LIST: return __ink_list_equals(_a.v, _b.v);
		case __INK_T.FLOAT: return !is_nan(_a.v) && !is_nan(_b.v) && sign(_a.v - _b.v) == 0;
		case __INK_T.BOOL: return (_a.v ? 1 : 0) == (_b.v ? 1 : 0);
	}
	return _a.v == _b.v;
}

function __ink_state_to_text(_s) {
	var _st = _s.st, _b = buffer_create(4096, buffer_grow, 1), i, _k, _first = true, _error = undefined, _text = "";
	try {
		__ink_w(_b, "{\"flows\":{");
		if (_st.flows == undefined) {
			__ink_w_string(_b, _st.flow.name);
			__ink_w(_b, ":");
			__ink_w_flow(_b, _st.flow);
		} else {
			for (i = 0; i < array_length(_st.flows); i++) {
				if (i > 0) __ink_w(_b, ",");
				__ink_w_string(_b, _st.flows[i].name);
				__ink_w(_b, ":");
				__ink_w_flow(_b, _st.flows[i]);
			}
		}
		__ink_w(_b, "},\"currentFlowName\":");
		__ink_w_string(_b, _st.flow.name);
		// only the variables that changed since the start
		__ink_w(_b, ",\"variablesState\":{");
		for (i = 0; i < array_length(_s.var_names); i++) {
			_k = __INK_KEY + _s.var_names[i];
			var _start = _s.defaults == undefined ? undefined : _s.defaults[$ _k];
			if (_start != undefined && __ink_same_value(_s.vars[$ _k], _start)) continue;
			if (!_first) __ink_w(_b, ",");
			_first = false;
			__ink_w_string(_b, _s.var_names[i]);
			__ink_w(_b, ":");
			__ink_w_object(_b, _s.vars[$ _k]);
		}
		__ink_w(_b, "},\"evalStack\":");
		__ink_w_objects(_b, _st.es);
		if (_st.dc != undefined) {
			__ink_w(_b, ",\"currentDivertTarget\":");
			__ink_w_string(_b, __ink_pointer_path(_st.dc, _st.di));
		}
		__ink_w(_b, ",\"visitCounts\":");
		__ink_w_struct(_b, _st.visits, true);
		__ink_w(_b, ",\"turnIndices\":");
		__ink_w_struct(_b, _st.turns, true);
		__ink_w(_b, ",\"turnIdx\":" + string(_st.turn) + ",\"storySeed\":" + __ink_int_text(_st.seed) + ",\"previousRandom\":" + __ink_int_text(_st.rnd)
			+ ",\"inkSaveVersion\":" + string(__INK_SAVE_VERSION) + ",\"inkFormatVersion\":" + string(__INK_FORMAT_VERSION) + "}");
		buffer_write(_b, buffer_u8, 0);
		buffer_seek(_b, buffer_seek_start, 0);
		_text = buffer_read(_b, buffer_string);
	} catch (_e) { _error = _e; }
	buffer_delete(_b);
	if (_error != undefined) throw _error;
	return _text;
}

// ------------------------------------------------------------------ reading

/// A part of a saved object; stops when it is missing and there is no other value for it
function __ink_j(_j, _name, _else = undefined) {
	if (!is_struct(_j) || !variable_struct_exists(_j, "m")) __ink_throw("ink save format incorrect, can't load.");
	var _v = _j.m[$ __INK_KEY + _name];
	if (_v == undefined) _v = _else;
	if (_v == undefined) __ink_throw("ink save format incorrect, can't load: no \"" + _name + "\".");
	return _v;
}

function __ink_j_number(_j, _name, _else = undefined) {
	var _v = __ink_j(_j, _name, _else);
	if (!is_real(_v)) __ink_throw("ink save format incorrect, can't load: \"" + _name + "\" isn't a whole number.");
	return _v;
}

function __ink_j_array(_j, _name) {
	var _v = __ink_j(_j, _name);
	if (!is_array(_v)) __ink_throw("ink save format incorrect, can't load: \"" + _name + "\" isn't a list.");
	return _v;
}

function __ink_from_json(_s, _v) {
	if (is_bool(_v)) return __ink_v_bool(_v);
	if (is_real(_v)) return __ink_v_int(_v);
	if (is_string(_v)) {
		if (string_char_at(_v, 1) == "^") return __ink_v_string(string_delete(_v, 1, 1));
		if (_v == "\n") return _s.newline;
		var _w = __ink_word(_v);
		if (_w != undefined) return _w;
	}
	if (is_struct(_v)) {
		if (variable_struct_exists(_v, "t")) return _v;    // a float
		var i, _n = array_length(_v.k), _vals = array_create(_n);
		for (i = 0; i < _n; i++) _vals[i] = _v.m[$ __INK_KEY + _v.k[i]];
		var _o = __ink_make_object(_s, _v.k, _vals, _s.root);
		if (_o.t <= __INK_T.POINTER || _o.t == __INK_T.TAG) return _o;
	}
	__ink_throw("ink save format incorrect, can't load: there is a value of an unknown kind.");
}

function __ink_from_json_list(_s, _a) {
	var _r = [], i;
	for (i = 0; i < array_length(_a); i++) array_push(_r, __ink_from_json(_s, _a[i]));
	return _r;
}

function __ink_thread_from_json(_s, _j) {
	var _t = { els: [], num: __ink_j_number(_j, "threadIndex"), vc: undefined, vi: -1 }, _a = __ink_j_array(_j, "callstack"), i, k;
	for (i = 0; i < array_length(_a); i++) {
		var _e = _a[i], _el = __ink_element(__ink_j_number(_e, "type"), undefined, -1), _path = __ink_j(_e, "cPath", ""), _temps = __ink_j(_e, "temp", false);
		if (variable_struct_exists(_e.m, __INK_KEY + "cPath")) {
			var _parts = __ink_path(_s, _path).parts, _f = __ink_find(_s.root, _parts, 0, array_length(_parts));
			_el.pc = _f.obj.t == __INK_T.CONTAINER ? _f.obj : undefined;
			_el.pi = __ink_j_number(_e, "idx");
			if (_f.approx) {
				array_push(_s.load_warnings, "When loading state, exact internal story location couldn't be found: '" + _path + "'"
					+ (_el.pc != undefined ? ", so it was approximated to '" + __ink_path_of(_el.pc) + "' to recover." : " and it may not be recoverable.")
					+ " Has the story changed since this save data was created?");
			}
		}
		_el.ev = __ink_j(_e, "exp") ? true : false;
		if (is_struct(_temps)) {
			_el.temps = {};
			for (k = 0; k < array_length(_temps.k); k++) _el.temps[$ __INK_KEY + _temps.k[k]] = __ink_from_json(_s, _temps.m[$ __INK_KEY + _temps.k[k]]);
		}
		array_push(_t.els, _el);
	}
	if (array_length(_t.els) == 0) __ink_throw("ink save format incorrect, can't load: an empty call stack.");
	if (variable_struct_exists(_j.m, __INK_KEY + "previousContentObject")) {
		var _prev = __ink_soft_place(_s, __ink_j(_j, "previousContentObject"));
		_t.vc = _prev.c;
		_t.vi = _prev.i;
	}
	return _t;
}

/// Like __ink_place, for a place that may be gone since the save was made
function __ink_soft_place(_s, _path) {
	var _parts = __ink_path(_s, _path).parts, _n = array_length(_parts), _r = { c: undefined, i: -1 }, _index = _n > 0 && is_real(_parts[_n - 1]);
	var _f = __ink_find(_s.root, _parts, 0, _index ? _n - 1 : _n);
	if (_n == 0 || _f.approx || _f.obj.t != __INK_T.CONTAINER) return _r;
	_r.c = _f.obj;
	if (_index) _r.i = _parts[_n - 1];
	return _r;
}

function __ink_flow_from_json(_s, _name, _calls, _out, _choices, _threads) {
	var _f = { name: _name, cs: { threads: [], counter: __ink_j_number(_calls, "threadCounter") }, out: __ink_from_json_list(_s, _out), choices: [] }, i, k;
	var _a = __ink_j_array(_calls, "threads");
	for (i = 0; i < array_length(_a); i++) array_push(_f.cs.threads, __ink_thread_from_json(_s, _a[i]));
	if (array_length(_a) == 0) __ink_throw("ink save format incorrect, can't load: no threads.");
	for (i = 0; i < array_length(_choices); i++) {
		var _j = _choices[i], _num = __ink_j_number(_j, "originalThreadIndex"), _t = __ink_thread_numbered(_f.cs, _num), _tags = [];
		if (variable_struct_exists(_j.m, __INK_KEY + "tags")) for (k = 0; k < array_length(__ink_j(_j, "tags")); k++) array_push(_tags, string(__ink_j(_j, "tags")[k]));
		_t = _t != undefined ? __ink_copy_thread(_t) : __ink_thread_from_json(_s, __ink_j(_threads, string(_num)));
		var _c = { text: string(__ink_j(_j, "text")), tags: _tags, index: __ink_j_number(_j, "index"), source: __ink_j(_j, "originalChoicePath"), target: __ink_j(_j, "targetPath"),
			hidden: false, num: _num, thread: _t };
		// the format has no word for a choice that isn't shown (inkle's runtime shows it as an empty one after loading): the story knows
		var _parts = __ink_path(_s, _c.source).parts, _o = __ink_find(_s.root, _parts, 0, array_length(_parts));
		if (!_o.approx && _o.obj.t == __INK_T.CHOICE) _c.hidden = _o.obj.hidden;
		array_push(_f.choices, _c);
	}
	return _f;
}

/// Puts a saved state in place of the present one. Stops with an error, and changes nothing, when the text is no good
function __ink_state_from_text(_s, _text) {
	var _r = __ink_reader_text(_text), _j = undefined, _error = undefined, i, _k, _v;
	try { _j = __ink_r_any(_r); } catch (_e) { _error = _e; }
	buffer_delete(_r.b);
	if (_error != undefined) throw _error;
	if (!is_struct(_j) || !variable_struct_exists(_j, "m") || !variable_struct_exists(_j.m, __INK_KEY + "inkSaveVersion")) __ink_throw("ink save format incorrect, can't load.");
	_v = __ink_j_number(_j, "inkSaveVersion");
	if (_v < 8) __ink_throw("Ink save format isn't compatible with the current version (saw '" + string(_v) + "', but minimum is 8), so can't load.");
	_s.load_warnings = [];
	var _st = __ink_new_state(_s);
	if (variable_struct_exists(_j.m, __INK_KEY + "flows")) {
		var _flows = __ink_j(_j, "flows"), _all = [], _name = __ink_j(_j, "currentFlowName", __INK_FLOW), _none = { k: [], m: {} };
		for (i = 0; i < array_length(_flows.k); i++) {
			_v = __ink_j(_flows, _flows.k[i]);
			array_push(_all, __ink_flow_from_json(_s, _flows.k[i], __ink_j(_v, "callstack"), __ink_j_array(_v, "outputStream"), __ink_j_array(_v, "currentChoices"),
				__ink_j(_v, "choiceThreads", _none)));
			if (_flows.k[i] == _name || array_length(_flows.k) == 1) _st.flow = _all[i];
		}
		if (array_length(_all) == 0) __ink_throw("ink save format incorrect, can't load: no flows.");
		if (array_length(_all) > 1) _st.flows = _all;
	} else {    // saves of before ink 1.0
		_st.flow = __ink_flow_from_json(_s, __INK_FLOW, __ink_j(_j, "callstackThreads"), __ink_j_array(_j, "outputStream"), __ink_j_array(_j, "currentChoices"),
			__ink_j(_j, "choiceThreads", { k: [], m: {} }));
	}
	var _vars = {}, _saved = __ink_j(_j, "variablesState"), _names = _s.defaults == undefined ? [] : variable_struct_get_names(_s.defaults);
	for (i = 0; i < array_length(_names); i++) {
		_k = _names[i];
		_vars[$ _k] = variable_struct_exists(_saved.m, _k) ? __ink_from_json(_s, _saved.m[$ _k]) : _s.defaults[$ _k];
	}
	_st.es = __ink_from_json_list(_s, __ink_j_array(_j, "evalStack"));
	if (variable_struct_exists(_j.m, __INK_KEY + "currentDivertTarget")) {
		_v = __ink_soft_place(_s, __ink_j(_j, "currentDivertTarget"));
		_st.dc = _v.c;
		_st.di = _v.i;
	}
	_st.visits = __ink_j(_j, "visitCounts").m;
	_st.turns = __ink_j(_j, "turnIndices").m;
	_st.turn = __ink_j_number(_j, "turnIdx");
	_st.seed = __ink_j_number(_j, "storySeed");
	_st.rnd = __ink_j_number(_j, "previousRandom", 0);
	// all is well: use it
	_s.st = _st;
	_s.vars = _vars;
	_s.snapshot = undefined;
	_s.busy = false;
	for (i = 0; i < array_length(_s.load_warnings); i++) __ink_report(_s, _s.load_warnings[i], true);
	_s.load_warnings = [];
}
