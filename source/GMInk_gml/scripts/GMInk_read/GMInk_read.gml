// GMInk: reads the compiled story (.ink.json) and saved states.
// Internal: nothing in this file is meant to be called by a game.
// GameMaker's json_parse can't be used: it reads 2 and 2.0 as the same number, but in ink 7 / 2 is 3 and 7 / 2.0 is 3.5.

/// A reader over text: a buffer with a 0 at the end, and a place in it. Delete the buffer (r.b) afterwards
function __ink_reader_text(_text) {
	// a buffer that grows: in a browser an emoji takes more bytes in a buffer than string_byte_length says
	var _b = buffer_create(string_byte_length(_text) + 16, buffer_grow, 1);
	if (_text != "") buffer_write(_b, buffer_text, _text);
	var _size = buffer_tell(_b);
	buffer_write(_b, buffer_u8, 0);
	return __ink_reader(_b, _size);
}

function __ink_reader_buffer(_from) {
	var _size = buffer_get_size(_from), _b = buffer_create(_size + 1, buffer_fixed, 1);
	if (_size > 0) buffer_copy(_from, 0, _size, _b, 0);
	buffer_poke(_b, _size, buffer_u8, 0);
	return __ink_reader(_b, _size);
}

function __ink_reader(_b, _size) {
	var _bom = _size >= 3 && buffer_peek(_b, 0, buffer_u8) == 239 && buffer_peek(_b, 1, buffer_u8) == 187 && buffer_peek(_b, 2, buffer_u8) == 191;
	return { b: _b, i: _bom ? 3 : 0, size: _size, isfloat: false, deep: 0 };
}

function __ink_r_fail(_r, _what) { __ink_throw("Expected " + _what + " at offset " + string(_r.i) + ". Is this a compiled ink story or an ink save?"); }

/// The next character that isn't a space, without taking it
function __ink_r_peek(_r) {
	var _b = _r.b, i = _r.i, _c = buffer_peek(_b, i, buffer_u8);
	while (_c == 32 || _c == 10 || _c == 13 || _c == 9) {
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
	}
	_r.i = i;
	return _c;
}

function __ink_r_expect(_r, _c) {
	if (__ink_r_peek(_r) != _c) __ink_r_fail(_r, "'" + chr(_c) + "'");
	_r.i++;
}

/// A text in quotes. _skip leaves out that many bytes at the start
function __ink_r_string(_r, _skip = 0) {
	if (buffer_peek(_r.b, _r.i, buffer_u8) != 34) __ink_r_fail(_r, "a text in quotes");
	var _b = _r.b, i = _r.i + 1, _start = i + _skip, _c = buffer_peek(_b, i, buffer_u8);
	while (_c != 34 && _c != 92 && _c != 0) {
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
	}
	if (_c == 34) {
		_r.i = i + 1;
		return i <= _start ? "" : __ink_r_piece(_b, _start, i);
	}
	// with escapes: piece by piece
	var _out = "", _pair = 0, _code, _n;
	while (_c != 34) {
		if (_c == 0) {
			_r.i = i;
			__ink_r_fail(_r, "the end of a text");
		}
		if (_c == 92) {
			if (i > _start) _out += __ink_r_piece(_b, _start, i);
			i++;
			_c = buffer_peek(_b, i, buffer_u8);
			switch (_c) {
				case 110: _out += "\n"; break;
				case 116: _out += "\t"; break;
				case 34: _out += "\""; break;
				case 92: _out += "\\"; break;
				case 47: _out += "/"; break;
				case 114: case 98: case 102: break;
				case 117:
					_code = 0;
					repeat (4) {
						i++;
						_n = buffer_peek(_b, i, buffer_u8);
						if (_n >= 48 && _n <= 57) _n -= 48;
						else if (_n >= 97 && _n <= 102) _n -= 87;
						else if (_n >= 65 && _n <= 70) _n -= 55;
						else {
							_r.i = i;
							__ink_r_fail(_r, "four hexadecimal digits");
						}
						_code = _code * 16 + _n;
					}
					if (_code >= 55296 && _code < 56320) _pair = _code;
					else if (_code >= 56320 && _code < 57344) {
						if (_pair > 0) _out += chr(65536 + (_pair - 55296) * 1024 + _code - 56320);
						_pair = 0;
					} else if (_code > 0) _out += chr(_code);
					break;
				default:
					_r.i = i;
					__ink_r_fail(_r, "an escape character");
			}
			_start = i + 1;
		}
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
	}
	if (i > _start) _out += __ink_r_piece(_b, _start, i);
	_r.i = i + 1;
	return _out;
}

