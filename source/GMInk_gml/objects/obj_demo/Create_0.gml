/// The demo: tells story/keeper.ink. Everything between the story and the game is in this event
depth = 0;
dragged = 0;
if (demo_switch("autotest") != "") {
	instance_create_depth(0, 0, 0, obj_demo_test);
	instance_destroy();
	exit;
}

told = [];              // lines so far: { text, who, kind, born }
choices = [];
marked = 0;             // the choice the arrow keys or the mouse are on
mouse_was_x = device_mouse_x_to_gui(0);
mouse_was_y = device_mouse_y_to_gui(0);
scroll = 0;             // how far the reader has gone up
scene = "dark";
light = 0;              // the lamp: 0 off, 1 on
lamp_on = false;
note = "";
note_until = 0;
flash = 0;
clock = 0;
shot_at = demo_switch("shots") != "" ? 0 : -1;

story = ink_load("story/keeper.ink.json");
if (story == undefined) {
	show_error(ink_load_error(), true);
	exit;
}

// functions of the game that the story calls
ink_bind(story, "lamp", function(_on) { lamp_on = _on; });
ink_bind(story, "hour", function() { return 11; }, true);      // it only answers a question: ink may ask early
ink_allow_fallbacks(story, true);

// the numbers at the top follow the story's variables
oil = ink_get(story, "oil");
bag = string(ink_get(story, "bag"));
ink_observe(story, "oil", function(_name, _value) { oil = _value; flash = 1; });
ink_observe(story, "bag", function(_name, _value) { bag = string(_value); flash = 1; });
ink_on(story, INK_ON_ERROR, function(_message, _warning) { say(_message); });

say = function(_text) {
	note = _text;
	note_until = current_time + 3000;
};

/// Tells everything up to the next choice
tell = function() {
	while (ink_can_continue(story)) {
		var _text = string_trim(ink_continue(story)), _tags = ink_tags(story), _who = "", i;
		for (i = 0; i < array_length(_tags); i++) {
			if (string_pos("who: ", _tags[i]) == 1) _who = string_delete(_tags[i], 1, 5);
			if (string_pos("scene: ", _tags[i]) == 1) scene = string_delete(_tags[i], 1, 7);
		}
		if (_text != "") array_push(told, { text: _text, who: _who, kind: 0, born: clock });
	}
	choices = ink_choices(story);
	marked = 0;
	scroll = 0;
};

take = function(_index) {
	array_push(told, { text: "> " + choices[_index].text, who: "", kind: 1, born: clock });
	ink_choose(story, _index);
	tell();
	// the radio hung up: back to the story
	if (ink_flow(story) == "radio" && array_length(choices) == 0) leave_radio();
};

/// The radio is a flow: another conversation in the same story, that leaves the first one where it is
enter_radio = function() {
	ink_switch_flow(story, "radio");
	ink_goto(story, "radio");
	array_push(told, { text: "You press the button of the radio.", who: "", kind: 1, born: clock });
	tell();
};

leave_radio = function() {
	ink_remove_flow(story, "radio");
	choices = ink_choices(story);
	marked = 0;
};

save = function() {
	var _file = file_text_open_write("gmink_demo_save.txt");
	file_text_write_string(_file, json_stringify({ ink: ink_save(story), told: told, scene: scene, lamp: lamp_on, clock: clock }));
	file_text_close(_file);
	say("Saved.");
};

restore = function() {
	if (!file_exists("gmink_demo_save.txt")) {
		say("Nothing saved yet.");
		return;
	}
	var _file = file_text_open_read("gmink_demo_save.txt"), _j = undefined;
	try { _j = json_parse(file_text_read_string(_file)); } catch (_e) { }
	file_text_close(_file);
	if (_j == undefined || !ink_restore(story, _j.ink)) {
		say("That save can't be read.");
		return;
	}
	told = _j.told;
	scene = _j.scene;
	lamp_on = _j.lamp;
	clock = _j.clock;
	refresh();
	say("Back to where you saved.");
};

refresh = function() {
	oil = ink_get(story, "oil");
	bag = string(ink_get(story, "bag"));
	choices = ink_choices(story);
	marked = 0;
	scroll = 0;
};

restart = function() {
	ink_reset(story);
	told = [];
	scene = "dark";
	lamp_on = false;
	refresh();
	tell();
};

tell();

if (os_browser != browser_not_a_browser) window_set_position(0, 0);    // at the corner of the page: no scroll bars
