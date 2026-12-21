// GMInk: the lists of ink (LIST), inside the runtime.
// Internal: a game uses the ink_list functions of the script GMInk.
// An item is one shared struct per story: { origin, name, full, value }. The same item is always the same struct, so array_contains finds it.

/// @desc A list value of a story. Make one with ink_list, change it with ink_list_add and ink_list_remove, hand it back with ink_set
function InkList() constructor {
	items = [];
	names = undefined;    // the lists it came from, kept when it is empty
	defs = undefined;     // the same as definitions
	static toString = function() { return __ink_list_text(self); }
}

function __ink_list_names(_l) {
	var _n = array_length(_l.items);
	if (_n > 0) {
		var _r = array_create(_n), i;
		for (i = 0; i < _n; i++) _r[i] = _l.items[i].origin;
		_l.names = _r;
	}
	return _l.names;
}

function __ink_list_copy(_l) {
	var _r = new InkList(), _names = __ink_list_names(_l);
	_r.items = __ink_copy_array(_l.items);
	if (_names != undefined) _r.names = __ink_copy_array(_names);
	if (_l.defs != undefined) _r.defs = __ink_copy_array(_l.defs);
	return _r;
}

function __ink_list_of(_item) {
	var _r = new InkList();
	if (_item != undefined) array_push(_r.items, _item);
	return _r;
}

function __ink_list_max(_l) {
	var _best = undefined, i, _n = array_length(_l.items);
	for (i = 0; i < _n; i++) if (_best == undefined || _l.items[i].value > _best.value) _best = _l.items[i];
	return _best;
}

function __ink_list_min(_l) {
	var _best = undefined, i, _n = array_length(_l.items);
	for (i = 0; i < _n; i++) if (_best == undefined || _l.items[i].value < _best.value) _best = _l.items[i];
	return _best;
}

function __ink_list_max_value(_l) {
	var _m = __ink_list_max(_l);
	return _m == undefined ? 0 : _m.value;
}

function __ink_list_min_value(_l) {
	var _m = __ink_list_min(_l);
	return _m == undefined ? 0 : _m.value;
}

function __ink_list_union(_a, _b) {
	var _r = __ink_list_copy(_a), i, _n = array_length(_b.items);
	for (i = 0; i < _n; i++) if (!array_contains(_r.items, _b.items[i])) array_push(_r.items, _b.items[i]);
	return _r;
}

function __ink_list_without(_a, _b) {
	var _r = __ink_list_copy(_a), i, _keep = [], _n = array_length(_r.items);
	for (i = 0; i < _n; i++) if (!array_contains(_b.items, _r.items[i])) array_push(_keep, _r.items[i]);
	_r.items = _keep;
	return _r;
}

function __ink_list_intersect(_a, _b) {
	var _r = new InkList(), i, _n = array_length(_a.items);
	for (i = 0; i < _n; i++) if (array_contains(_b.items, _a.items[i])) array_push(_r.items, _a.items[i]);
	return _r;
}

function __ink_list_contains(_a, _b) {
	var i, _n = array_length(_b.items);
	if (_n == 0 || array_length(_a.items) == 0) return false;
	for (i = 0; i < _n; i++) if (!array_contains(_a.items, _b.items[i])) return false;
	return true;
}

function __ink_list_equals(_a, _b) {
	var i, _n = array_length(_a.items);
	if (_n != array_length(_b.items)) return false;
	for (i = 0; i < _n; i++) if (!array_contains(_b.items, _a.items[i])) return false;
	return true;
}

/// Everything in the lists it came from; with _inverse only what it doesn't hold
function __ink_list_all(_l, _inverse) {
	var _r = new InkList(), i, j;
	if (_l.defs == undefined) return _r;
	for (i = 0; i < array_length(_l.defs); i++) {
		if (_l.defs[i] == undefined) continue;
		var _items = _l.defs[i].items;
		for (j = 0; j < array_length(_items); j++) {
			if (_inverse && array_contains(_l.items, _items[j])) continue;
			if (!array_contains(_r.items, _items[j])) array_push(_r.items, _items[j]);
		}
	}
	return _r;
}

