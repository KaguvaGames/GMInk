# Every function

Written from the comments in the source by `tools/gen_api.py`. `name = value` is what you get when you leave that argument out.
The [guide](GUIDE.md) shows how they work together.

A wrong call never stops the game: the function returns `false`, `undefined`, `""` or `[]`, and the error goes to `INK_ON_ERROR` and `ink_errors`.

## Loading

### `ink_load(filename)`

Reads a compiled story (.ink.json) from a file, usually an included file. Returns undefined when that fails: ink_load_error tells why

Returns `InkStory`

### `ink_load_string(json)`

Reads a compiled story from text

Returns `InkStory`

### `ink_load_buffer(buffer)`

Reads a compiled story from a buffer, for instance one filled by buffer_load_async. The buffer stays yours

Returns `InkStory`

### `ink_load_error()`

Why the last ink_load, ink_load_string or ink_load_buffer returned undefined; "" when it went well

Returns `String`

### `ink_is_story(story)`

Is this a story?

Returns `Bool`

## Telling the story

### `ink_can_continue(story)`

Is there more text before the next choice or the end?

Returns `Bool`

### `ink_continue(story)`

Runs the story up to the end of the next line and returns that line, with its line end. "" when there is no more

Returns `String`

### `ink_continue_all(story)`

Runs the story up to the next choice or the end and returns all the text. Tags are lost this way: ask for them line by line

Returns `String`

### `ink_continue_timed(story, milliseconds)`

Like ink_continue, but stops after some milliseconds so that a long stretch of logic doesn't stop the picture. True: the line is ready, get it with ink_text. False: call again

Returns `Bool`

### `ink_text(story)`

The line of the last ink_continue

Returns `String`

### `ink_tags(story)`

The tags of the last line: "Hello # happy" has the tag "happy"

Returns `Array<String>`

### `ink_choices(story)`

What the player can choose now: an array of { text, tags, index, source (its path), target (the path it leads to) }. Empty while the story can continue

Returns `Array<Struct>`

### `ink_choice_count(story)`

How many choices there are now

Returns `Real`

### `ink_choose(story, index)`

Takes a choice. Then the story can continue. False when there is no such choice

- `index`: The place in ink_choices, from 0

Returns `Bool`

### `ink_is_over(story)`

Is the story over: no more text and no choices?

Returns `Bool`

### `ink_reset(story)`

Goes back to the very beginning. The game's functions, observers and events stay

## Jumping and places

### `ink_goto(story, path, arguments = [], forget = true)`

Goes to a knot or stitch: "knot", "knot.stitch" or "knot.stitch.label". The next ink_continue tells it. False when there is no such place

- `arguments`: For a knot with parameters
- `forget`: true: leaves the tunnels and threads the story is in; false: comes back to them

Returns `Bool`

### `ink_has_path(story, path)`

Is there a knot, stitch or label at this path?

Returns `Bool`

### `ink_knots(story)`

The names of all knots and functions, in the order of the file

Returns `Array<String>`

### `ink_stitches(story, knot)`

The names of the stitches of a knot

Returns `Array<String>`

### `ink_global_tags(story)`

The tags at the top of the story file, before any text: "# author: someone"

Returns `Array<String>`

### `ink_tags_at(story, path)`

The tags at the top of a knot or stitch, without going there

Returns `Array<String>`

### `ink_visits(story, path)`

How often the player has been at a knot, stitch or label. ink counts only the places that the story itself asks about, unless it was compiled with -c

Returns `Real`

### `ink_turn(story)`

How many choices the player has made since the start; -1 before the first

Returns `Real`

## Variables

### `ink_get(story, name)`

The value of a global variable (VAR): a number, bool, string, InkList, or the path of a divert target as a string. undefined when the story has no such variable

Returns `Any`

### `ink_type(story, name)`

The kind of a global variable: "bool", "int", "float", "string", "list", "target", or "" when there is no such variable

Returns `String`

### `ink_set(story, name, value)`

Changes a global variable. The story must have declared it with VAR. A whole number stays whole (an int in ink) unless the variable holds a float: see ink_float

Returns `Bool`

### `ink_variables(story)`

The names of all global variables, in the order of the story

Returns `Array<String>`

### `ink_observe(story, names, callback)`

Calls function(name, value) when a variable changes: once per ink_continue, after it, with the last value; at once for ink_set

- `names`: One name or an array

Returns `Bool`

### `ink_unobserve(story, callback = undefined, name = undefined)`

Stops ink_observe: for one function, for one variable, or for both together. undefined means every one

### `ink_float(value)`

A number that ink takes as a float, also when it is whole: ink_set(story, "speed", ink_float(2)). In ink 7 / 2 is 3, but 7 / 2.0 is 3.5

Returns `Struct`

### `ink_int(value)`

A number that ink takes as an int, without its fraction, also when the variable holds a float

Returns `Struct`

### `ink_target(path)`

A divert target (-> knot) for a variable or an argument

Returns `Struct`

