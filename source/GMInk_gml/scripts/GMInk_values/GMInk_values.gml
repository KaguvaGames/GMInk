// GMInk: values, arithmetic, number text and random numbers.
// Internal: nothing in this file is meant to be called by a game.
// Follows the behaviour of inkle's own runtime (C#, MIT licence): see LICENSE-THIRD-PARTY.txt.

#macro __INK_KEY "$"   // in front of every name used as a struct key, so that a story may call a variable "x" or "score"
#macro __INK_FLOW "DEFAULT_FLOW"

// kinds of runtime object. The first seven are values, in the order in which ink turns one into another
enum __INK_T { BOOL, INT, FLOAT, LIST, STRING, TARGET, POINTER, VOID, GLUE, TAG, CMD, NATIVE, CONTAINER, DIVERT, CHOICE, VARREF, VARASS }

enum __INK_C {
	EV, OUT, EV_END, DU, POP, RET, TUNNEL_RET, STR, STR_END, NOP, CHOICES, TURN, TURNS, READC, RND, SRND, VISIT, SEQ, THREAD, DONE, END,
	LIST_INT, RANGE, LRND, TAG, TAG_END
}

enum __INK_OP {
	ADD, SUB, DIV, MUL, MOD, NEG, EQ, GT, LT, GE, LE, NE, NOT, AND, OR, MINI, MAXI, POW, FLOOR, CEIL, INT, FLOAT, HAS, HASNT, SECT,
	LMIN, LMAX, LALL, LCOUNT, LVALUE, LINV
}

enum __INK_PUSH { TUNNEL, FUNC, GAME }

global.__ink_num = buffer_create(8, buffer_fixed, 1);
global.__ink_fmax = power(2, 128) - power(2, 103);    // from here on a number is infinite as a 32-bit float
global.__ink_error = "";
global.__ink_step_limit = INK_STEP_LIMIT;
global.__ink_words = __ink_make_words();

/// Every word of the compiled format that stands for one shared object
function __ink_make_words() {
	var _w = {}, i;
	var _c = ["ev", "out", "/ev", "du", "pop", "~ret", "->->", "str", "/str", "nop", "choiceCnt", "turn", "turns", "readc", "rnd", "srnd", "visit", "seq",
		"thread", "done", "end", "listInt", "range", "lrnd", "#", "/#"];
	for (i = 0; i < array_length(_c); i++) _w[$ __INK_KEY + _c[i]] = { t: __INK_T.CMD, c: i, word: _c[i] };
	var _n = ["+", "-", "/", "*", "%", "_", "==", ">", "<", ">=", "<=", "!=", "!", "&&", "||", "MIN", "MAX", "POW", "FLOOR", "CEILING", "INT", "FLOAT", "?", "!?",
		"L^", "LIST_MIN", "LIST_MAX", "LIST_ALL", "LIST_COUNT", "LIST_VALUE", "LIST_INVERT"];
	for (i = 0; i < array_length(_n); i++) {
		var _one = i == __INK_OP.NEG || i == __INK_OP.NOT || (i >= __INK_OP.FLOOR && i <= __INK_OP.FLOAT) || i >= __INK_OP.LMIN;
		_w[$ __INK_KEY + _n[i]] = { t: __INK_T.NATIVE, op: i, args: _one ? 1 : 2, word: _n[i], name: i == __INK_OP.SECT ? "^" : _n[i] };
	}
	_w[$ __INK_KEY + "<>"] = { t: __INK_T.GLUE, word: "<>" };
	_w[$ __INK_KEY + "void"] = { t: __INK_T.VOID, word: "void" };
	return _w;
}

function __ink_word(_word) { return global.__ink_words[$ __INK_KEY + _word]; }

/// Stops the running operation: the public functions and ink_continue catch it
function __ink_throw(_message) { throw { __ink_message: _message }; }
function __ink_is_error(_e) { return is_struct(_e) && variable_struct_exists(_e, "__ink_message"); }
function __ink_error_text(_e) {
	if (__ink_is_error(_e)) return _e.__ink_message;
	return (is_struct(_e) && variable_struct_exists(_e, "message")) ? string(_e.message) : string(_e);
}

/// Calls a function of the game. script_execute_ext forgets the struct that a method belongs to
function __ink_run(_f, _args) { return is_method(_f) ? method_call(_f, _args) : script_execute_ext(_f, _args); }

function __ink_copy_array(_a) {
	var _n = array_length(_a), _r = array_create(_n);
	if (_n > 0) array_copy(_r, 0, _a, 0, _n);
	return _r;
}

