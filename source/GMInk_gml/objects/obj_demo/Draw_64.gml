var _w = display_get_gui_width(), _h = display_get_gui_height(), i, k;
var _tall = _h > _w, _u = clamp(min(_w / (_tall ? 420 : 1100), _h / (_tall ? 760 : 620)), 0.6, 4);    // one unit: a pixel on a small phone
var _size = 19 * _u, _pad = 18 * _u;
draw_set_font(fnt_story);

// ------------------------------------------------------------------ the picture: night, sea, tower, light
var _sky = scene == "flare" ? #4a1d2a : merge_colour(#0a1420, #1c3a52, light), _sea = _h * 0.72, _tower = _tall ? _w * 0.82 : _w * 0.86, _top = _h * 0.3;
draw_rectangle_colour(0, 0, _w, _sea, #050a12, #050a12, _sky, _sky, false);
draw_rectangle_colour(0, _sea, _w, _h, merge_colour(_sky, c_black, 0.35), merge_colour(_sky, c_black, 0.35), #03070c, #03070c, false);
if (light > 0.02) {
	var _turn = -clock * 30;
	gpu_set_blendmode(bm_add);
	for (k = 0; k < 2; k++) {
		var _a = _turn + k * 180, _far = max(_w, _h) * 1.4;
		draw_primitive_begin(pr_trianglelist);
		draw_vertex_colour(_tower, _top, #ffe9a8, 0.55 * light);
		draw_vertex_colour(_tower + lengthdir_x(_far, _a - 7), _top + lengthdir_y(_far, _a - 7) * 0.35, #ffe9a8, 0);
		draw_vertex_colour(_tower + lengthdir_x(_far, _a + 7), _top + lengthdir_y(_far, _a + 7) * 0.35, #ffe9a8, 0);
		draw_primitive_end();
	}
	gpu_set_blendmode(bm_normal);
}
var _t = 26 * _u;
draw_set_colour(#0d1822);
draw_ellipse(_tower - _t * 5, _sea - _t, _tower + _t * 5, _sea + _t * 2.4, false);
draw_primitive_begin(pr_trianglestrip);
draw_vertex_colour(_tower - _t * 0.6, _top + _t, #203446, 1);
draw_vertex_colour(_tower + _t * 0.6, _top + _t, #142330, 1);
draw_vertex_colour(_tower - _t, _sea, #203446, 1);
draw_vertex_colour(_tower + _t, _sea, #142330, 1);
draw_primitive_end();
draw_set_colour(merge_colour(#1a2a38, #ffe9a8, light));
draw_rectangle(_tower - _t * 0.5, _top - _t * 0.6, _tower + _t * 0.5, _top + _t * 0.8, false);
draw_set_colour(#0d1822);
draw_triangle(_tower - _t * 0.8, _top - _t * 0.6, _tower + _t * 0.8, _top - _t * 0.6, _tower, _top - _t * 1.4, false);
draw_rectangle(_tower - _t * 0.85, _top + _t * 0.8, _tower + _t * 0.85, _top + _t, false);

// ------------------------------------------------------------------ the text, from the bottom up
var _col = min(_w - _pad * 2, 720 * _u), _left = _tall ? _pad : max(_pad, _w * 0.06), _row = _size * 2.6, _bar = _row + (_tall ? _size * 1.3 : 0), _bottom = _h - _pad, _n = array_length(choices), _heights = [], _all = 0;
draw_set_alpha(0.55);
draw_set_colour(c_black);
draw_rectangle(_left - _pad, 0, _left + _col + _pad, _h, false);
draw_set_alpha(1);
for (i = 0; i < _n; i++) {
	_heights[i] = max(_size * 2.2, demo_text(0, 0, $"{i + 1}. {choices[i].text}", _col - _size * 1.2, _size, 0, 0) + _size * 0.9);
	_all += _heights[i] + _size * 0.45;
}
if (_n == 0) _all = _size * 2.8;
var _ends = _bottom - _all - _size * 0.5, _y = _ends, _total = 0, _space = _ends - _bar - _pad;
for (i = array_length(told) - 1; i >= 0; i--) {
	var _line = told[i], _who = _line.who != "";
	_total += demo_text(0, 0, _line.text, _col, _size, 0, 0) + _size * 0.5 + (_who ? _size * 1.1 : 0);
}
scroll = clamp(scroll, 0, max(0, _total - _space));
_y += scroll;
for (i = array_length(told) - 1; i >= 0 && _y > _bar; i--) {
	var _line = told[i], _who = _line.who != "", _height = demo_text(0, 0, _line.text, _col, _size, 0, 0) + _size * 0.5;
	_y -= _height + (_who ? _size * 1.1 : 0);
	if (_y > _ends) continue;
	var _see = clamp((clock - _line.born) * 3, 0.15, 1) * clamp((_y - _bar + _size) / (_size * 2), 0, 1) * clamp((_ends - _y - _height + _size * 0.6) / _size + 1, 0, 1);
	if (_see <= 0) continue;
	if (_who) demo_text(_left, _y, string_upper(_line.who), _col, _size * 0.72, #f2b45c, _see);
	demo_text(_left, _y + (_who ? _size * 1.1 : 0), _line.text, _col, _size, _line.kind == 1 ? #8fb7d3 : c_white, _see);
}

// ------------------------------------------------------------------ choices
_y = _bottom - _all;
var _picked = -1, _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0), _moved = _mx != mouse_was_x || _my != mouse_was_y;
mouse_was_x = _mx;
mouse_was_y = _my;
for (i = 0; i < _n; i++) {
	if (_moved && _mx >= _left && _mx < _left + _col && _my >= _y && _my < _y + _heights[i]) marked = i;    // a resting mouse leaves the arrow keys alone
	if (demo_button(_left, _y, _col, _heights[i], $"{i + 1}. {choices[i].text}", _size, i == marked)) _picked = i;
	_y += _heights[i] + _size * 0.45;
}
if (_n == 0 && demo_button(_left, _y, _col, _size * 2.2, "The end. Tell it again", _size, true)) restart();

// ------------------------------------------------------------------ the bar at the top
draw_set_colour(#0b141d);
draw_rectangle(0, 0, _w, _bar, false);
var _small = _size * 0.82, _bw = _size * (_tall ? 3.9 : 4.4), _bh = _size * 1.8, _bx = _w - _pad * 0.6 - _bw, _by = (_row - _bh) / 2, _radio = ink_flow(story) == "";
if (demo_button(_bx, _by, _bw, _bh, "Load", _small)) restore();
_bx -= _bw + _size * 0.4;
if (demo_button(_bx, _by, _bw, _bh, "Save", _small)) save();
_bx -= _bw + _size * 0.4;
if (demo_button(_bx, _by, _bw, _bh, "Radio", _small, undefined, _radio && _n > 0) && _radio && _n > 0) enter_radio();
var _bagtext = bag == "" ? "" : "   Bag: " + bag, _colour = merge_colour(c_white, #f2b45c, flash);
if (_tall) demo_text(_pad, _row, $"Oil: {oil}{_bagtext}", _w - _pad, _small, _colour);
else demo_text(_pad, (_bar - _small * 1.27) / 2, $"Oil: {oil}{_bagtext}", _bx - _pad * 2, _small, _colour);
if (current_time < note_until) {
	var _nh = demo_text(0, 0, note, _col, _size, 0, 0) + _size;
	draw_set_colour(#f2b45c);
	draw_roundrect_ext(_left, _bar + _size * 1.6, _left + _col, _bar + _size * 1.6 + _nh, 14, 14, false);
	demo_text(_left + _size * 0.6, _bar + _size * 2.1, note, _col - _size * 1.2, _size, #0b141d);
}
if (_picked >= 0) take(_picked);
draw_set_colour(c_white);
