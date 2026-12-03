[enu default]

// VRANQUEST Part Five remade (dev14): Truth to Power, Quebec City, the Ministry of Conformity (MAP05).
// Story lines exactly as DESIGN_PART5_QUEBEC.md has them (no quotation marks on screen). NAME: lines are spoken in
// NAME's box; lines with no name are Vran narrating. Lines marked INVENTED are this builder's, where the design is
// silent (listed in dev14/MERGE.md). Everyone in the Ministry is invented.

PQ_MAPNAME = "Truth to Power: Quebec";

// ---- why he goes (one card and two lines)
PQ_CARD_ENVELOPE = "His Letter to the Prime Minister came back to Jake's basement in a brown envelope, stamped in red: NON CONFORME. A second sheet: intercepted in Quebec City by the Ministry of Conformity. May be collected in person, between 10:00 and 10:05, with form 27-B.";
PQ_N_READ = "They read my Letter. In a building. Without me.";
PQ_JAKE_GO = "JAKE: Then go to the building, dude.";
PQ_CARD_PART5 = "PART FIVE: TRUTH TO POWER. QUEBEC CITY. THE MINISTRY OF CONFORMITY.";

// ---- 0. the plaza and the lobby
PQ_JEFF_1 = "JEFF: Oh hey. It's you. I got out of horns. This is steadier.";
PQ_JEFF_2 = "JEFF: Take a number, bud.";
PQ_JEFF_3 = "JEFF: I can't serve you before thirteen. That's not me, that's the board.";
PQ_N_JEFF = "Jeff had been helpful once. That was a different building.";
PQ_TICKET = "Your number: 4,000,216. NOW SERVING 12.";                 // INVENTED (the design's numbers)
PQ_CARD_ALARM = "THE ALARM. NOW SERVING: EVERYONE.";                    // INVENTED card

// ---- 1. Inspections: the Inspector General
PQ_IG_HELLO = "INSPECTOR GENERAL: Your staff is eleven centimetres over.";
PQ_IG_CALL1 = "INSPECTOR GENERAL: Forty centimetres.";                  // INVENTED
PQ_IG_CALL2 = "INSPECTOR GENERAL: Two metres. Exactly.";               // INVENTED
PQ_IG_CALL3 = "INSPECTOR GENERAL: Ninety. Ninety-one.";                 // INVENTED
PQ_IG_CALL4 = "INSPECTOR GENERAL: Out of tolerance.";                   // INVENTED
PQ_IG_FOLD = "INSPECTOR GENERAL: Folding.";                             // INVENTED
PQ_IG_DIE = "INSPECTOR GENERAL: Within... tolerance.";

// ---- 3. the Notary twins
PQ_NOT_SIGNED = "NOTARY: Signed.";
PQ_NOT_WITNESSED = "NOTARY: Witnessed.";

// ---- 4. the Deputy Minister
PQ_DM_HELLO = "DEPUTY MINISTER: Take a seat. There are no seats.";     // INVENTED
PQ_DM_TAPE1 = "DEPUTY MINISTER: Section four.";                         // INVENTED
PQ_DM_TAPE2 = "DEPUTY MINISTER: Subsection b.";                         // INVENTED
PQ_DM_TAPE3 = "DEPUTY MINISTER: In triplicate.";                        // INVENTED
PQ_DM_FORMS = "DEPUTY MINISTER: Then we will need the forms.";          // INVENTED
PQ_DM_FORMAT = "DEPUTY MINISTER: Your Letter was not in the approved format.";
PQ_VRAN_THOUGHT = "VRAN: It was a thought.";
PQ_DM_FORMAT2 = "DEPUTY MINISTER: We have a format for those.";
PQ_DM_AGAIN = "DEPUTY MINISTER: Resubmit.";                             // INVENTED (a second beam)
PQ_DM_REJECTED = "DEPUTY MINISTER: Rejected. Next.";                    // INVENTED (a missed beam)
PQ_DM_APPROVED = "DEPUTY MINISTER: ...Approved.";
PQ_CARD_LETGO = "The tape lets go. Of everything in the building.";     // INVENTED card (the design's words)
PQ_CARD_OUT = "He takes the Letter and walks out through a building of people who have stopped.";   // the design's stage direction, as a card
PQ_CARD_END = "END OF PART FIVE (QUEBEC)";
PQ_N_END = "I had my Letter back. It had been read. I would have to send a stronger one. Then on to Toronto.";