// ------------------------------------------------------------------ making values

function __ink_v_bool(_v) { return { t: __INK_T.BOOL, v: _v }; }
function __ink_v_int(_v) { return { t: __INK_T.INT, v: _v == 0 ? 0 : _v }; }    // never -0, which some platforms print as such
function __ink_v_float(_v) { return { t: __INK_T.FLOAT, v: _v }; }
function __ink_v_list(_v) { return { t: __INK_T.LIST, v: _v }; }
function __ink_v_target(_path) { return { t: __INK_T.TARGET, v: _path }; }
function __ink_v_string(_v) { return { t: __INK_T.STRING, v: _v, nl: _v == "\n", ws: __ink_blank(_v) }; }

/// Nothing but spaces and tabs?
function __ink_blank(_s) {
	if (_s == "") return true;
	var _c = string_ord_at(_s, 1);
	if (_c != 32 && _c != 9) return false;
	return string_replace_all(string_replace_all(_s, " ", ""), "\t", "") == "";
}

/// A GameMaker value as an ink value, or undefined when ink has no such kind. A variable that holds a float stays one
function __ink_from_gml(_v, _like = undefined) {
	if (is_bool(_v)) return __ink_v_bool(_v ? true : false);
	if (is_string(_v)) return __ink_v_string(_v);
	if (is_real(_v) || is_int32(_v) || is_int64(_v)) {
		var _whole = !is_real(_v);
		_v = real(_v);
		if (is_nan(_v) || is_infinity(_v)) return __ink_v_float(_v);
		if (!_whole) _whole = sign(frac(_v)) == 0 && _v >= -2147483648 && _v <= 2147483647;
		if (_whole && !(_like != undefined && _like.t == __INK_T.FLOAT)) return __ink_v_int(__ink_wrap(_v));
		return __ink_v_float(__ink_f32(_v));
	}
	if (is_struct(_v)) {
		if (is_instanceof(_v, InkList)) return __ink_v_list(__ink_list_copy(_v));
		if (is_instanceof(_v, __InkTyped)) return _v.make();
	}
	return undefined;
}

/// An ink value as a GameMaker value: a list is a copy, a divert target its path
function __ink_to_gml(_o) {
	if (_o == undefined || _o.t > __INK_T.POINTER) return undefined;
	return _o.t == __INK_T.LIST ? __ink_list_copy(_o.v) : _o.v;
}

/// Made by ink_float, ink_int and ink_target
function __InkTyped(_kind, _value) constructor {
	kind = _kind;
	value = _value;
	static make = function() {
		if (kind == __INK_T.FLOAT) return __ink_v_float(__ink_f32(value));
		return kind == __INK_T.INT ? __ink_v_int(__ink_f2i(value)) : __ink_v_target(value);
	}
	static toString = function() { return string(value); }
}

function __ink_type_name(_t) {
	switch (_t) {
		case __INK_T.BOOL: return "Bool";
		case __INK_T.INT: return "Int";
		case __INK_T.FLOAT: return "Float";
		case __INK_T.LIST: return "List";
		case __INK_T.STRING: return "String";
		case __INK_T.TARGET: return "DivertTarget";
		case __INK_T.POINTER: return "VariablePointer";
	}
	return "Void";
}

/// The text a value prints as
function __ink_text(_o) {
	switch (_o.t) {
		case __INK_T.STRING: return _o.v;
		case __INK_T.INT: return __ink_int_text(_o.v);
		case __INK_T.FLOAT: return __ink_float_text(_o.v);
		case __INK_T.BOOL: return _o.v ? "true" : "false";
		case __INK_T.LIST: return __ink_list_text(_o.v);
		case __INK_T.TARGET: return "DivertTargetValue(" + _o.v + ")";
		case __INK_T.POINTER: return "VariablePointerValue(" + _o.v + ")";
	}
	return "";
}

function __ink_truthy(_o) {
	switch (_o.t) {
		case __INK_T.BOOL: return _o.v ? true : false;
		case __INK_T.INT: return _o.v != 0;
		case __INK_T.FLOAT: return is_nan(_o.v) || sign(_o.v) != 0;
		case __INK_T.LIST: return array_length(_o.v.items) > 0;
		case __INK_T.STRING: return _o.v != "";
		case __INK_T.TARGET:
			__ink_throw("Shouldn't use a divert target (to " + _o.v + ") as a conditional value. Did you intend a function call 'likeThis()' or a read count check 'likeThis'? (no arrows)");
			break;
		case __INK_T.POINTER:
			__ink_throw("Shouldn't be checking the truthiness of a variable pointer");
			break;
	}
	return false;
}

