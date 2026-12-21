# Guide

How to put a story written in [ink](https://www.inklestudios.com/ink/) into a GameMaker game. Every function with its arguments is in [API.md](API.md). How to write ink itself is in inkle's own [Writing with ink](https://github.com/inkle/ink/blob/master/Documentation/WritingWithInk.md).

## 1. From ink to your game

1. Write the story in [Inky](https://github.com/inkle/inky), inkle's free editor, or in any text editor.
2. Turn it into JSON: in Inky **File, Export to JSON**, or with inkle's compiler: `inklecate -o story.ink.json story.ink`.
3. Add `story.ink.json` to your project as an **included file**. Use lower-case names: Linux, Android and iPhone care about capitals.
4. Copy the six scripts of the folder `GMInk` into your project (drag them from the demo project's asset browser, or export them there as a local package): `GMInk`, `GMInk_values`, `GMInk_lists`, `GMInk_read`, `GMInk_run`, `GMInk_save`. Nothing else is needed.

GMInk reads the JSON, not the `.ink` text. Stories compiled by ink 1.0 and newer work.

## 2. Tell the story

```gml
// Create
story = ink_load("story.ink.json");
if (story == undefined) show_error(ink_load_error(), true);

// whenever the player wants to read on
while (ink_can_continue(story)) {
    var _line = ink_continue(story);        // one line, with its line end
    var _tags = ink_tags(story);            // ["who: Ines", "angry"]
}
choices = ink_choices(story);               // [{ text, tags, index, source, target }, ...]

// when the player picks one
ink_choose(story, 0);
```

After `ink_choose` go back to the loop. `ink_is_over` says when there is neither text nor a choice left. `ink_continue_all` gives everything up to the next choice as one text.

A story is a struct. There is nothing to destroy, and you can have as many as you like at the same time.

## 3. Tags

ink doesn't know what a tag means; your game decides.

```ink
"Who's there?" # who: Ines
* Run away # key: r
```

- `ink_tags` gives the tags of the last line, and each choice has its own `tags`.
- `ink_global_tags` gives the tags at the very top of the file, before the story has begun.
- `ink_tags_at(story, "knot")` gives the tags at the top of a knot without going there.

## 4. Variables

```gml
ink_get(story, "gold");             // number, bool, text, InkList, or undefined
ink_set(story, "gold", 12);         // true, or false when the story has no VAR gold
ink_observe(story, "gold", function(_name, _value) { gold_shown = _value; });
ink_observe(story, ["hp", "mana"], update_bars);
ink_unobserve(story, update_bars);
```

An observer is called once after a line in which the variable changed, with its last value. After `ink_set` it is called at once.

**Whole numbers and fractions.** GameMaker has one kind of number, ink has two: `7 / 2` is `3`, but `7 / 2.0` is `3.5`. GMInk gives ink a whole number as an int and any other as a float. A variable that holds a float stays one, also when you set it to a whole number. To decide yourself, use `ink_float(2)` or `ink_int(2)`; both also work as arguments and as results of your functions. Floats are 32 bits wide, as in inkle's runtime: `0.1` comes back as `0.10000000149`.

`ink_target("knot")` makes a divert target (`-> knot`) for a variable that holds one. `ink_get` gives it as text.

## 5. Jump

```gml
ink_goto(story, "chapter_two");             // a knot
ink_goto(story, "chapter_two.market");      // a stitch
ink_goto(story, "meet", ["Ines", 3]);       // === meet(who, times)
```

The next `ink_continue` tells it. Tunnels and threads the story was in are left; with `false` as the last argument they stay, and the story returns to them.

`ink_has_path` says whether a place exists, `ink_knots` and `ink_stitches` list them, `ink_visits` counts how often the player was there. ink only counts places the story itself asks about, unless it was compiled with "count all visits" (`inklecate -c`; Inky does it always).

## 6. Your functions in ink

```ink
EXTERNAL play_sound(name)
EXTERNAL day()
~ play_sound("door")
It is {day()}.
```

```gml
ink_bind(story, "play_sound", function(_name) { audio_play_sound(asset_get_index(_name), 1, false); });
ink_bind(story, "day", function() { return "Monday"; }, true);
```

**The last argument matters.** ink reads a little past the end of a line, to see whether glue (`<>`) joins the next one. A function that *does* something (a sound, a prize) must not run early: leave the argument out, and it runs exactly once, when its line comes. A function that only *answers* gets `true`: ink may call it early and more than once. Only such a function can be used inside a text or a choice.

When a story runs outside the game, for example in Inky, write an ink function with the same name. `ink_allow_fallbacks(story, true)` lets GMInk use it too for a function you didn't bind.

If a function isn't bound at all, the first `ink_continue` reports it and returns `""`.

## 7. ink's functions in your game

```ink
=== function price(thing, friend)
{friend: Cheap!}
~ return 10
```

```gml
var _price = ink_call(story, "price", ["rope", true]);   // 10
var _words = ink_call_text(story);                       // "Cheap!\n"
```

This doesn't move the story. It may be called at any time, also inside a function you bound.

## 8. Lists

```gml
var _bag = ink_get(story, "bag");               // an InkList: string(_bag) is "rope, flare"
if (ink_list_has(_bag, "rope")) { }
ink_list_add(story, _bag, "lantern");
ink_set(story, "bag", _bag);                    // only now does the story know
ink_set(story, "bag", ink_list(story, ["rope", "things.flare"]));
```

A list you get is a copy. `ink_list_items` gives its items as structs `{ name, origin, value }`, lowest value first. There is also `ink_list_union`, `ink_list_intersect`, `ink_list_without`, `ink_list_invert`, `ink_list_equals`, `ink_list_min`, `ink_list_max`, `ink_list_count` and `ink_list_whole`.

## 9. Save

```gml
var _text = ink_save(story);        // put it in your save file
ink_restore(story, _text);          // later, with a story loaded from the same file
```

The text is the same JSON that inkle's runtimes for C# and JavaScript write, and either side can go on with the other's. It holds the place, the text of the last line, the choices, all variables that changed, visits, the random numbers and all flows. It doesn't hold the lines before the last one, or your functions and observers.

A save that is damaged, or older than ink 0.9, is refused: `ink_restore` returns `false` and the story stays as it was. When the story has changed since the save, GMInk goes to the nearest place that still exists and gives a warning. Variables that are new get their first value.

`ink_reset` starts from the beginning.

## 10. Flows

A flow is a second conversation in the same story, with its own place, text and choices. The variables are shared.

```gml
ink_switch_flow(story, "radio");    // starts it, or goes back to it
ink_goto(story, "radio_talk");
// ... tell it as usual ...
ink_default_flow(story);            // the first conversation is where it was
ink_remove_flow(story, "radio");    // forget it
```

## 11. Chance

A story begins with another row of random numbers each time. `ink_set_seed(story, 7)` makes shuffles, `RANDOM` and `LIST_RANDOM` come out the same, and the same as in inkle's C# runtime with that seed. (inkle's JavaScript runtime uses other random numbers.)

## 12. Errors

GMInk doesn't stop your game. Errors in the story and wrong calls go to one function:

```gml
ink_on(story, INK_ON_ERROR, function(_message, _is_warning) { show_debug_message(_message); });
```

Without it they go to the output window. `ink_errors` and `ink_warnings` keep the last 100, `ink_clear_errors` forgets them. After an error in the story, it can't continue by itself: go on with `ink_goto`, `ink_restore` or `ink_reset`.

An error inside **your own** function is not caught. GameMaker shows it as always.

A story that goes round in circles without a line is stopped after `INK_STEP_LIMIT` steps (250,000, changeable in the script `GMInk`).

## 13. Events

`ink_on` takes one function for each: `INK_ON_CONTINUE` `()`, `INK_ON_CHOICE` `(choice)`, `INK_ON_GOTO` `(path, arguments)`, `INK_ON_CALL` `(name, arguments)`, `INK_ON_CALLED` `(name, arguments, text, result)`, `INK_ON_RESTORE` `()`. `undefined` takes it back.

## 14. Long stretches of logic

A line usually takes much less than a frame. If your story does heavy work between two lines, cut it into pieces:

```gml
// Step
if (thinking && ink_continue_timed(story, 4)) {     // at most about 4 milliseconds
    thinking = false;
    show_line(ink_text(story));
}
```

While it returns `false`, you can't save, jump, call or switch flows.

## 15. From other runtimes

| inkle's runtime | GMInk |
|---|---|
| `new Story(json)` | `ink_load`, `ink_load_string`, `ink_load_buffer` |
| `canContinue`, `Continue()`, `ContinueMaximally()` | `ink_can_continue`, `ink_continue`, `ink_continue_all` |
| `ContinueAsync(ms)`, `asyncContinueComplete` | `ink_continue_timed` |
| `currentText`, `currentTags`, `currentChoices` | `ink_text`, `ink_tags`, `ink_choices` |
| `ChooseChoiceIndex(i)` | `ink_choose` |
| `ChoosePathString(path, reset, args)` | `ink_goto(story, path, args, reset)` |
| `variablesState["x"]`, `ObserveVariable` | `ink_get`, `ink_set`, `ink_observe` |
| `BindExternalFunction(name, f, lookaheadSafe)` | `ink_bind` |
| `EvaluateFunction(name, out text, args)` | `ink_call`, `ink_call_text` |
| `state.ToJson()`, `state.LoadJson()`, `ResetState()` | `ink_save`, `ink_restore`, `ink_reset` |
| `state.VisitCountAtPathString(path)` | `ink_visits` |
| `SwitchFlow`, `SwitchToDefaultFlow`, `RemoveFlow` | `ink_switch_flow`, `ink_default_flow`, `ink_remove_flow` |
| `globalTags`, `TagsForContentAtPath` | `ink_global_tags`, `ink_tags_at` |
| `onError`, `onDidContinue`, ... | `ink_on` |

Differences, all on purpose:

- Errors are reported, never thrown.
- Division by zero is an error in the story. inkle's C# runtime stops the program there.
- There is a step limit for endless loops.
- A choice that ink takes by itself (`* -> knot`) stays hidden after loading a save. inkle's C# runtime 1.2.1 shows it as an empty choice then.
- The names in a save are in alphabetical order, so the same state always gives the same text.