/// The bytes from _start up to _end as text: a 0 is put at the end for a moment
function __ink_r_piece(_b, _start, _end) {
	var _was = buffer_peek(_b, _end, buffer_u8);
	buffer_poke(_b, _end, buffer_u8, 0);
	buffer_seek(_b, buffer_seek_start, _start);
	var _s = buffer_read(_b, buffer_string);
	buffer_poke(_b, _end, buffer_u8, _was);
	return _s;
}

/// A number. _r.isfloat tells which kind it was
function __ink_r_number(_r) {
	var _b = _r.b, i = _r.i, _c = buffer_peek(_b, i, buffer_u8), _minus = false, _v = 0, _places = 0, _dot = false, _any = false;
	_r.isfloat = false;
	if (_c == 45 || _c == 43) {
		_minus = _c == 45;
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
	}
	while ((_c >= 48 && _c <= 57) || _c == 46) {
		if (_c == 46) {
			_dot = true;
			_r.isfloat = true;
		} else {
			_any = true;
			if (_v < 900000000000000) {    // more digits than a real can hold change nothing
				_v = _v * 10 + _c - 48;
				if (_dot) _places--;
			} else if (!_dot) _places++;
		}
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
	}
	if (_c == 69 || _c == 101) {
		_r.isfloat = true;
		i++;
		_c = buffer_peek(_b, i, buffer_u8);
		var _down = _c == 45, _up = 0;
		if (_c == 45 || _c == 43) {
			i++;
			_c = buffer_peek(_b, i, buffer_u8);
		}
		while (_c >= 48 && _c <= 57) {
			_up = min(_up * 10 + _c - 48, 400);
			i++;
			_c = buffer_peek(_b, i, buffer_u8);
		}
		_places += _down ? -_up : _up;
	}
	if (!_any) __ink_r_fail(_r, "a value");
	_r.i = i;
	if (_places != 0 && _v != 0) {
		if (_places < -70) _v = 0;
		else _v = _places > 0 ? _v * __ink_ten(min(_places, 60)) : _v / __ink_ten(-_places);
	}
	if (_minus) _v = -_v;
	return _r.isfloat ? __ink_f32(_v) : _v;
}

function __ink_r_word(_r, _word) {
	var i;
	for (i = 1; i <= string_length(_word); i++) {
		if (buffer_peek(_r.b, _r.i, buffer_u8) != string_ord_at(_word, i)) __ink_r_fail(_r, "a value");
		_r.i++;
	}
}

function __ink_r_deeper(_r) {
	_r.deep++;
	if (_r.deep > 100) __ink_throw("The JSON is nested too deeply.");
}

// ------------------------------------------------------------------ any JSON: for saved states and list definitions
// number -> real, or a float value; object -> { k: names in order, m: struct with __INK_KEY in front of the names }

function __ink_r_any(_r) {
	var _c = __ink_r_peek(_r), _v = undefined, _go = true;
	switch (_c) {
		case 34: return __ink_r_string(_r);
		case 116: __ink_r_word(_r, "true"); return true;
		case 102: __ink_r_word(_r, "false"); return false;
		case 110: __ink_r_word(_r, "null"); return undefined;
		case 91:
			__ink_r_deeper(_r);
			_v = [];
			_r.i++;
			if (__ink_r_peek(_r) == 93) {
				_r.i++;
				_go = false;
			}
			while (_go) {
				array_push(_v, __ink_r_any(_r));
				_go = __ink_r_more(_r, 93);
			}
			_r.deep--;
			return _v;
		case 123:
			__ink_r_deeper(_r);
			_v = { k: [], m: {} };
			_r.i++;
			if (__ink_r_peek(_r) == 125) {
				_r.i++;
				_go = false;
			}
			while (_go) {
				__ink_r_peek(_r);
				var _name = __ink_r_string(_r);
				__ink_r_expect(_r, 58);
				var _val = __ink_r_any(_r);
				if (!variable_struct_exists(_v.m, __INK_KEY + _name)) array_push(_v.k, _name);
				_v.m[$ __INK_KEY + _name] = _val;
				_go = __ink_r_more(_r, 125);
			}
			_r.deep--;
			return _v;
	}
	_v = __ink_r_number(_r);
	return _r.isfloat ? __ink_v_float(_v) : _v;
}