// ------------------------------------------------------------------ numbers: ink's int has 32 bits, its float 32 bits

function __ink_wrap(_v) {
	if (_v >= -2147483648 && _v <= 2147483647) return _v;
	return _v - 4294967296 * floor((_v + 2147483648) / 4294967296);
}

function __ink_mul(_a, _b) {
	var _p = _a * _b;
	if (abs(_p) < 9007199254740992) return __ink_wrap(_p);
	// too big for a real: in two halves of 16 bits
	var _hi = floor(_b / 65536), _lo = _b - _hi * 65536;
	return __ink_wrap(__ink_wrap(__ink_wrap(_a * _hi) * 65536) + __ink_wrap(_a * _lo));
}

function __ink_f32(_v) {
	if (is_nan(_v) || is_infinity(_v)) return _v;
	if (abs(_v) >= global.__ink_fmax) return _v > 0 ? infinity : -infinity;
	buffer_poke(global.__ink_num, 0, buffer_f32, _v);
	return buffer_peek(global.__ink_num, 0, buffer_f32);
}

/// float to int as C# does it: cut the fraction off, stop at the ends
function __ink_f2i(_v) {
	if (is_nan(_v)) return 0;
	if (_v >= 2147483647) return 2147483647;
	if (_v <= -2147483648) return -2147483648;
	return _v < 0 ? ceil(_v) : floor(_v);
}

function __ink_fdiv(_a, _b) {
	if (is_nan(_a) || is_nan(_b)) return NaN;
	if (sign(_b) == 0) {
		if (sign(_a) == 0) return NaN;
		return (sign(_a) > 0) == (!__ink_negative_zero(_b)) ? infinity : -infinity;
	}
	if (is_infinity(_b)) return is_infinity(_a) ? NaN : 0;
	return __ink_f32(_a / _b);
}

function __ink_fmod(_a, _b) {
	if (is_nan(_a) || is_nan(_b) || is_infinity(_a) || sign(_b) == 0) return NaN;
	if (is_infinity(_b)) return _a;
	return __ink_f32(_a mod _b);
}

function __ink_fpow(_a, _b) {
	if (sign(_b) == 0) return 1;
	if (sign(_a) == 0) return sign(_b) > 0 ? 0 : infinity;
	if (sign(_a) < 0 && sign(frac(_b)) != 0) return NaN;
	return __ink_f32(power(_a, _b));
}

function __ink_negative_zero(_v) {
	buffer_poke(global.__ink_num, 0, buffer_f32, _v);
	return buffer_peek(global.__ink_num, 0, buffer_u32) == 2147483648;
}

function __ink_int_text(_v) { return string_format(_v, 0, 0); }

/// 10 to a whole power, by multiplying: exact up to 22 on every platform
function __ink_ten(_n) {
	var _r = 1;
	repeat (_n) _r *= 10;
	return _r;
}

/// The shortest text that reads back as the same 32-bit float, written as .NET writes it: 2.3333333, 1E+10, 1E-05
function __ink_float_text(_v) {
	if (is_nan(_v)) return "NaN";
	if (is_infinity(_v)) return _v > 0 ? "Infinity" : "-Infinity";
	if (sign(_v) == 0) return __ink_negative_zero(_v) ? "-0" : "0";
	var _minus = sign(_v) < 0 ? "-" : "", _a = abs(_v), _n = 0, _p, _k, _back;
	if (_a < 1000000 && sign(frac(_a)) == 0) return _minus + string_format(_a, 0, 0);
	// the power of ten of the first digit
	var _e = floor(log10(_a));
	repeat (3) {
		_k = 8 - _e;
		_n = round(_k >= 0 ? _a * __ink_ten(_k) : _a / __ink_ten(-_k));
		if (_n >= 1000000000) _e++;
		else if (_n < 100000000) _e--;
		else break;
	}
	for (_p = 1; _p <= 9; _p++) {
		_k = _p - 1 - _e;
		_n = round(_k >= 0 ? _a * __ink_ten(_k) : _a / __ink_ten(-_k));
		_back = __ink_f32(_k >= 0 ? _n / __ink_ten(_k) : _n * __ink_ten(-_k));
		if (sign(_back - _a) == 0) break;
	}
	var _digits = string_format(_n, 0, 0), _point = _e + 1;
	if (string_length(_digits) > min(_p, 9)) _point++;
	while (string_length(_digits) > 1 && string_char_at(_digits, string_length(_digits)) == "0") _digits = string_delete(_digits, string_length(_digits), 1);
	var _count = string_length(_digits);
	if (_point > 9 || _point < -3) {
		var _up = _point - 1;
		return _minus + string_char_at(_digits, 1) + (_count > 1 ? "." + string_delete(_digits, 1, 1) : "")
			+ (_up < 0 ? "E-" : "E+") + (abs(_up) < 10 ? "0" : "") + string_format(abs(_up), 0, 0);
	}
	if (_point <= 0) return _minus + "0." + string_repeat("0", -_point) + _digits;
	if (_count <= _point) return _minus + _digits + string_repeat("0", _point - _count);
	return _minus + string_copy(_digits, 1, _point) + "." + string_delete(_digits, 1, _point);
}

