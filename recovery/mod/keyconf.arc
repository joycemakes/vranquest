// dev10 arcade bridge: the web page presses one of these keys when a mini-game ends (see zscript/vrk_arcade.zs).
// F13 F14 F15 are on no ordinary keyboard; the keypad 7 8 9 set is a second route in case F13-F15 do not reach the engine.
alias vrk_arc_miss "set vrk_arcade_result 1"
alias vrk_arc_fair "set vrk_arcade_result 2"
alias vrk_arc_good "set vrk_arcade_result 3"
alias vrk_arc_miss2 "set vrk_arcade_result 1"
alias vrk_arc_fair2 "set vrk_arcade_result 2"
alias vrk_arc_good2 "set vrk_arcade_result 3"
alias vrk_arc_heartbeat "set vrk_arcade_result 4"
defaultbind F13 vrk_arc_miss
defaultbind F14 vrk_arc_fair
defaultbind F15 vrk_arc_good
defaultbind F16 vrk_arc_heartbeat
defaultbind KP7 vrk_arc_miss2
defaultbind KP8 vrk_arc_fair2
defaultbind KP9 vrk_arc_good2
