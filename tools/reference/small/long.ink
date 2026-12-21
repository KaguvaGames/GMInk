VAR i = 0
VAR sum = 0
-> loop
=== loop
{ i < 2000:
    ~ i++
    { i < 100:
        ~ sum = sum + i
    }
    -> loop
}
Total {sum} after {i}.
-> after
=== after
After.
-> END
