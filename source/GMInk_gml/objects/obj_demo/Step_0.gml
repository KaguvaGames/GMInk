var _n = array_length(choices), i;
clock += min(delta_time / 1000000, 0.1);
light += ((lamp_on ? 1 : 0) - light) * min(1, delta_time / 400000);
flash = max(0, flash - delta_time / 700000);

// the picture always has the size of the window
var _w = window_get_width(), _h = window_get_height();
if (os_browser != browser_not_a_browser) {
	_w = browser_width;
	_h = browser_height;
	if (_w != window_get_width() || _h != window_get_height()) {
		window_set_size(_w, _h);
		window_set_position(0, 0);
	}
}
if (_w > 0 && _h > 0 && (display_get_gui_width() != _w || display_get_gui_height() != _h)) {
	display_set_gui_size(_w, _h);
	surface_resize(application_surface, _w, _h);
}

// scrolling back: the wheel or a finger
if (mouse_check_button_pressed(mb_left)) {
	dragged = 0;
	drag_y = device_mouse_y_to_gui(0);
} else if (mouse_check_button(mb_left)) {
	var _y = device_mouse_y_to_gui(0);
	dragged += abs(_y - drag_y);
	if (dragged >= 12) scroll += _y - drag_y;
	drag_y = _y;
}
if (mouse_wheel_up()) scroll += 60;
if (mouse_wheel_down()) scroll -= 60;

if (_n > 0) {
	if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) marked = (marked + 1) mod _n;
	if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) marked = (marked + _n - 1) mod _n;
	if (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)) take(marked);
	else for (i = 0; i < min(_n, 9); i++) {
		if (keyboard_check_pressed(ord(string(i + 1)))) {
			take(i);
			break;
		}
	}
}

// pictures for the README: -shots
if (shot_at >= 0) {
	shot_at++;
	if (shot_at == 5) {
		ink_set_seed(story, 5);
		take(0);
		take(0);
		take(0);
	}
	if (shot_at == 90) screen_save("gmink_shot_1.png");
	if (shot_at == 95) {
		take(1);
		enter_radio();
	}
	if (shot_at == 180) screen_save("gmink_shot_2.png");
	if (shot_at == 185) {
		take(array_length(choices) - 1);
		for (i = 0; i < array_length(choices); i++) if (string_pos("Light", choices[i].text) == 1) marked = i;
		take(marked);
	}
	if (shot_at == 300) screen_save("gmink_shot_3.png");
	if (shot_at == 305) window_set_size(420, 800);    // as on a phone held upright
	if (shot_at == 360) screen_save("gmink_shot_4.png");
	if (shot_at == 365) game_end();
}