// ------------------------------------------------------------------ random numbers: the same rows as .NET's Random(seed)

function __ink_random_new(_seed) {
	var _s = array_create(56, 0), i, k, n, _ii = 0, _v;
	var _mj = 161803398 - (_seed == -2147483648 ? 2147483647 : abs(_seed)), _mk = 1;
	_s[55] = _mj;
	for (i = 1; i < 55; i++) {
		_ii += 21;
		if (_ii >= 55) _ii -= 55;
		_s[_ii] = _mk;
		_mk = __ink_wrap(_mj - _mk);
		if (_mk < 0) _mk += 2147483647;
		_mj = _s[_ii];
	}
	for (k = 1; k < 5; k++) {
		for (i = 1; i < 56; i++) {
			n = i + 30;
			if (n >= 55) n -= 55;
			_v = __ink_wrap(_s[i] - _s[1 + n]);
			_s[i] = _v < 0 ? _v + 2147483647 : _v;
		}
	}
	return { s: _s, a: 0, b: 21 };
}

function __ink_random_next(_r) {
	_r.a++;
	if (_r.a >= 56) _r.a = 1;
	_r.b++;
	if (_r.b >= 56) _r.b = 1;
	var _v = __ink_wrap(_r.s[_r.a] - _r.s[_r.b]);
	if (_v == 2147483647) _v--;
	if (_v < 0) _v += 2147483647;
	_r.s[_r.a] = _v;
	return _v;
}

// ------------------------------------------------------------------ the built-in functions: + - == MIN LIST_ALL ...

function __ink_native(_f, _p) {
	var _a = _p[0], _b = undefined;
	if (_a.t > __INK_T.POINTER) __ink_no_value(_f);
	if (_f.args == 2) {
		_b = _p[1];
		if (_b.t > __INK_T.POINTER) __ink_no_value(_f);
		if (_a.t == __INK_T.LIST || _b.t == __INK_T.LIST) return __ink_native_lists(_f, _a, _b);
	}
	switch (max(__INK_T.INT, _a.t, _b == undefined ? 0 : _b.t)) {
		case __INK_T.INT: return __ink_native_int(_f, _a, _b);
		case __INK_T.FLOAT: return __ink_native_float(_f, _a, _b);
		case __INK_T.STRING:
			if (_b != undefined) {
				var _s = __ink_text(_a), _u = __ink_text(_b);
				switch (_f.op) {
					case __INK_OP.ADD: return __ink_v_string(_s + _u);
					case __INK_OP.EQ: return __ink_v_bool(_s == _u);
					case __INK_OP.NE: return __ink_v_bool(_s != _u);
					case __INK_OP.HAS: return __ink_v_bool(_u == "" || string_pos(_u, _s) > 0);
					case __INK_OP.HASNT: return __ink_v_bool(_u != "" && string_pos(_u, _s) == 0);
				}
			}
			break;
		case __INK_T.LIST:
			var _l = _a.v;
			switch (_f.op) {
				case __INK_OP.NOT: return __ink_v_int(array_length(_l.items) == 0 ? 1 : 0);
				case __INK_OP.LINV: return __ink_v_list(__ink_list_all(_l, true));
				case __INK_OP.LALL: return __ink_v_list(__ink_list_all(_l, false));
				case __INK_OP.LMIN: return __ink_v_list(__ink_list_of(__ink_list_min(_l)));
				case __INK_OP.LMAX: return __ink_v_list(__ink_list_of(__ink_list_max(_l)));
				case __INK_OP.LCOUNT: return __ink_v_int(array_length(_l.items));
				case __INK_OP.LVALUE: return __ink_v_int(__ink_list_max_value(_l));
			}
			break;
		case __INK_T.TARGET:
			if (_b != undefined) {
				if (_a.t != __INK_T.TARGET) __ink_bad_cast(_a, __INK_T.TARGET);
				if (_b.t != __INK_T.TARGET) __ink_bad_cast(_b, __INK_T.TARGET);
				if (_f.op == __INK_OP.EQ) return __ink_v_bool(_a.v == _b.v);
				if (_f.op == __INK_OP.NE) return __ink_v_bool(_a.v != _b.v);
			}
			break;
	}
	__ink_throw("Cannot perform operation '" + _f.name + "' on " + __ink_type_name(max(__INK_T.INT, _a.t, _b == undefined ? 0 : _b.t)));
}

