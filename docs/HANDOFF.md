# For whoever works on this next

## How it is put together

| Where | What |
|---|---|
| `source/GMInk_gml/scripts/GMInk` | everything a game calls (`ink_...`), and the struct `InkStory` |
| `GMInk_values` | the kinds of value, arithmetic, numbers as text, .NET's random numbers |
| `GMInk_lists` | `InkList` and what ink does with lists |
| `GMInk_read` | JSON into content and into saved states |
| `GMInk_run` | the machine: steps, output, glue, choices, threads, tunnels, visits, variables, functions |
| `GMInk_save` | saving and restoring |
| `scr_demo`, `obj_demo` | the demo |
| `scr_demo_test`, `obj_demo_test` | the self-test |
| `story/keeper.ink` | the demo's story |
| `tools/reference` | the program that asks inkle's own runtime what is right |

The code follows inkle's C# runtime, version 1.2.1, function by function. When a new version of ink comes out: compare its `ink-engine-runtime` folder with 1.2.1, change the same places, make `conformance.txt` again with the new `.dll` files and run the self-test.

The project files (.yyp, .yy) are written by `tools/gen_project.py`: run it after adding an included file or a resource. `tools/gen_api.py` writes `docs/API.md` from the comments above the functions. `tools/make_fonts.py` draws the demo's font.

## Running the self-test

Environment variable `GMINK_AUTOTEST=1`, the argument `-autotest`, `?autotest=1` in a browser, or an included file `demo_switches.txt` with `autotest=1`. The log ends with `RESULT=PASS` or `RESULT=FAIL`.

- `tools/windows/run_windows.ps1 -Work <folder>` builds a copy with Igor and runs it. `-Yyc` makes native code (needs Visual Studio with C++ and GameMaker's Windows YYC module; never run to the end yet: the module was missing), `-Shots` takes the demo's pictures. `run_task.ps1` does the same as a scheduled task, for a computer reached over SSH.
- `tools/web/run_web.ps1 -Work <folder>` builds for HTML5 and runs it in a hidden Edge.
- `tools/mac/run_mac.sh`, `tools/mac/run_ios_sim.sh`, `tools/linux/run_linux.sh`, `tools/windows/apk.ps1`. `KIND=YYC` before `run_ios_sim.sh` makes native code.

`datafiles/test/conformance.txt` holds the stories, the commands and inkle's answers; [tools/reference](../tools/reference/README.md) says how it is made and what the lines mean. The self-test goes through it twice: with the states inkle's runtime saved, and with its own. Its own go into `gmink_autotest_saves.txt`, which `reference.exe check` gives back to inkle's runtime.

## What is easy to get wrong

- **Numbers.** GameMaker's `==` takes numbers less than 0.00001 apart as equal, ink doesn't: floats are compared with the sign of their difference. Every float result is cut to 32 bits. Whole numbers wrap at 32 bits, and must never become -0: some platforms print it.
- **`json_parse` can't read a story:** it makes 2 and 2.0 the same, and ink doesn't.
- **Names as struct keys** get a `$` in front, so that a story may have a variable `x`, `score` or `toString`.
- **Functions of the game** are called with `method_call`. `script_execute_ext` forgets the struct a method belongs to.
- **Identity matters:** ink tells an observer about a new value *object*, even an equal one. An item named on its own (`~ pot = large`) is one shared object, so setting it twice isn't a change.
- **Looking ahead.** After a line end the story runs on in a copy, to see whether glue comes. What the copy changes goes to a patch (`__ink_copy_state`, `__ink_apply_patch`). A function bound without `true` stops that.
- **Depth.** GameMaker on Windows crashes, without an error, at some hundred calls within calls. Stories are therefore read without recursion; other JSON (saves) may be 100 levels deep.
- **Emoji in a browser** take 6 bytes in a buffer (`buffer_text`), but `string_byte_length` says 4: let the buffer grow.
- **Saves aren't always the same text as inkle's:** the order of names differs, and inkle names the first of two equal calls in a row in `previousContentObject`. Loading comes to the same.
- **HTML5:** no two statics in one statement, no field named like a built-in function if it is read by name.
- **The demo's window in a browser:** the web option "Full scale" and `window_set_position(0, 0)`. With "Keep aspect ratio" the picture slides down when the window changes its shape.
