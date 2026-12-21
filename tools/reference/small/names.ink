VAR score = 1
VAR x = 2
VAR id = 3
VAR prototype = 4
VAR length = 5
VAR self = 6
VAR __proto = 7
VAR health = 8
VAR name = 9
-> constructor
=== constructor
{score} {x} {id} {prototype} {length} {self} {__proto} {health} {name}
{constructor > 9: many}
-> DONE
=== function tiny
{1.000001 == 1.0:
    ~ return 1
}
~ return 0