/// After a part of an array or object: true for a comma, false for the end
function __ink_r_more(_r, _end) {
	var _c = __ink_r_peek(_r);
	if (_c != 44 && _c != _end) __ink_r_fail(_r, "',' or '" + chr(_end) + "'");
	_r.i++;
	return _c == 44;
}

// ------------------------------------------------------------------ the story

/// Reads a whole story into _s: its version, its lists and its content
function __ink_read_story(_s, _r) {
	__ink_r_expect(_r, 123);
	var _go = __ink_r_peek(_r) != 125, _name;
	while (_go) {
		__ink_r_peek(_r);
		_name = __ink_r_string(_r);
		__ink_r_expect(_r, 58);
		var _c = __ink_r_peek(_r);
		if (_name == "inkVersion") {
			_s.version = __ink_r_number(_r);
			if (_s.version > 21) __ink_throw("Version of ink used to build story was newer than the current version of the engine");
			if (_s.version < 18) __ink_throw("Version of ink used to build story is too old to be loaded by this version of the engine");
		} else if (_name == "root") {
			if (_c != 91) __ink_r_fail(_r, "the root of the story");
			_s.root = __ink_read_container(_s, _r);
		} else if (_name == "listDefs") __ink_read_list_defs(_s, __ink_r_any(_r));
		else __ink_r_any(_r);
		_go = __ink_r_more(_r, 125);
	}
	if (_s.version == undefined) __ink_throw("ink version number not found. Are you sure it's a valid .ink.json file?");
	if (_s.root == undefined) __ink_throw("Root node for ink not found. Are you sure it's a valid .ink.json file?");
}

function __ink_read_list_defs(_s, _j) {
	var i, k;
	for (i = 0; i < array_length(_j.k); i++) {
		var _name = _j.k[i], _d = _j.m[$ __INK_KEY + _name], _def = { name: _name, items: [] };
		for (k = 0; k < array_length(_d.k); k++) {
			var _it = __ink_item(_s, _name + "." + _d.k[k]);
			_it.value = _d.m[$ __INK_KEY + _d.k[k]];    // content read before the definitions may have made the item already
			array_push(_def.items, _it);
			_s.item_by_name[$ __INK_KEY + _it.name] = _it;
			_s.item_by_name[$ __INK_KEY + _it.full] = _it;
		}
		array_push(_s.defs, _def);
		_s.def_by_name[$ __INK_KEY + _name] = _def;
	}
}

/// The one struct that stands for a list item of this story
function __ink_item(_s, _full, _value = 0) {
	var _it = _s.items[$ __INK_KEY + _full];
	if (_it == undefined) {
		var _p = string_pos(".", _full);
		_it = { origin: string_copy(_full, 1, _p - 1), name: string_delete(_full, 1, _p), full: _full, value: _value, alone: undefined };
		_s.items[$ __INK_KEY + _full] = _it;
	}
	return _it;
}

