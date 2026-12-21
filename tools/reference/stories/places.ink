// COUNT ALL VISITS: tunnels, threads, functions, jumps
VAR gold = 10
VAR where = -> hall
CONST TOP = 3
-> hall
=== hall
{hall == 1: You arrive.|{hall == 2: Again?|Visit {hall}.}} # place: hall # gold {gold}
<- people(hall)
<- things(-> hall)
+ [Down] -> down(TOP) -> 
    Up again, {gold} gold. -> where
+ {hall > 3} [Leave] -> leave
= corner
The corner. {corner} {TURNS_SINCE(-> hall)}
-> DONE
=== people(n)
* {n < 3} "Hello[!"]," you say to person {n}. <>
    They nod.
    * * (nod) [Nod] You nod{nod > 1: again}.
    * * [Wave] You wave. ~ pay(gold, 1)
    - - ~ pay(gold, 2)
    -> hall
=== things(-> back)
+ [Look {|again|once more|for the {!4th|5th|6th} time}] {&One|Two|Three} {stopping:
    - first
    - second
    - and so on
    }
    -> back
=== down(n)
{n <= 0: ->->}
Stair {n}. {inner(n)}
-> down(n - 1) ->
{n == TOP: ->-> aside}
->->
=== aside
Aside. {down} stairs so far, {READ_COUNT(-> down)} by count.
-> hall
=== leave
You leave with {gold} gold{gold > 5:, rich|, poor}. {leave.never}
{ gold:
- 1: one
- 2: two
- else: many
}
-> END
= never
-> END
=== function pay(ref purse, much)
~ purse = purse - much
~ return purse
=== function inner(n)
~ temp k = n * 2
{ k mod 4 == 0:
    ~ return "even {k}"
- else:
    odd <>
    ~ return k
}
