# Comparing with inkle's own runtime

`reference.cs` runs stories with inkle's C# runtime and compiler and writes down every line, tag, choice, warning, error, observed variable, visit count and saved state. GMInk's self-test runs the same commands and must say the same.

Needed: Windows with .NET (tested with 10) and the compiler of the .NET Framework that comes with Windows, Git Bash, and `inklecate_windows.zip` of [ink v1.2.1](https://github.com/inkle/ink/releases/tag/v1.2.1), unpacked.

```bash
bash build.sh <folder with ink-engine-runtime.dll and ink_compiler.dll> <work folder>
cd <work folder>
bash run.sh make <inkjs>/src/tests/inkfiles/original <repo>/tools/reference/stories conformance.txt   # -> datafiles/test
bash run.sh pack <repo>/tools/reference/small small.txt                                               # -> datafiles/test
bash run.sh json <repo>/story/keeper.ink keeper.ink.json                                              # -> datafiles/story
bash run.sh check gmink_autotest_saves.txt      # written by GMInk's self-test: inkle's runtime goes on with GMInk's saves
```

- `stories/`: our own stories for what the test stories of ink don't reach: every operator with every pair of kinds, numbers as text, chance, other languages, lists, places, glue, functions of the game.
- `small/`: the stories of the tests that are written in GML (`scr_demo_test`).
- The other stories come from [inkjs](https://github.com/y-lohse/inkjs) 2.4.0, whose test files are the stories of inkle's own `Tests.cs` and some more. Stories that test only the compiler's error messages aren't used: there is nothing to run.

In `conformance.txt`, `@` starts a story and its JSON is on the next line. Lines that start with `=` are commands (`=C` continue, `=P 1` take a choice, `=S` load this saved state, ...), the lines after them what must come of it.

Each story is walked up to six times with other choices and other random numbers, once from each knot, and each function without parameters is called. In the middle of the walks the state is saved and loaded.