/// Reads a container with everything in it. ink puts every labelled gather inside the one before, so a long scene can be hundreds of
/// levels deep: the open parts are in an array and not in calls within calls, which GameMaker can't take that deep
function __ink_read_container(_s, _r) {
	var _b = _r.b, _open = [], _f = __ink_read_open(undefined), _o, _n, _c, _new, _any, _go, _fresh = true;
	_r.i++;
	while (true) {    // ends with the text: a place that isn't a value stops it
		_c = __ink_r_peek(_r);
		_new = undefined;
		_any = true;
		_o = undefined;
		if (_fresh && _c == _f.last) {
			_any = false;
			_r.i++;
		} else if (_f.k == undefined) switch (_c) {
			case 34:
				if (buffer_peek(_b, _r.i + 1, buffer_u8) == 94) _o = __ink_v_string(__ink_r_string(_r, 1));
				else {
					_n = __ink_r_string(_r);
					_o = _n == "\n" ? _s.newline : global.__ink_words[$ __INK_KEY + _n];
					if (_o == undefined) __ink_throw("Failed to convert token to runtime object: " + _n);
				}
				break;
			case 91: _new = __ink_read_open(undefined); break;
			case 123: _new = __ink_read_open(_f.me); break;
			case 110: __ink_r_word(_r, "null"); break;    // only at the end: nothing more to tell about this container
			case 116: __ink_r_word(_r, "true"); _o = __ink_v_bool(true); break;
			case 102: __ink_r_word(_r, "false"); _o = __ink_v_bool(false); break;
			default:
				_n = __ink_r_number(_r);
				_o = _r.isfloat ? __ink_v_float(_n) : __ink_v_int(_n);
		} else {
			_f.key = __ink_r_string(_r);
			__ink_r_expect(_r, 58);
			if (__ink_r_peek(_r) == 91 && _f.key != "origins") _new = __ink_read_open(undefined);
			else {
				if (_f.key == "origins") _f.at = _r.i;    // the names of a list value, unless a knot has this name: see __ink_read_end
				_o = __ink_r_any(_r);
			}
		}
		if (_new != undefined) {
			array_push(_open, _f);
			_f = _new;
			_r.i++;
			_fresh = true;
			continue;
		}
		_fresh = false;
		_go = false;
		if (_any) {
			__ink_read_add(_f, _o);
			_go = __ink_r_more(_r, _f.last);
		}
		while (!_go) {    // _f is complete: into the part around it
			_o = _f.k == undefined ? _f.me : __ink_read_end(_s, _r, _f);
			if (array_length(_open) == 0) return _o;
			_f = array_pop(_open);
			__ink_read_add(_f, _o);
			_go = __ink_r_more(_r, _f.last);
		}
	}
}

/// A part that has just begun: a container, or an object inside the container _in. last: the character that ends it
function __ink_read_open(_in) {
	if (_in != undefined) return { me: _in, k: [], v: [], key: "", at: -1, last: 125 };
	return { me: { t: __INK_T.CONTAINER, name: undefined, content: [], named: {}, names: [], parent: undefined, ix: -1, visits: false, turns: false, startonly: false,
		path: undefined, key: undefined, hash: -1 }, k: undefined, v: undefined, key: "", at: -1, last: 93 };
}

function __ink_read_add(_f, _o) {
	if (_f.k != undefined) {
		array_push(_f.k, _f.key);
		array_push(_f.v, _o);
	} else if (_o != undefined) {
		if (_o.t == __INK_T.CONTAINER) {
			_o.parent = _f.me;
			_o.ix = array_length(_f.me.content);
			if (_o.name != undefined && _o.name != "") __ink_add_named(_f.me, _o);
		}
		array_push(_f.me.content, _o);
	}
}

function __ink_add_named(_c, _child) {
	if (!variable_struct_exists(_c.named, __INK_KEY + _child.name)) array_push(_c.names, _child.name);
	_c.named[$ __INK_KEY + _child.name] = _child;
}

/// An object inside a container is complete. The last one of a container isn't content: it names the container and holds its named parts. Then the result is undefined
function __ink_read_end(_s, _r, _f) {
	var _k = _f.k, _v = _f.v, _me = _f.me, _val, i;
	if (__ink_r_peek(_r) != 93) return __ink_make_object(_s, _k, _v, _me);
	for (i = 0; i < array_length(_k); i++) {
		_val = _v[i];
		if (_k[i] == "#f") {
			_me.visits = (_val & 1) != 0;
			_me.turns = (_val & 2) != 0;
			_me.startonly = (_val & 4) != 0;
		} else if (_k[i] == "#n") _me.name = _val;
		else {
			if (_k[i] == "origins") {
				var _here = _r.i;
				_r.i = _f.at;
				_val = __ink_read_container(_s, _r);
				_r.i = _here;
			}
			_val.name = _k[i];
			_val.parent = _me;
			_val.ix = -1;
			__ink_add_named(_me, _val);
		}
	}
	return undefined;
}

