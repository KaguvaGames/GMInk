// Functions of the game
EXTERNAL act(a, b)
EXTERNAL name(s)
EXTERNAL quiet()
EXTERNAL fallback(x)
Start
~ act(1, 2.5)
Line two {act(true, "x")} done {name("bob")}
{quiet()}
~ temp t = name("eve")
Then {t} {fallback(4)}
~ quiet()
~ quiet()
<> glued?
* [Ask {fallback(1)}] {name("ann")}
- ~ act(-> last, 1)
-> last
=== last
Last {quiet() > 0: no|yes}
-> END
=== function fallback(x)
~ return x * 2