function __ink_native_int(_f, _a, _b) {
	var _m = _a.t == __INK_T.BOOL ? (_a.v ? 1 : 0) : _a.v;
	if (_b == undefined) {
		switch (_f.op) {
			case __INK_OP.NEG: return __ink_v_int(__ink_wrap(-_m));
			case __INK_OP.NOT: return __ink_v_bool(_m == 0);
			case __INK_OP.FLOOR: case __INK_OP.CEIL: case __INK_OP.INT: return __ink_v_int(_m);
			case __INK_OP.FLOAT: return __ink_v_float(__ink_f32(_m));
		}
	} else {
		var _n = _b.t == __INK_T.BOOL ? (_b.v ? 1 : 0) : _b.v;
		switch (_f.op) {
			case __INK_OP.ADD: return __ink_v_int(__ink_wrap(_m + _n));
			case __INK_OP.SUB: return __ink_v_int(__ink_wrap(_m - _n));
			case __INK_OP.MUL: return __ink_v_int(__ink_mul(_m, _n));
			case __INK_OP.DIV:
				if (_n == 0) __ink_throw("Attempted to divide by zero.");
				return __ink_v_int(__ink_wrap(sign(_m) * sign(_n) * floor(abs(_m) / abs(_n))));
			case __INK_OP.MOD:
				if (_n == 0) __ink_throw("Attempted to divide by zero.");
				return __ink_v_int(sign(_m) * (abs(_m) - abs(_n) * floor(abs(_m) / abs(_n))));
			case __INK_OP.EQ: return __ink_v_bool(_m == _n);
			case __INK_OP.NE: return __ink_v_bool(_m != _n);
			case __INK_OP.GT: return __ink_v_bool(_m > _n);
			case __INK_OP.LT: return __ink_v_bool(_m < _n);
			case __INK_OP.GE: return __ink_v_bool(_m >= _n);
			case __INK_OP.LE: return __ink_v_bool(_m <= _n);
			case __INK_OP.AND: return __ink_v_bool(_m != 0 && _n != 0);
			case __INK_OP.OR: return __ink_v_bool(_m != 0 || _n != 0);
			case __INK_OP.MINI: return __ink_v_int(min(_m, _n));
			case __INK_OP.MAXI: return __ink_v_int(max(_m, _n));
			case __INK_OP.POW: return __ink_v_float(__ink_fpow(_m, _n));
		}
	}
	__ink_throw("Cannot perform operation '" + _f.name + "' on Int");
}