/// One piece of content or one saved value, from the names and values of a JSON object
function __ink_make_object(_s, _k, _v, _parent) {
	var _kind = -1, _val = undefined, _push = false, _type = __INK_PUSH.FUNC, _ext = false, _isvar = false, _cond = false, _args = 0, _flags = 0, _again = false, _ci = -1,
		_isglobal = false, _count = false, _origins = undefined, i, _n = array_length(_k);
	for (i = 0; i < _n; i++) {
		switch (_k[i]) {
			case "^->": _kind = __INK_T.TARGET; _val = _v[i]; break;
			case "^var": _kind = __INK_T.POINTER; _val = _v[i]; break;
			case "ci": _ci = _v[i]; break;
			case "->": _kind = __INK_T.DIVERT; _val = _v[i]; break;
			case "f()": _kind = __INK_T.DIVERT; _val = _v[i]; _push = true; break;
			case "->t->": _kind = __INK_T.DIVERT; _val = _v[i]; _push = true; _type = __INK_PUSH.TUNNEL; break;
			case "x()": _kind = __INK_T.DIVERT; _val = _v[i]; _ext = true; break;
			case "var": _isvar = true; break;
			case "c": _cond = true; break;
			case "exArgs": _args = _v[i]; break;
			case "*": _kind = __INK_T.CHOICE; _val = _v[i]; break;
			case "flg": _flags = _v[i]; break;
			case "VAR?": _kind = __INK_T.VARREF; _val = _v[i]; break;
			case "CNT?": _kind = __INK_T.VARREF; _val = _v[i]; _count = true; break;
			case "VAR=": _kind = __INK_T.VARASS; _val = _v[i]; _isglobal = true; break;
			case "temp=": _kind = __INK_T.VARASS; _val = _v[i]; break;
			case "re": _again = true; break;
			case "#": _kind = __INK_T.TAG; _val = _v[i]; break;
			case "list": _kind = __INK_T.LIST; _val = _v[i]; break;
			case "origins": _origins = _v[i]; break;
		}
	}
	switch (_kind) {
		case __INK_T.TARGET: return __ink_v_target(_val);
		case __INK_T.POINTER: return { t: _kind, v: _val, key: __INK_KEY + _val, ci: _ci };
		case __INK_T.TAG: return { t: _kind, v: _val };
		case __INK_T.CHOICE:
			return { t: _kind, parent: _parent, ix: array_length(_parent.content), raw: _val, cond: (_flags & 1) != 0, start: (_flags & 2) != 0, only: (_flags & 4) != 0,
				hidden: (_flags & 8) != 0, once: (_flags & 16) != 0, target: undefined, target_path: undefined, path: undefined };
		case __INK_T.VARREF: return { t: _kind, parent: _parent, name: _val, key: __INK_KEY + _val, count: _count, target: undefined };
		case __INK_T.VARASS: return { t: _kind, name: _val, key: __INK_KEY + _val, isnew: !_again, isglobal: _isglobal };
		case __INK_T.DIVERT:
			if (_ext && !array_contains(_s.external_names, _val)) array_push(_s.external_names, _val);
			return { t: _kind, parent: _parent, raw: _val, isvar: _isvar, key: __INK_KEY + _val, push: _push, type: _type, ext: _ext, args: _args, cond: _cond,
				found: false, pc: undefined, pi: -1 };
		case __INK_T.LIST:
			var _l = new InkList();
			if (_origins != undefined) _l.names = _origins;
			for (i = 0; i < array_length(_val.k); i++) array_push(_l.items, __ink_item(_s, _val.k[i], _val.m[$ __INK_KEY + _val.k[i]]));
			return __ink_v_list(_l);
	}
	__ink_throw("Failed to convert token to runtime object: " + (_n > 0 ? _k[0] : "{}"));
}
