// Random numbers, shuffles and lists by chance
LIST col = red, green, blue, white, black
VAR i = 0
VAR left = 60
-> again
=== again
{left > 0:
    ~ left--
    {RANDOM(1, 6)} {RANDOM(0, 1000000)} {RANDOM(-50, 50)} {RANDOM(-2000000000, 100000000)} {LIST_RANDOM(LIST_ALL(col))} {~a|b|c|d|e} {shuffler()} {~once|twice}
    -> again
}
{SEED_RANDOM(42)}{RANDOM(1, 100)} {RANDOM(1, 100)} {SEED_RANDOM(-7)}{RANDOM(1, 100)} {SEED_RANDOM(2147483647)}{RANDOM(1, 100)} {SEED_RANDOM(-2147483647 - 1)}{RANDOM(1, 100)} {RANDOM(5, 5)}
{RANDOM(6, 1)}
-> END
=== function shuffler
{shuffle once:
- one
- two
- three
- four
}
{shuffle stopping:
- uno
- dos
- tres
}
{shuffle:
- eins
- zwei
- drei
- vier
- fünf
- sechs
- sieben
}
