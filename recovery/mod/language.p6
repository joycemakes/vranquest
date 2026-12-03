[enu default]

// VRANQUEST Part 6, Adviser to the Prime Minister. A LANGUAGE lump of its own: the engine merges every lump named
// LANGUAGE. Story lines are exactly as written in DESIGN_PARTS.md "Part 6 in full" (steps 0-2, 6, 7) and
// DESIGN_FINALE.md (the desk, the Hill, the Chamber); no quotation marks on screen. A line that starts with NAME: is
// spoken by NAME. Lines marked NEW are the builders' own (the script was silent there). dev13 rewrote the finale.

P6_MAPNAME7 = "Parliament Hill";
P6_MAPNAME8 = "The Chamber";

P6_CHASE_CASE = "PARLIAMENT SECURITY\n\nTHE PHOTOGRAPH COMPLAINT\n\nYour visitor pass has triggered an alert. The officers recognise you.";
P6_CHASE_POLICE1 = "POLICE: Chris Wright. Also known as Vranak. Your visitor pass has triggered a security alert.";
P6_CHASE_POLICE2 = "POLICE: Women reported that you copied their photographs, including their baby pictures, and kept copies in your wallet and stuck them on your wall.";
P6_CHASE_POLICE3 = "POLICE: They repeatedly asked you to delete those pictures. You ignored them. Those are their lives and their privacy.";
P6_CHASE_POLICE4 = "POLICE: The Canadian Criminal Record Bureau flagged your visitor pass. Take the wall pictures down and delete the copies. Stop running.";
P6_CHASE_POLICE5 = "POLICE: He's heading for the Prime Minister's office. Close the side doors!";
P6_CHASE_PM = "TRUDEAU: You're in my office, Chris. One round. Win and I call security off. Put your fists up.";
P6_CHASE_HOWTO = "RUN TO THE PRIME MINISTER'S OFFICE\n\nA/D OR ARROWS: CHANGE LANES\nSPACE OR UP: JUMP\nS OR DOWN: SLIDE\nP: PAUSE\n\nWatch the warnings. Keep a clear route ahead.";
P6_CHASE_COUNTER = "THE FINAL ROUND\n\nSidestep his high flying kick. Hit him as he lands for double damage.\n\nYour single-use phone can call one ally. The final blow is yours.";
P6_OBJ_CHASE = "Escape through the hall to the Prime Minister's office.";

// ---- 1. the front desk
P6_FRONT_1 = "PRIME MINISTER'S OFFICE: We have no record of a Mr Wright. We do seem to have done everything he said.";
P6_FRONT_2 = "RIKKI: You're in the system now. You're a contractor. Don't touch anything.";

// ---- 2. the mission (CS_MISSION)
P6_MISSION_1 = "TRUDEAU: Chris. Can I call you Chris? I've read the letters. All of them.";
P6_MISSION_2 = "TRUDEAU: The one about the socks. I changed the socks.";
P6_MISSION_3 = "VRAN: He seems to be making efforts.";
P6_MISSION_4 = "TRUDEAU: I need an adviser nobody can find on an org chart.";
P6_MISSION_5 = "TRUDEAU: The Leader of the Opposition. Deal with him. Nicely. With the, uh. The thing you do.";
P6_MISSION_6 = "TRUDEAU: And Chris. If it goes badly, you and I settle it the usual way.";

// ---- 3. the desk (DESIGN_FINALE.md 3: one round, six papers, two buttons)
P6_DESK_1 = "TRUDEAU: Did you see a briefing note about my beard?";
P6_DESK_2 = "VRAN: No.";
P6_DESK_3 = "TRUDEAU: Great. Great.";
P6_DESK_4 = "VRAN: Serious matters lightly. Small matters seriously.";
// NEW: how to play it (a card: the large lettering), the two keys under the buttons, the Prime Minister's verdict
P6_DESK_HOWTO = "SIX PAPERS.\n\nSIGN IT: LEFT CLICK OR A.\nBEAM IT OUT OF THE WINDOW: RIGHT CLICK OR D.";
P6_DESK_KSIGN = "LEFT CLICK / A";
P6_DESK_KBEAM = "RIGHT CLICK / D";
P6_DESK_GOOD = "TRUDEAU: Every one of them. You're very good at this. It's a little frightening.";
P6_DESK_MIXED = "TRUDEAU: Some of those went the other way. That's fine. That's politics.";
P6_PROMPT_DESK = "E: sit at your desk";