function __ink_native_float(_f, _a, _b) {
	var _m = __ink_as_float(_a), _wild = is_nan(_m) || is_infinity(_m);
	if (_b == undefined) {
		switch (_f.op) {
			case __INK_OP.NEG: return __ink_v_float(-_m);
			case __INK_OP.NOT: return __ink_v_bool(!is_nan(_m) && sign(_m) == 0);
			case __INK_OP.FLOOR: return __ink_v_float(_wild ? _m : floor(_m));
			case __INK_OP.CEIL: return __ink_v_float(_wild ? _m : ceil(_m));
			case __INK_OP.INT: return __ink_v_int(__ink_f2i(_m));
			case __INK_OP.FLOAT: return __ink_v_float(_m);
		}
	} else {
		// GameMaker's == and < take numbers less than 0.00001 apart as equal, ink doesn't: hence the sign of the difference
		var _n = __ink_as_float(_b), _nan = is_nan(_m) || is_nan(_n);
		var _d = _nan ? 0 : ((_wild && is_infinity(_n)) ? sign(_m) - sign(_n) : sign(_m - _n));
		switch (_f.op) {
			case __INK_OP.ADD: return __ink_v_float(__ink_f32(_m + _n));
			case __INK_OP.SUB: return __ink_v_float(__ink_f32(_m - _n));
			case __INK_OP.MUL: return __ink_v_float(__ink_f32(_m * _n));
			case __INK_OP.DIV: return __ink_v_float(__ink_fdiv(_m, _n));
			case __INK_OP.MOD: return __ink_v_float(__ink_fmod(_m, _n));
			case __INK_OP.EQ: return __ink_v_bool(!_nan && _d == 0);
			case __INK_OP.NE: return __ink_v_bool(_nan || _d != 0);
			case __INK_OP.GT: return __ink_v_bool(!_nan && _d > 0);
			case __INK_OP.LT: return __ink_v_bool(!_nan && _d < 0);
			case __INK_OP.GE: return __ink_v_bool(!_nan && _d >= 0);
			case __INK_OP.LE: return __ink_v_bool(!_nan && _d <= 0);
			case __INK_OP.AND: return __ink_v_bool((is_nan(_m) || sign(_m) != 0) && (is_nan(_n) || sign(_n) != 0));
			case __INK_OP.OR: return __ink_v_bool(is_nan(_m) || sign(_m) != 0 || is_nan(_n) || sign(_n) != 0);
			case __INK_OP.MINI: return __ink_v_float(_nan ? NaN : (_d <= 0 ? _m : _n));
			case __INK_OP.MAXI: return __ink_v_float(_nan ? NaN : (_d >= 0 ? _m : _n));
			case __INK_OP.POW: return __ink_v_float(__ink_fpow(_m, _n));
		}
	}
	__ink_throw("Cannot perform operation '" + _f.name + "' on Float");
}

function __ink_as_float(_o) {
	if (_o.t == __INK_T.FLOAT) return _o.v;
	return _o.t == __INK_T.BOOL ? (_o.v ? 1 : 0) : __ink_f32(_o.v);
}

function __ink_no_value(_f) {
	__ink_throw("Attempting to perform " + _f.name + " on a void value. Did you forget to 'return' a value from a function you called here?");
}

function __ink_bad_cast(_v, _t) { __ink_throw("Can't cast " + (_v.t == __INK_T.BOOL ? (_v.v ? "True" : "False") : __ink_text(_v)) + " from " + __ink_type_name(_v.t) + " to " + __ink_type_name(_t)); }

function __ink_native_lists(_f, _a, _b) {
	var _op = _f.op;
	if ((_op == __INK_OP.ADD || _op == __INK_OP.SUB) && _a.t == __INK_T.LIST && _b.t == __INK_T.INT)
		return __ink_v_list(__ink_list_shift(_a.v, _op == __INK_OP.ADD ? _b.v : -_b.v));
	if (_a.t != __INK_T.LIST || _b.t != __INK_T.LIST) {
		if (_op == __INK_OP.AND || _op == __INK_OP.OR) {
			var _ta = __ink_truthy(_a), _tb = __ink_truthy(_b);
			return __ink_v_bool(_op == __INK_OP.AND ? (_ta && _tb) : (_ta || _tb));
		}
		__ink_throw("Can not call use '" + _f.name + "' operation on " + __ink_type_name(_a.t) + " and " + __ink_type_name(_b.t));
	}
	var _m = _a.v, _n = _b.v;
	switch (_op) {
		case __INK_OP.ADD: return __ink_v_list(__ink_list_union(_m, _n));
		case __INK_OP.SUB: return __ink_v_list(__ink_list_without(_m, _n));
		case __INK_OP.SECT: return __ink_v_list(__ink_list_intersect(_m, _n));
		case __INK_OP.HAS: return __ink_v_bool(__ink_list_contains(_m, _n));
		case __INK_OP.HASNT: return __ink_v_bool(!__ink_list_contains(_m, _n));
		case __INK_OP.EQ: return __ink_v_bool(__ink_list_equals(_m, _n));
		case __INK_OP.NE: return __ink_v_bool(!__ink_list_equals(_m, _n));
		case __INK_OP.GT: case __INK_OP.LT: case __INK_OP.GE: case __INK_OP.LE: return __ink_v_bool(__ink_list_compare(_m, _n, _op));
		case __INK_OP.AND: return __ink_v_bool(array_length(_m.items) > 0 && array_length(_n.items) > 0);
		case __INK_OP.OR: return __ink_v_bool(array_length(_m.items) > 0 || array_length(_n.items) > 0);
	}
	__ink_throw("Cannot perform operation '" + _f.name + "' on List");
}
