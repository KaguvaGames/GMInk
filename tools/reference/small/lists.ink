LIST l1 = (a), b, (c)
LIST l2 = (x), y, z
VAR t = ()
~ t = l1 + l2
{t}
== elsewhere ==
~ t += z
{t}
-> END
== show
{t}
-> DONE
== function count(l)
~ return LIST_COUNT(l)