// ---- objectives (INVENTED wording)
PQ_OBJ_DESK = "Reclaim your intercepted Letter. Take a number from Jeff or the machine, then file the form.";
PQ_OBJ_WAIT = "Clear the waiting room: %d left.";
PQ_OBJ_UP = "Take the lift up (E at the panel).";
PQ_OBJ_F1 = "Clear Inspections: %d left.";
PQ_OBJ_IGDOOR = "Through the door: the Inspector General.";
PQ_OBJ_IG = "The Inspector General (%d%%). Hit him while the rule is folded.";
PQ_OBJ_F2 = "Clear the Archive: %d left. Archivists up on the ledges and in the tubes.";
PQ_OBJ_STAMPDOOR = "Into the stamping hall.";
PQ_OBJ_STAMP = "The Stamp (%d%%). Watch the shadow. Shoot the red piston on the upstroke.";
PQ_OBJ_LETTER = "Your intercepted Letter is in the tray. Pick it up so you can take it to Ottawa.";
PQ_OBJ_TOP = "Take your Letter to the top: the lift, E at the panel.";
PQ_OBJ_F3 = "Clear the Translation Pool: %d left.";
PQ_OBJ_NOTARY = "The Notary twins: kill both within ten seconds of each other.";
PQ_OBJ_DM1 = "The Deputy Minister (%d%%). Shoot her when a drawer is open.";
PQ_OBJ_DM2 = "The forms (%d%%). Cast Storm to clear the paper: hold Q and pick it from the ring.";
PQ_OBJ_DM3 = "The Deputy Minister is stamping your Letter (%d%%). Hit her with everything.";

// ---- on screen (INVENTED)
PQ_FLOOR0 = "THE MINISTRY OF CONFORMITY. THE LOBBY.";
PQ_FLOOR1 = "FLOOR 1: INSPECTIONS";
PQ_FLOOR2 = "FLOOR 2: THE ARCHIVE";
PQ_FLOOR3 = "FLOOR 3: THE TRANSLATION POOL";
PQ_FLOOR4 = "TOP FLOOR: THE DEPUTY MINISTER";
PQ_WEAK_IG = "THE RULE IS FOLDED: HIT HIM NOW";
PQ_WEAK_STAMP = "THE PISTON: SHOOT IT NOW";
PQ_WEAK_DM = "A DRAWER IS OPEN: NOW";
PQ_WEAK_CLEAR = "THE PAPER IS CLEAR: NOW";
PQ_COUNTER = "COUNTERSIGNED IN %d";
PQ_BIND = "TAPED: MOVE TO BREAK FREE";
PQ_PROMPT_TALK = "E: talk";
PQ_PROMPT_TICKET = "E: take a number";
PQ_PROMPT_COOLER = "E: a drink of water";
PQ_PROMPT_LIFT = "E: up";
PQ_PROMPT_LIFTNO = "E: the lift (not yet)";
PQ_LIFT_NOTYET = "Not yet. The floor is not clear.";
PQ_LOCK = "Staff only. It opens when the floor is clear.";
PQ_HINT_DESK = "Go to Jeff at the far counter. Press E to take ticket 4,000,216.";
PQ_HINT_LIFT = "The lift panel is at the far end. E to go up.";
PQ_HINT_DOOR = "The door is open. Go through.";
PQ_HINT_IG = "Wait for him to fold the rule, then hit him hard.";
PQ_HINT_STAMP = "Keep moving. When it rises, shoot the red piston on top.";
PQ_HINT_LETTER = "Your Letter is in the tray where the Stamp fell.";
PQ_HINT_NOTARY = "Get them both low, then finish them close together.";
PQ_HINT_DM = "Shoot her while a drawer is open and glowing.";
PQ_HINT_DM2 = "Storm clears the paper: hold Q, point at Storm, let go.";
PQ_STICKER = "STICKER: %s";
PQ_STK_NUMBER = "Took a number";
PQ_STK_JEFF = "Jeff lives";
PQ_STK_TOL = "Within tolerance";
PQ_STK_COUNTER = "Countersigned";
PQ_STK_APPROVED = "Approved";

// ---- names (tags) and deaths
PQ_TAG_PENSIONER = "a pensioner with a ring binder";
PQ_TAG_COURIER = "a courier";
PQ_TAG_CLERK = "a clerk";
PQ_TAG_SECURITY = "building security";
PQ_TAG_INSPECTOR = "an inspector";
PQ_TAG_COMPLIANCE = "a compliance officer";
PQ_TAG_ARCHIVIST = "an archivist";
PQ_TAG_TRANSLATOR = "a translator";
PQ_TAG_TUBE = "a pneumatic tube";
PQ_TAG_JEFF = "Jeff";
PQ_TAG_BOARD = "the NOW SERVING board";
PQ_TAG_COOLER = "a water cooler";
PQ_TAG_LIFT = "the lift";
PQ_TAG_INSPGEN = "the Inspector General";
PQ_TAG_STAMP = "the Stamp";
PQ_TAG_NOTARY = "a Notary";
PQ_TAG_MINISTER = "the Deputy Minister";
PQ_OB_FOE = "%o was processed.";
PQ_OB_INSPGEN = "%o was measured and found wanting.";
PQ_OB_NOTARY = "%o was notarised.";

// b12 QS
VRQ_PROMPT_WATER = "E: open the sprinklers";
VRQ_WATER_ON = "Sprinklers on. The floor is clear for seven seconds.";