// ---- 4. the Hill (DESIGN_FINALE.md 4)
P6_CARD_WAR = "THE OPPOSITION HAS BEEN EXPECTING YOU.";
P6_WAR = "I had advised the Prime Minister. Nobody had advised me that the other side had a wizard.";
P6_STAFFER = "STAFFER: Sorry, do you have a pass? Sorry. Is that a staff? Like, a staff staff?";
P6_LOBBYIST = "LOBBYIST: Two minutes of your time, bud.";
P6_SCRUM = "SCRUM: Mr Wright! Mr Wright! Sorry! Mr Wright!";
P6_LEXIE_1 = "LEXIE: Does Justin Trudeau know about you?";
P6_LEXIE_2 = "VRAN: He does now.";
// Rikki at the division doors (DESIGN_PARTS.md, Rikki)
P6_RK_ASK1 = "RIKKI: Give me a second.";
P6_RK_ASK2 = "RIKKI: Hold my coffee. Don't drink it.";
P6_RK_WORK1 = "RIKKI: It's a four-digit code. It's always the year the building opened.";
P6_RK_WORK2 = "RIKKI: Don't say hacking. It's a password reset.";
P6_RK_WORK3 = "RIKKI: Who set this up. Honestly.";
P6_RK_JOST1 = "RIKKI: You're standing in my light.";
P6_RK_JOST2 = "RIKKI: I need twenty seconds. Do the thing with your hands.";
P6_RK_DONE1 = "RIKKI: I'm in.";
P6_RK_DONE2 = "RIKKI: Door.";
P6_HACK_RIKKI = "RIKKI";
P6_HACK_STOPPED = "KEEP THEM OFF HER";
P6_PROMPT_HACK = "E: Rikki, the door";
P6_LOCKED = "Locked. Not yet.";
P6_FLOW = "VRAN: You just keep the flow moving and everybody wins.";

// ---- 5. the Chamber (DESIGN_FINALE.md 5)
P6_SPEAKER = "SPEAKER: Order. Order. Sorry. Order.";
P6_OPP_ROBES = "OPPOSITION LEADER: Nine years I have asked the questions. Tonight I am the answer.";
P6_ANGER = "VRAN: It's not anger I hear. It's contempt.";
P6_NEVER = "OPPOSITION LEADER: You cannot correct me. I was never wrong.";
P6_THATIS = "VRAN: That is the correction.";
P6_NOMEMBER = "SPEAKER: The honourable member is... no longer a member. Sorry.";
// NEW: the cards between the fights, the names on the bars
P6_CARD_WHIP = "THE WHIP.\n\nThree Correction charges per encounter. Use the staff to clear a crowd.\n\nLook for flammable scenery. Draw opponents close, light it and get clear.";
P6_CARD_CRITIC = "THE FINANCE CRITIC.";
P6_CARD_HOUSE = "THE HOUSE LEADER.";
P6_CARD_OPP = "THE LEADER OF THE OPPOSITION.";
P6_CARD_GALLERY = "HE ROSE TO THE PUBLIC GALLERY.\n\nTwo fresh crates can burn the guards on the balcony. Press E nearby or use Ember. Bosses withstand this fire.";
P6_CARD_CORRECT = "HIS STAFF WAS BROKEN. HE TRIED TO UNMAKE ME.\n\nTHREE CHARGES. THREE WARDS.\n\nTHE CORRECTION: HOLD Q, POINT AT IT, LET GO. THEN CLICK AT HIM. EACH CAST BREAKS A WARD.";
P6_CARD_CLEAR = "THEIR EYES CLEARED. THE ONES LEFT STANDING SAT DOWN.";
P6_BOSS_WHIP = "THE WHIP";
P6_BOSS_CRITIC = "THE FINANCE CRITIC";
P6_BOSS_HOUSE = "THE HOUSE LEADER";
P6_BOSS_OPP = "THE LEADER OF THE OPPOSITION";
P6_WARDS = "WARDS";
P6_LEFT = "LEFT";

