# title: Tour
# author: Kaguva Games
VAR gold = 3
VAR name = "Ada"
Welcome, {name}. # voice: guide
You have {gold} gold.
+ [Cellar] -> cellar(1, "rat")
+ Garden # key: g
    -> garden
=== garden
# place: garden
Roses. {gold} gold, <>
~ gold++
then {garden + gold - 1}.
-> DONE
= pond
# wet
Fish.
-> DONE
=== cellar(n, what)
{n} {what}.
{cellar > 5: Again.}
-> DONE
=== function add(a, b)
~ return a + b
=== function shout(what)
{what}!