/// The items between two ends; an end is an ink value, a number or a list
function __ink_list_range(_l, _min, _max) {
	var _r = new InkList(), i, _n = array_length(_l.items);
	if (_n == 0) return _r;
	var _lo = 0, _hi = 2147483647;
	if (_min.t == __INK_T.INT) _lo = _min.v;
	else if (_min.t == __INK_T.LIST && array_length(_min.v.items) > 0) _lo = __ink_list_min_value(_min.v);
	if (_max.t == __INK_T.INT) _hi = _max.v;
	else if (_max.t == __INK_T.LIST && array_length(_max.v.items) > 0) _hi = __ink_list_max_value(_max.v);
	_r.names = __ink_copy_array(__ink_list_names(_l));
	for (i = 0; i < _n; i++) if (_l.items[i].value >= _lo && _l.items[i].value <= _hi) array_push(_r.items, _l.items[i]);
	return _r;
}

/// Every item moves _by places on in its own list; past the end it is gone
function __ink_list_shift(_l, _by) {
	var _r = new InkList(), i, j, k, _defs = _l.defs;
	if (_defs == undefined) return _r;
	for (i = 0; i < array_length(_l.items); i++) {
		var _it = _l.items[i];
		for (j = 0; j < array_length(_defs); j++) if (_defs[j] != undefined && _defs[j].name == _it.origin) break;
		if (j >= array_length(_defs)) continue;
		var _items = _defs[j].items;
		for (k = 0; k < array_length(_items); k++) if (_items[k].value == _it.value + _by) break;
		if (k < array_length(_items) && !array_contains(_r.items, _items[k])) array_push(_r.items, _items[k]);
	}
	return _r;
}

function __ink_list_compare(_a, _b, _op) {
	var _na = array_length(_a.items), _nb = array_length(_b.items);
	if (_op == __INK_OP.GT || _op == __INK_OP.GE) {
		if (_na == 0) return false;
		if (_nb == 0) return true;
		if (_op == __INK_OP.GT) return __ink_list_min_value(_a) > __ink_list_max_value(_b);
		return __ink_list_min_value(_a) >= __ink_list_min_value(_b) && __ink_list_max_value(_a) >= __ink_list_max_value(_b);
	}
	if (_nb == 0) return false;
	if (_na == 0) return true;
	if (_op == __INK_OP.LT) return __ink_list_max_value(_a) < __ink_list_min_value(_b);
	return __ink_list_max_value(_a) <= __ink_list_max_value(_b) && __ink_list_min_value(_a) <= __ink_list_min_value(_b);
}

/// -1, 0 or 1 for two list names, in the order of a dictionary: not by character code
function __ink_compare_names(_a, _b) {
	if (_a == _b) return 0;
	var _m = string_replace_all(string_lower(_a), "_", " "), _n = string_replace_all(string_lower(_b), "_", " "), i;
	var _same = _m == _n;
	if (_same) {
		_m = _b;    // the same letters: the small ones come first
		_n = _a;
	}
	for (i = 1; i <= min(string_length(_m), string_length(_n)); i++) {
		var _d = string_ord_at(_m, i) - string_ord_at(_n, i);
		if (_d != 0) return _d < 0 ? -1 : 1;
	}
	return string_length(_m) < string_length(_n) ? -1 : 1;
}

/// The items by value, then by the name of their list, then as they were
function __ink_list_sorted(_l) {
	var _r = __ink_copy_array(_l.items), i, j, _n = array_length(_r), _it, _c;
	for (i = 1; i < _n; i++) {
		_it = _r[i];
		for (j = i - 1; j >= 0; j--) {
			_c = _r[j].value - _it.value;
			if (_c == 0) _c = __ink_compare_names(_r[j].origin, _it.origin);
			if (_c <= 0) break;
			_r[j + 1] = _r[j];
		}
		_r[j + 1] = _it;
	}
	return _r;
}

function __ink_list_text(_l) {
	var _s = __ink_list_sorted(_l), _r = "", i;
	for (i = 0; i < array_length(_s); i++) _r += (i > 0 ? ", " : "") + _s[i].name;
	return _r;
}

/// ink keeps in mind which list an empty list came from
function __ink_keep_origins(_old, _new) {
	if (_old == undefined || _old.t != __INK_T.LIST || _new.t != __INK_T.LIST || array_length(_new.v.items) > 0) return;
	var _names = __ink_list_names(_old.v);
	_new.v.names = _names == undefined ? undefined : __ink_copy_array(_names);
}
