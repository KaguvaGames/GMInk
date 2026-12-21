// The demo's own helpers: buttons, text, the switches of the self-test. Not part of GMInk.

/// A switch from an environment variable, the command line (-autotest), the page's address (?autotest=1) or the file demo_switches.txt
function demo_switch(_name) {
	static _file = undefined;
	var i, _p, _v;
	if (_file == undefined) {
		_file = {};
		if (file_exists("demo_switches.txt")) {
			var _f = file_text_open_read("demo_switches.txt"), _w = string_split(file_text_read_string(_f), ";", true);
			file_text_close(_f);
			for (i = 0; i < array_length(_w); i++) {
				_p = string_split(_w[i], "=");
				if (array_length(_p) == 2) variable_struct_set(_file, _p[0], _p[1]);
			}
		}
	}
	if (variable_struct_exists(_file, _name)) return variable_struct_get(_file, _name);
	_v = environment_get_variable("GMINK_" + string_upper(_name));
	if (is_string(_v) && _v != "") return _v;
	for (i = 0; i <= parameter_count(); i++) {
		_p = parameter_string(i);
		if (_p == "-" + _name) return "1";
		if (string_pos(_name + "=", _p) == 1) return string_delete(_p, 1, string_length(_name) + 1);
	}
	return "";
}

/// Text in a column. Returns its height; draws only when _alpha is above 0
function demo_text(_left, _top, _text, _width, _size, _colour = c_white, _alpha = 1) {
	var _s = _size / 44;    // the font is 44 pixels high
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	if (_alpha > 0) draw_text_ext_transformed_colour(_left, _top, _text, 56, _width / _s, _s, _s, 0, _colour, _colour, _colour, _colour, _alpha);
	return string_height_ext(_text, 56, _width / _s) * _s;
}

/// A button. True when it was clicked. _chosen: is it the marked one? Leave it out, and it lights up under the mouse
function demo_button(_left, _top, _width, _height, _text, _size, _chosen = undefined, _enabled = true) {
	var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
	var _over = _enabled && _mx >= _left && _my >= _top && _mx < _left + _width && _my < _top + _height;
	var _lit = _chosen == undefined ? _over : _chosen;
	draw_set_alpha(_lit ? 0.95 : 0.75);
	draw_set_colour(_lit ? #2f5b7c : #1b3348);
	draw_roundrect_ext(_left, _top, _left + _width, _top + _height, 14, 14, false);
	draw_set_alpha(1);
	demo_text(_left + _size * 0.6, _top + (_height - demo_text(0, 0, _text, _width - _size * 1.2, _size, 0, 0)) / 2, _text, _width - _size * 1.2, _size, _enabled ? c_white : #7f93a3);
	return _over && mouse_check_button_released(mb_left) && obj_demo.dragged < 12;
}
