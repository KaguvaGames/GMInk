# GMInk

Interactive stories written in [ink](https://www.inklestudios.com/ink/), inkle's scripting language for branching stories, in GameMaker. Write in inkle's free editor Inky, export to JSON, and let your game tell it. Every function starts with `ink_`.

![The demo: a night in a lighthouse](docs/demo.png)

- **All of ink:** choices, tags, glue, variables, knots and stitches, tunnels, threads, visit counts, sequences, lists, functions, chance.
- **The same as inkle's own runtime,** line by line: see [Tested](#tested).
- **Your functions in the story, the story's functions in your game.** Observe a variable and your bar follows it.
- **Saves** are inkle's own format: the C# and JavaScript runtimes can go on with them, and GMInk with theirs.
- **Flows:** several conversations at the same time in one story.
- **Doesn't stop your game:** a mistake in a story is reported, an endless loop is cut off.
- **All GML.** Nothing native, so it runs wherever GameMaker does.

```gml
// Create
story = ink_load("story.ink.json");
ink_bind(story, "play_sound", function(_name) { audio_play_sound(asset_get_index(_name), 1, false); });
ink_observe(story, "gold", function(_name, _value) { gold = _value; });

// read on
while (ink_can_continue(story)) show_line(ink_continue(story), ink_tags(story));
choices = ink_choices(story);

// the player picks one
ink_choose(story, 0);

// save and load
save_text = ink_save(story);
ink_restore(story, save_text);
```

**Start here:** [the guide](docs/GUIDE.md). All functions: [docs/API.md](docs/API.md).

## When to use it

**A good choice for:**

- Stories with many choices and paths, written in ink with inkle's free editor Inky.
- Teams where a writer works on the story alone and tests it without opening GameMaker.
- Stories that remember what the player did, with saving and several conversations at the same time.

**Better with something else:**

- A few lines of talk without choices: an array of texts or a small JSON file is enough.
- Very long stories on slow phones: loading took 1.6 s for each MB on a Pixel 9, so load once, behind a loading screen.

## The demo

Open `source/GMInk_gml/GMInk.yyp` and run it. A short story about a lighthouse in a storm ([its ink](story/keeper.ink)), with pictures and speakers from tags, oil and bag from variables, a lamp that the story switches on, a radio that is a second flow, and saving. Pick with the mouse, a finger, the number keys, or arrows and Space. Scroll with the wheel or a finger. It fits a phone held upright too.

## Tested

A small program ([tools/reference](tools/reference/README.md)) runs stories with inkle's own C# runtime, version 1.2.1, and writes down every line, tag, choice, warning, error, observed variable, visit count and saved state. GMInk gets the same commands and must say the same, letter by letter.

- **Which stories:** 184, walked 987 times with different choices and random numbers. 175 come from the tests of inkjs, the JavaScript runtime: the stories of ink's own test suite and some more. Nine are ours, for every operator with every pair of kinds, numbers as text, chance, lists, other languages and your own functions.
- **12,837 answers, all the same.** The self-test goes through them twice: once going on with the states that inkle's runtime saved, once with its own.
- **The other way round too:** inkle's runtime loaded the 465 states that GMInk saved on Windows and went on with the same 12,837 answers.
- 304 more checks for what a comparison doesn't show: wrong calls, damaged saves and stories, endless loops, events, 1500 turns without growing, a story 1000 levels deep.

| Platform | Passed | Failed | |
|---|---|---|---|
| Windows 10 | 25,978 | 0 | |
| macOS (Apple silicon) | 25,978 | 0 | |
| Linux (Ubuntu, virtual machine) | 25,978 | 0 | |
| HTML5 (Edge, no window) | 25,978 | 0 | |
| Android (emulator) | 25,978 | 0 | |
| iOS (simulator) | 25,978 | 0 | |
| iOS (simulator), native code (YYC) | 25,978 | 0 | |
| iPhone 13 (real phone) | 25,978 | 0 | |
| iPhone 13 (real phone), native code (YYC) | 25,978 | 0 | |
| Pixel 9 (real phone, Android 17) | 25,978 | 0 | |

GameMaker 2024.14.4. The demo's screens were looked at on Windows, wide and upright; and in Edge, where a script clicked the choices, Save, Load and Radio, used the keys and changed the window's shape.

Where GMInk differs from inkle's runtime, on purpose, is at the end of [the guide](docs/GUIDE.md#15-from-other-runtimes).

## Never tried

- Tablets, and phones other than an iPhone 13 and a Pixel 9.
- Native code (YYC) on Windows, macOS, Linux and Android.
- Firefox, Safari, Opera GX, consoles.
- A big finished game's story. The largest one tested has 75 KB of JSON.
- The demo with a real finger: touching and dragging.
- The demo's screen on Android and iOS (only the self-test ran there, inside the demo).

## Speed

Measured once, with other work going on, so only a rough idea. "Loading" is 264 KB of JSON in 184 files; "a line" is one of a story that also counts, shuffles and offers choices.

| | Loading, for each MB | A line |
|---|---|---|
| Windows | 2.6 s | 1.1 ms |
| macOS | 1.3 s | 0.7 ms |
| Android emulator | 1.5 s | 0.7 ms |
| HTML5 (Edge) | 0.6 s | 0.2 ms |
| iOS simulator, YYC | 0.8 s | 0.3 ms |
| iPhone 13 | 1.1 s | 0.5 ms |
| iPhone 13, YYC | 0.3 s | 0.13 ms |
| Pixel 9 | 1.6 s | 0.7 ms |

Reading is a matter of milliseconds. Loading a very long story can take a second or more: do it on a loading screen, once, and use `ink_reset` to begin again.

## What else there is

Checked in December 2026.

- YoYo Games has no ink extension among its public repositories.
- **GMInk by GMWolf** is an older extension with the same name, listed on inkle's own page of ink integrations. This is another one: it shares no code with it.
- [gmink-redux](https://github.com/stalkerhumanoid/gmink-redux) (MIT) carries that one on. It puts inkle's .NET runtime into a native library: Windows and Linux only, one story at a time, and its author is looking for someone to take it over.
- We found no other ink runtime written in GML.

## Support

GMInk is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits:

> Uses GMInk by Kaguva Games

See [LICENSE](LICENSE). The scripts follow inkle's runtime, which has the MIT licence: give its text with your game as well. It is in [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt), with the licences of the test stories and the demo's font.

GMInk is not made or endorsed by inkle Ltd. ink and Inky are theirs.
