VAR round = 0
-> top
=== top
~ round++
Round {round}. {~One|Two|Three} {round mod 2 == 0: even|odd} {&a|b|c}.
{top mod 10 == 0: Ten more.}
+ [Left {round}] You go left. # step
+ [Right] You go right<>
- , and on.
-> top
=== function deep(n)
{ n <= 1:
    ~ return 1
}
~ return 1 + deep(n - 1)