// ---- 6. the usual way (one round, fists only)
P6_BOUT_1 = "TRUDEAU: That was my job you just did.";
P6_BOUT_SORRY = "TRUDEAU: Sorry. Sorry. That was a good one though.";
P6_BOUT_KO = "TRUDEAU: Good bout. Good bout.";
P6_CARD_BOUT = "ONE ROUND. BARE KNUCKLES.\nRELEASE CLICK TO PUNCH. DODGE, THEN COUNTER.";
P6_CARD_BOUTWIN = "THANK YOU FOR PLAYING.\nVRANQUEST COMPLETE.";
P6_CARD_CARRY = "BRING HIM TO THE WINDOW.\nE: GRAB HIS SCRUFF, THEN E AT THE WINDOW.";
P6_OBJ_CARRY = "Bring Justin to the east window. E grabs his scruff; E by the window throws him.";
P6_OBJ_THROW = "Look down. He is still alive.";

// ---- 7. the last choice
P6_CARD_ROOF = "Lexie was on air. Whatever I thought next, the whole country would hear.";
P6_CHOICE_LAST = "The last Correction. Think yourself Prime Minister. Always have been.";
P6_CHOICE_TAKE = "Take it.";
P6_CHOICE_LEAVE = "Leave it.";
P6_CHOICE_KEYS = "LEFT CLICK / A          RIGHT CLICK / D";
P6_TAKE_JAKE = "JAKE: That's a little grandiose of you, dude.";
P6_CARD_RENT = "Rent is still due on the first.";
P6_PURITY = "PURITY";
P6_LEAVE_1 = "VRAN: I shouldn't be too attached to outcomes.";
P6_AUDREY_BYE = "AUDREY: See you later, Chris.";
P6_THANKS = "VRAN: Thanks for listening.";
P6_CREDITS1 = "VRANQUEST\n\nChris Wright as himself.\nVran, for short. Vranak, online.\nAdviser to the Prime Minister (acting).";
P6_CREDITS2 = "With Audrey, Lexie and Rikki.\nJake, also known as Punany.\nThe household on the Peninsula.\nJeff, in Quebec.";
P6_CREDITS3 = "The Prime Minister appears as satire, on public things only:\nthe socks, the beard, how he sits, the boxing.\nEveryone else in Ottawa is invented.";
P6_CREDITS4 = "Built on Freedoom and GZDoom.\nMusic: Joth and MintoDog (CC0).\n\nThanks for listening.";
P6_CREDITS5 = "“Live twenty-five more years and see,\nNothing will change. There’s no way out.\nDie and you will restart it all\nAs long ago. Things will repeat.”\n\nAlexander Blok\nNight, Street, Lamp, Drugstore (1912)";
// ---- small things (DESIGN_ADDITIONS.md: his real lines)
P6_HEADINGAME = "VRAN: Get your head in the game, kid.";
P6_SCARED = "VRAN: Don't be a pussy. It's okay. We'll all have a good laugh in the end.";

// ---- objectives (NEW)
P6_OBJ_HILL = "Parliament Hill.";
P6_OBJ_LOBBY = "In through the front doors to the front desk.";
P6_OBJ_OFFICE = "The Prime Minister's office. Through the door behind the front desk.";
P6_OBJ_DESK = "Your desk: the room off his office, to the east. E at the desk.";
P6_OBJ_LAWN = "Out onto the lawn: the side door west of his office. The fireworks are in the Canada Day tent.";
P6_OBJ_FIGHT = "Kill them all. %d left.";
P6_OBJ_ON = "On to the chamber.";
P6_OBJ_KEYPAD = "The division door: E at the keypad for Rikki.";
P6_OBJ_HACK = "Keep them off Rikki while she opens the door.";
P6_OBJ_GALLERY = "Up the stairs at the sides to the public gallery.";
P6_OBJ_CORRECT = "Cast the Correction at him: hold Q, pick it from the ring, click. Wards left: %d.";
P6_OBJ_BOUT = "The usual way: box the Prime Minister. Fists only, one round.";
P6_OBJ_ROOF = "The roof. The stairs behind his desk.";

// ---- knocked out (NEW)
P6_KO_THRALL = "Vran was dragged down by the back benches.";
P6_KO_STAFFER = "Vran was asked for his pass.";
P6_KO_LOBBYIST = "Vran was lobbied to death. Nearly.";
P6_KO_SCRUM = "Vran was scrummed.";
P6_KO_RIOT = "Vran was kettled.";
P6_KO_WHIP = "The Whip had the votes.";
P6_KO_CRITIC = "The Finance Critic balanced the books.";
P6_KO_HOUSE = "The House Leader moved to adjourn.";
P6_KO_OPP = "The Leader of the Opposition had the answer.";
P6_KO_PM = "Vran was outboxed by the Prime Minister.";