## Functions

### `ink_bind(story, name, function, ahead = false)`

Gives the story a function of the game for EXTERNAL name(...). What it returns is the value in ink; its arguments are numbers, bools, strings and InkLists

- `ahead`: true: it only works something out, so ink may call it early, while it looks past the end of a line. false: it does something (a sound, a prize), so it runs only when its line comes

Returns `Bool`

### `ink_unbind(story, name)`

Takes back ink_bind

Returns `Bool`

### `ink_allow_fallbacks(story, allow)`

May the story use its own ink function of the same name for an EXTERNAL that isn't bound? Off at the start

### `ink_externals(story)`

The names of all EXTERNAL functions that the story uses

Returns `Array<String>`

### `ink_has_function(story, name)`

Is there a function (or knot) of this name in the story?

Returns `Bool`

### `ink_call(story, name, arguments = [])`

Calls a function that is written in ink, without moving the story. Returns its value; undefined when it returned nothing. The text it printed: ink_call_text

Returns `Any`

### `ink_call_text(story)`

The text that the function of the last ink_call printed

Returns `String`

## Saving and chance

### `ink_save(story)`

The state of the story as text (JSON, the same as inkle's runtimes write): where it is, its variables, visits, choices. Keep it in your save file

Returns `String`: "" when it can't be saved now

### `ink_restore(story, text)`

Goes back to a state of ink_save. False, and nothing changes, when the text is no good

Returns `Bool`

### `ink_set_seed(story, seed)`

Sets the start of the row of random numbers, so that shuffles, RANDOM and LIST_RANDOM come out the same every time. Without it the row is another one on every start

- `seed`: A whole number

## Flows

### `ink_switch_flow(story, name)`

Goes to another flow, or starts one: a second conversation in the same story, with its own place, text and choices. The variables are shared

Returns `Bool`

### `ink_default_flow(story)`

Goes back to the flow the story started in

Returns `Bool`

### `ink_remove_flow(story, name)`

Forgets a flow. When the story is in it, it goes back to the first one

Returns `Bool`

### `ink_flow(story)`

The name of the present flow; "" for the one the story started in

Returns `String`

### `ink_flows(story)`

The names of all flows but the first one

Returns `Array<String>`

## Lists

### `ink_list(story, names = [])`

A new list value (LIST) for ink_set or an argument. Names are "item" or "list.item"

- `names`: Nothing: an empty list

Returns `InkList`

### `ink_list_whole(story, name)`

A list with every item that a LIST of the story defines

- `name`: The name after LIST

Returns `InkList`

### `ink_list_definitions(story)`

The names of all LISTs of the story

Returns `Array<String>`

### `ink_is_list(value)`

Is this a list value?

Returns `Bool`

### `ink_list_add(story, list, name)`

Puts an item in a list. The story's variable changes only with ink_set

- `name`: "item" or "list.item"

Returns `Bool`

### `ink_list_remove(list, name)`

Takes an item out of a list. False when it wasn't in it

- `name`: "item" or "list.item"

Returns `Bool`

### `ink_list_has(list, what)`

Does a list hold an item, or every item of another list?

- `what`: "item", "list.item" or a list

Returns `Bool`

### `ink_list_count(list)`

How many items a list holds

Returns `Real`

### `ink_list_items(list)`

The items of a list, lowest value first: an array of { name, origin (the name of its LIST), value }

Returns `Array<Struct>`

### `ink_list_min(list)`

The item with the lowest value as { name, origin, value }, or undefined for an empty list

Returns `Struct`

### `ink_list_max(list)`

The item with the highest value as { name, origin, value }, or undefined for an empty list

Returns `Struct`

### `ink_list_union(a, b)`

A new list with the items of both

Returns `InkList`

### `ink_list_intersect(a, b)`

A new list with the items that are in both

Returns `InkList`

### `ink_list_without(a, b)`

A new list with the items of a that aren't in b

Returns `InkList`

### `ink_list_invert(list)`

A new list with everything the list doesn't hold, from the LISTs it came from

Returns `InkList`

### `ink_list_equals(a, b)`

Do two lists hold the same items?

Returns `Bool`

## Events and errors

### `ink_on(story, event, callback)`

Calls a function of the game when something happens: INK_ON_ERROR (message, is_warning), INK_ON_CONTINUE (), INK_ON_CHOICE (choice), INK_ON_GOTO (path, arguments), INK_ON_CALL (name, arguments), INK_ON_CALLED (name, arguments, text, result), INK_ON_RESTORE (). One function per event; undefined takes it back. Without an INK_ON_ERROR function, messages go to the output window

### `ink_errors(story)`

The errors since the start or the last ink_clear_errors, at most 100. An error in the story ends it; go on with ink_goto, ink_restore or ink_reset

Returns `Array<String>`

### `ink_warnings(story)`

The warnings since the start or the last ink_clear_errors, at most 100

Returns `Array<String>`

### `ink_clear_errors(story)`

Forgets the errors and warnings
