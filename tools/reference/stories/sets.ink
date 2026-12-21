// List work
LIST kettle = cold, (boiling), recently_boiled
LIST pot = (small) = 2, medium = 5, large
LIST same = small = 7, cold
VAR bag = ()
VAR other = (kettle.cold, pot.small, same.small)
{kettle} {pot} {other} {bag} {LIST_COUNT(other)}
~ bag += kettle
~ bag += (pot.medium, same.cold)
{bag} {LIST_MIN(bag)} {LIST_MAX(bag)} {LIST_VALUE(bag)} {LIST_VALUE(pot.large)} {LIST_INVERT(bag)} {LIST_ALL(bag)}
{bag ^ other} {bag - other} {bag + other} {other - bag}
{bag ? kettle} {bag ? ()} {bag has pot.small} {bag hasnt pot.small} {bag == other} {bag != other} {bag > other} {bag < other} {bag >= other} {bag <= other}
{kettle > kettle.cold} {pot >= pot.medium} {pot < large} {pot + 1} {pot + 3} {pot + 4} {pot - 1} {LIST_ALL(pot) - pot}
{LIST_RANGE(LIST_ALL(pot), 2, 5)} {LIST_RANGE(LIST_ALL(pot), medium, large)} {LIST_RANGE(LIST_ALL(bag), 1, medium)} {LIST_RANGE(LIST_ALL(kettle), 9, 1)}
~ kettle++
{kettle} {kettle(1)} {kettle(3)} {kettle(9)} {pot(5)} {pot(3)}
~ kettle++
{kettle} {LIST_ALL(kettle)} {LIST_INVERT(kettle)}
~ bag -= LIST_ALL(kettle)
{bag} {bag:full|empty}
~ bag = ()
{bag} {LIST_ALL(bag)} {LIST_INVERT(bag)} {bag:full|empty} {not bag} {LIST_MIN(bag)} {LIST_VALUE(bag)}
{kettle && pot} {kettle || ()} {bag == ()} {kettle == recently_boiled} 
* [one {pot}] {LIST_RANDOM(LIST_ALL(pot))} -> next
* [two {other}] {LIST_RANDOM(other)} -> next
=== next
~ pot = large
~ temp t = LIST_ALL(pot)
~ t -= large
{pot} {t} {LIST_INVERT(t)}
+ {t ? medium} [again] -> next
+ [stop] -> END
