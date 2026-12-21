# title: The Last Keeper
# author: Kaguva Games
// The demo's story. Compile it with inklecate or Inky's "Export to JSON" into source/GMInk_gml/datafiles/story/keeper.ink.json
// Tags the demo understands: "who: name" gives a line a speaker, "scene: name" changes the picture
VAR oil = 2
VAR ship = 0
VAR name = "Keeper"
LIST things = lantern, rope, flare
VAR bag = ()
EXTERNAL lamp(on)
EXTERNAL hour()

-> night

=== night
The storm took the power at {hour()} o'clock. # scene: dark
Out there, a ship is looking for a light that is not on.
"{name}, are you awake?" the radio asks. # who: Ines
"The Marigold is coming in. She'll be at the rocks {~soon|before long|any minute}." # who: Ines
-> stairs

=== stairs
{&The stairs creak.|Wind in the keyhole.|The clock ticks.|Rain on the glass.} {ship > 2: You can hear her horn now.}
~ ship++
{ship > 5: -> too_late}
* [Search the store room] -> store
* {bag ? rope} [Climb out to the boat house] -> boat_house
* [Look out of the window]
    Black water. One small yellow point, {ship < 3:far out|closer than you would like}.
    -> stairs
+ {oil > 0} [Light the lamp # {oil} oil] -> light
+ {bag ? flare} [Fire the flare] -> fire_flare
+ {not store} [Wait]
    You wait. It doesn't help.
    -> stairs

=== store
Shelves, dust, and a spider who has seniority.
- (look)
{bag: Your bag: {bag}.|Your bag is empty.}
* (took_rope) [Take the rope]
    ~ bag += rope
    A good rope. It has saved better people than you.
    -> look
* [Take the flare]
    ~ bag += flare
    One flare, best before {hour() > 12:a long time ago|last spring}.
    -> look
* {took_rope} [Take the lantern as well]
    ~ bag += lantern
    Small, but it burns.
    -> look
* -> stairs
+ [Go back] -> stairs

=== boat_house
The rope holds. In the boat house stands a can, half full.
~ oil += 2
"What are you doing out there?" # who: Ines
* "Shopping."
    She laughs, and the radio crackles with it. # who:
* "My job."
    "I never doubted it," she lies. # who: Ines
- -> stairs

=== light
~ oil--
~ lamp(true)
{The lamp coughs, and then the whole sea has edges. # scene: light|It burns again. # scene: light}
{ oil > 1:
    There is oil enough for the night. -> saved
}
But the flame is low.
+ {oil > 0} [Pour in the last oil]
    ~ oil--
    -> saved
+ [Save the oil]
    ~ lamp(false)
    You turn it down. Dark again. # scene: dark
    -> stairs

=== fire_flare
~ bag -= flare
A red flower opens over the bay. # scene: flare
"We see you!" shouts a voice you don't know. # who: Marigold
"Keep that light of yours burning, will you?" # who: Marigold
~ ship = ship - 2
-> stairs

=== saved
The Marigold turns, slowly, like someone changing their mind. # scene: light
She passes the rocks with {ship < 4:room to spare|the width of a coat}.
"Tell {name} we owe them a drink," says the radio. # who: Marigold
{fire_flare: "And a new flare," says Ines. # who: Ines}
You sat {TURNS_SINCE(-> night)} decisions long in the dark, and {boat_house:went out once|never left the tower}.
-> END

=== too_late
A long, low sound, like a door closing under the sea. # scene: dark
In the morning everybody is on the beach, wet, angry and alive.
"Next time," says Ines, "light the lamp first." # who: Ines
-> END

// The radio is a second flow: it talks while the story waits
=== radio
{Radio check. One, two.|Still here.|You again.} # who: Ines
- (talk)
* [Ask about the ship]
    "The Marigold. Eleven people and a cat." # who: Ines
    -> talk
* [Ask about the oil]
    "{boat_house:You found the can, then.|Look in the boat house. You need a rope to get there.}" # who: Ines
    -> talk
+ [Hang up]
    Click.
    -> DONE
