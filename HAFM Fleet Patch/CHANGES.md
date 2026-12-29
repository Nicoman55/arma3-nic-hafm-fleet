# NIC HAFM Fleet Patch - changes

Config patch for the original HAFM NAVY mods (Workshop 1118982882 and 1523363834). Contains no HAFM files.

## v0.1 (16.12.2026)

* Naval guns (Mk45 127 mm, Mk45 Mod 4, OTO 76 mm SR, A-190 100 mm, Type 210 100 mm, H/PJ-38 130 mm): new fire mode NIC_Direct with full charge and AI ranges 50 / 1500 / 4500 m, hidden from players. The AI can now fire these guns at what it sees; before, all their modes had AI range 0 (artillery only).
* Front turrets of 052D, Arleigh Burke, MEKO TN, MEKO HN: maxElev 65 -> 85 (like Admiral, FREMM, Roussen, Buyan). Removes the artillery range gaps (e.g. 052D 130 mm: only 3.5-4.5, 9.0-11.8 and 11.3-14.8 km reachable).
* HAFM boats attached to a ship take no damage (HandleDamage on every machine via CBA class init), like the multiplayer fix of the "Code Tweaks" fork, own implementation.

## v0.2 (16.12.2026)

* 130 mm H/PJ-38 (Type 052D, real designation H/PJ-45, derived from the AK-130): 20 rounds per minute (reloadTime 0.75 -> 3 s, all modes), "Long" charge 0.47 -> 0.5864 = 23 km maximum range (was 14.8 km). With 85 deg elevation the three charges cover 785 m - 23 km without gaps.

## v0.3 (16.12.2026)

* Type 052D loadout after the real ship's 64 launch cells: 32 HHQ-9 (new magazine NIC_HHQ9_32rnd_Mag, was 10), 4 YJ-18 anti-ship missiles (HAFM 3M-54T Kalibr anti-ship missile, was 8 YJ-83), 28 CJ-10 cruise missiles (was 14).
* 4 of the 8 anti-ship tubes are marked "not available" after HAFM's ship setup (NIC_HAFM_fnc_loadout052D); HAFM's AI anti-ship counter set to 4.

## v0.4 (17.12.2026)

* 130 mm H/PJ-38 (Type 052D): changing to the next 40 round magazine takes 30 s (magazineReloadTime 1 -> 30).

## v0.5 (17.12.2026)

* Anti-missile radar replaced by our own version (HAFM_fnc_ShipAntiMissileRadar now points to functions\fn_shipRadar.sqf; HAFM's file untouched). HAFM's radar tracked every missile, so the CIWS shot down the ship's own CJ-10 at launch (probe run 3, both ships). Ours ignores missiles of the ship's own or a friendly side: side of the shooter, or for HAFM's scripted cruise missiles (no shooter) the side of the ship they were launched from. Also no more "Missile Alert" for own launches.
* Type 052D front gun: traverse +-170 -> 360 deg (HAFM's model animation allows +-360). The gun got stuck at the limit when the shorter way to the target crossed the stern.
* NIC_Direct mode: charge 1 -> the weapon's longest artillery charge (130 mm 0.5864, Mk45 / A-190 / Type 210 0.47, Mk45 Mod 4 / OTO 76 mm 0.36). Charge 1 raised the artillery computer's maximum range (130 mm: 40 km instead of 23 km).

## v0.6 (17.12.2026)

* Anti-missile radar: a ship always ignores the cruise missiles it launched itself, even if its side is unknown. Probe run 4: the second 052D (no crew group, only HAFM's CIWS agents, side unknown) still shot down its own CJ-10; the crewed 052D's CJ-10 flew and hit its target.

## v0.7 (17.12.2026)

* 30 mm CIWS (Type 730 on the 052C/052D, Kashtan): new round NIC_B_30mm_HEI_Tracer_Red, high-explosive incendiary like the real guns. Based on the vanilla 30 mm HE (30 on impact + 8 blast damage within 3 m, explodes on impact), HAFM's speed (1036 m/s) and range (6 s flight time, about 4 km). Before: HAFM's solid round, 28 on impact, 2 within 0.5 m, no explosive. Config only, no scripts.
* HAFM's Phalanx variants (20 mm) keep HAFM's solid round; the real Phalanx fires tungsten penetrators.

## v0.8 (17.12.2026)

* Gun CIWS (Type 730, Kashtan, Phalanx variants; not the RAM launchers) engage enemy infantry while no missile is within reach:
  * soldier on foot, alive and conscious, not captive, inside the CIWS arc, within 2500 m (CBA setting "CIWS vs infantry: range", 0 = off), known to the ship's crew, no friendly soldier within 8 m;
  * free line of fire from the gun (terrain, buildings and the own ship block it), checked every 0.5 s;
  * aim with lead and drop (flight simulated with the ammo's air friction), fires only when the barrel is within 0.5 deg;
  * bursts of 1 s, 1.5 s pause, max 4 bursts per soldier, then he is left alone for 30 s.
* HAFM_fnc_CIWS_Search now points to our own version (functions\fn_ciwsSearch.sqf): missile handling as in HAFM (hands over to HAFM's CIWS_Attack), plus the infantry engagement. Missiles always come first. HAFM's files untouched.
* Ships whose crew has no group (only HAFM's CIWS agents, side unknown) do not engage infantry.

## v0.9 (17.12.2026)

* CIWS vs infantry: a soldier counts as spotted if the ship's crew or any friendly group with a unit within 3 km of the ship knows him (knowsAbout >= 1.5): drones, spotters, other ships. Test 17.12: only the OPFOR drone had spotted the infantry, the 052D's crew never did, so the CIWS did not fire.
* Debug log (CBA setting "CIWS vs infantry: debug log", default off): RPT lines NIC_HAFM|CIWS with TARGET (who spotted him), LOST (reason), BURST (aim error, lead, drop, flight time, rounds left), DONE, and a SCAN summary every 10 s.

## v0.10 (17.12.2026)

* CIWS also engages crewed enemy light vehicles: cars, MRAPs, wheeled APCs, trucks, motorbikes, static weapons and boats with config armor below 500 (no tanks, tracked APCs, aircraft or warships). Nearest valid target first; up to 8 bursts per vehicle (4 per soldier).

## v0.11 (17.12.2026)

* Cruise missiles fly 150-200 m above ground / sea instead of 60-80 m (probe run 6: a CJ-10 flew into a slope 1.4 km before its target; HAFM measures the height straight below the missile, without look-ahead). HAFM_fnc_CruiseMissile_Move points to our own version for the dive after launch and the cruise; launch, pop-up and final dive run HAFM's own script, read from HAFM's PBO at run time.

## v0.12 (17.12.2026)

* CIWS vs ground targets: probe run 7 shows the CIWS picked the Badger at 467 m but never fired in 220 s (the barrel never came within 0.5 deg). Now the watched point is shifted by the remaining aim error every 0.5 s (closed loop, max about 6 deg), the fire threshold is 1 deg, and the debug log writes an AIM line every 3 s (aim error, correction, bursts).

## v0.13 (17.12.2026)

* CIWS vs ground targets: barrel direction from the gun's memory points (gunEnd -> gunBeg). weaponDirection returns no direction for HAFM's CIWS turrets (probe run 8: aim error always exactly 90 deg, so it never fired).

## v0.14 (17.12.2026)

* CIWS operator without own targeting: disableAI AUTOTARGET, TARGET, AIMINGERROR, AUTOCOMBAT, so only our script and HAFM's missile defence aim the gun.

## v0.15 (17.12.2026)

* Fire mode NIC_Direct removed from all naval guns (Mk45, Mk45 Mod 4, OTO 76, A-190, Type 210, H/PJ-38). The AI never fired it by itself, and with it selected the 130 mm gunner refused every artillery order beyond 4.5 km (its AI range) - probe run 9: plain artillery orders fired only at 4.2 km (hits 2-40 m), all orders at 5-10 km were refused at once. 130 mm keeps 20 rpm, 23 km and the 30 s magazine change.
* CIWS vs ground targets: aiming with lockCameraTo plus correction (the watch order did not follow the correction: 1.3 deg left, run 9); correction up to about 8.6 deg; the lock is released when there is no ground target and as soon as a missile comes. CIWS operator keeps his normal AI (no disableAI).

## v0.16 (17.12.2026)

* CIWS vs ground targets: lead with the target's motion relative to the ship (the rounds keep the ship's motion; run 10: the ship manoeuvred at up to 38 km/h). Aim correction below 10 deg every frame with 12 % of the remaining error (was the full error every 0.5 s).

## v0.17 (17.12.2026)

* Cruise missiles at moving targets: if the launching ship has the variable NIC_HAFM_cruiseTarget (object) at launch, the target position follows the object every 30 s during the cruise (CBA setting "Cruise missiles: target update (s)", 0 = never). The random spread of the shot is kept, the final approach goes to the last updated position. HAFM's target array is changed in place (found with isEqualRef). Debug log (CIWS debug setting): NIC_HAFM|CRUISE target update lines.

## v0.18 (17.12.2026)

* Cruise missile height: smooth hold of 175 m above the highest ground / sea along the next 3 s of flight (look-ahead at 0-3 s). Wanted pitch from the height error (0.15 deg per m, -12..+20 deg), pitch change at most 8 deg/s. Before: HAFM's on/off pitching at the band edges (+2 deg per frame below, -1.5 above, up to +50 / -30 deg), the missile hopped up and down (seen in game, run 12); measured band in run 12: 147-203 m, markers hit 9-14 m.

## v0.19 (17.12.2026)

* CIWS vs infantry / light vehicles: no more spraying. A burst starts only when the barrel has been within 0.2 deg of the aim point for 0.3 s (was: under 1 deg). During the burst the trigger is held only while the barrel is within 0.3 deg (checked every frame). The aim correction is frozen during a burst and works frame-rate independent (about 4 x the error per second, was 12 % per frame). Probe run 13: the correction kept moving during the bursts, the barrel swept up to 8 deg, over 100 m at 1.5 km.
* Debug (NIC_HAFM_ciwsDebug): new SPREAD line per burst. Every 5th round's explosion point is compared with the target's position at that moment: miss distance, size of the hit pattern, centre short/long and left/right, largest aim error during the burst, frames without trigger.

## v0.20 (17.12.2026)

* Cruise missiles: the height hold now really holds. HAFM's steering (HAFM_fnc_CruiseMissile_Direction) aimed at the target on the ground and turned the nose down by up to 0.6 deg per frame, the v0.18 height hold only turned the missile body by 0.13 deg per frame and not its flight path. Result: pitch -2..0 deg the whole cruise, missile sinking to 20-30 m above ground before the target (probe run 15). Now HAFM's steering is only used for the heading (waypoint given at the missile's own height), the pitch is our own (kept in a missile variable), and the velocity follows the missile's direction.
* CIWS vs infantry / light vehicles: bursts are hard limited to 3 s (normally 1 s), and every burst, also one cut short or one for a target that is gone, is followed by at least 2 s without fire (was 1.5 s; a new target started the next burst right away).

## v0.21 (24.12.2026)

* Fuel tanks: HAFM ships inherited 12 litres from Arma's small boats and were empty after about 25 minutes. Now: 052C/D, Arleigh Burke, Replenishment 50,000 l; MEKO, FREMM, Admiral Grigorovich 35,000 l; Buyan-M, Roussen, HSY-56A 20,000 l; CB90 3,000 l. Not tested in game yet.

## v0.22 (25.12.2026)

* Admiral Grigorovich: "Get Into Right Zodiac" works (typo in HAFM's config).
* New action "Jump overboard" on all HAFM ships: puts the player into the water beside the hull. HAFM offers no exit while a ship moves. Not tested in game yet.

## v0.23 (25.12.2026)

* New: CB90 attack boat for CSAT (`HAFM_CB90_OPF`), same model and weapons as HAFM's AAF version. Not tested in game yet.

## v0.24 (25.12.2026)

* Own damage model for the ships: hull strength per ship (CB90 2.5, gunboat and Roussen 15, Buyan 25, MEKO and Admiral 60, FREMM and Replenishment 70, 052C/D 80, Arleigh Burke 90 rounds of 120 mm AP). Large AP rounds count more, HE splash less, autocannons do not hurt the hull of big ships. At most 3 GBU-12 or 2 cruise missiles sink every ship. HAFM's own missiles and torpedoes unchanged. Setting "Ships: toughness (%)", 0 = Arma's own model.
* threat[] of the ships 0.8 / 0.9 / 0.7 (was 0), so that AI vehicles see them as an enemy worth shooting at. To be tested.

## v0.24.1 (25.12.2026)

* Heavy hits on ships are written to the log (NIC_HAFM|DAMAGE).

## v0.25 (25.12.2026)

* armor 100 for all big ships: AI vehicles (Badger 40 mm, Slammer 120 mm) now fire their cannons at them and find them by themselves (tested in the target test of the range: above 150 the Badger does not fire). The strength of the ships does not change, it comes from the own damage model.
* HAFM's own weapons are part of the own damage model now: heavy torpedo and 3M-54 at most 2 hits, Harpoon class and light torpedo at most 3, HAFM cruise missiles at most 2. Guns by their values, the 100 mm like a 100 mm.
* Rifles and machine guns do no damage to big ships.
* The setting "Ships: toughness (%)" starts at 25, Arma's own model is no longer available (it would be far too soft with armor 100).

## v0.26 (25.12.2026)

* Deck guns fire by themselves (100, 127, 130 mm and the 76 mm of the FREMM; HAFM built them as artillery with AI range 0). Targets: spotted enemy tanks, APCs, other vehicles and boats up to 4 km (setting), free line of fire, no friends or civilians within 40 m. Nearest first, armour and warships count as half as far away. Aiming method from the mod NIC Vehicle Probe.
* The first shot misses, every impact corrects the aim. Difficulty 0-7 (same factor per level): pause 14 -> 3 s, first error 5 -> 1.5 % of the distance, spread 1 -> 0.3 %, correction 35 -> 80 % of the miss per shell.
* A gun that is shot up stays silent. A player in the gunner's seat keeps control.
* AI crews of ships with such a gun get full spotting skill (spotDistance, spotTime).
* Debug log NIC_HAFM|GUN, on for now.

## v0.27 (25.12.2026)

* CB90 of CSAT (HAFM_CB90_OPF) has its own paint: CSAT hex camouflage, hull number 702. Painted from scratch (source in "texture source"), contains nothing of HAFM's texture.

## v0.28 (25.12.2026)

* New CSAT sailor (NIC_HAFM_NAVYMAN_CSAT, "Naval Crew (hex)"): hex uniform and helmet of Arma's unarmed CSAT soldier. Crew of all CSAT ships (Grigorovich, Buyan, 052C, 052D, replenishment ship, CB90) instead of HAFM's man with cap and sunglasses. Ships already placed in a mission keep their old crew.

## v0.29 (25.12.2026)

* Every CIWS gun has 4 spare magazines (setting "CIWS guns: spare magazines"). When the gun is empty, changing takes 30-60 s (random), the gun is silent meanwhile, against missiles as well. The RAM missile launchers are not affected. Log lines RELOAD / RELOADED.

## v0.30 (25.12.2026)

* Admiral Grigorovich and Buyan carry 4 anti-ship missiles instead of 8. With their 4 cruise missiles that makes 8, like the 8 launch cells of the real ships.

## v0.31 (25.12.2026)

* All deck guns of all HAFM ships need 30 s to change the magazine, like the 130 mm of the 052D before (HAFM: 1 s to 15 s).
* The deck gun script keeps its target while the magazine is changed.

## v0.32 (25.12.2026)

* Test of the deck gun (Chris): aim good, 16 shells on a Slammer, most of them within 10 m, but hardly any effect.
* Steady ship: while the deck gun fires or a cruise missile is launched, the ship brakes to below 5 km/h and does not turn. Only if the own superstructure or the arc of the gun is in the way it turns slowly to the target. Not with a torpedo in the water and not in a fight against warships.
* From difficulty 3 on ships defend themselves with cruise missiles against tanks, APCs and artillery vehicles which hit them: spotted, 500 m - 20 km, no friends or civilians within 200 m, one missile at a time, at most 2 per attacker, reaction time 30 s (difficulty 0) to 5 s (7).
* Own final flight for these missiles, HAFM's needs a long run-up.
* Friendly drones report targets up to 8 km from the ship (other groups 3 km).
* The setting "Deck guns: difficulty" is called "Ships: difficulty" now.

## v0.33 (25.12.2026)

* The ship acts on what its drones report (mod NIC HAFM Drone Test v0.6), up to 8 km (setting), reaction time 90 s (difficulty 0) to 10 s (7).
* Indirect fire: the script looks for the charge and angle with the shortest flight over the hills. The ship aims at the last reported position. One ranging shot first, the next one after its impact. Corrections only as long as a drone sees the target.
* The deck gun fires at infantry and static weapons as well. Order: attackers, soft vehicles and APCs, static weapons, infantry, tanks last. At most 12 shells on infantry and tanks, 25 on others, then a break of 60 s for this target.
* Cruise missiles at reported targets: from difficulty 5 on tanks (also tracked APCs) and artillery vehicles, from 6 on wheeled APCs as well. One missile stays in reserve for self defence, not at 7.
* High shots go over the own superstructure, so the ship has to turn less.
* Running aground: 10-30 km/h 5-20 % hull damage, above up to 50 % and engine damage, below 10 km/h none. Once per grounding, never sinks the ship. Not for the CB90.

## v0.34 (25.12.2026)

* Range for drone reports up to 24 km (default 24 km). Every gun ends at its own reach.
* Cruise missiles are shown on the map: yellow triangle and thin yellow line (setting, for tests).
* Fixed: cruise missiles at vehicles flew into steep hills. They check the terrain on the whole way now, climb over hills and come down behind them.
* Fixed: shells which hit a ridge spoiled the aim. The gun changes to high shots then, and plans with more air above hills.
* Fixed: running aground was never noticed (the keel was not found). Now with the draught of the ship: 6 m, Buyan and the small gunboats 2.7 m.
* Gun turret which does not follow is released once and starts again; the log shows how far it is off.

## v0.35 (25.12.2026)

* Cruise missiles: the impact can be heard up to 8 km away (HAFM: 2 km with a very steep fall, almost silent at 1.7 km). Close by HAFM's sound, farther away Arma's distant heavy bomb and its echo.
* Flight sound of the cruise missiles twice as loud, audible from 1500 m (HAFM: 400 m).

## v0.36 (25.12.2026)

* Missile camera of the Vehicle Probe for every cruise missile: small picture top right with distance, height and speed, until 4 s after the impact, one at a time (setting, for tests).

## v0.37 (25.12.2026)

* Players can react to the fleet:
  * Radio call of the HQ when a shell comes down within 250 m of an enemy player: a drone is watching you / the ship can see you. The first time in full, later short, at most every 5 minutes. English and German.
  * Item "Drone Warner" (NIC_HAFM_DroneWarner): beeps when an enemy drone is closer than 1500 m, faster the closer it is, no direction.
* Limits by difficulty, not against those who hit the ship:
  * One cruise missile at reported targets per 30 min (0) ... 2 min (7).
  * 5 (0) ... 40 (7) shells per place (300 m around the target, moves with it), then 5 minutes of silence there.
  * Only one ship fires at a place, at 7 all of them.

## v0.38 (25.12.2026)

* FOBs of the players are shelled only from difficulty 5 on, with the same limits per place. Whoever hits the ship from a FOB gets the answer on every level.
* Works together with the new mod NIC HAFM Fleet, reports in the chat show the number of the ship.

## v0.39 (25.12.2026)

* Counts shells and cruise missiles for the closing credits of KP Liberation.

## v0.40 (25.12.2026)

* Deck gun: no fire at swimmers and divers, or at boats deeper than 1.5 m. CIWS: takes swimmers and boats reported by a drone as well, aims at the head, no fire at targets under water.
* Ship no longer tips over while it is held steady for the deck gun (fn_level).
* Drone Warner: double click in the inventory > "Volume Control" opens a small window with a slider (default 40 %, before that fixed at full volume), saved in the player's profile. Under water 30 % of it and a dull tone (fn_beep).

## v0.41 (26.12.2026)

* No actions on the outside of a ship (get in, zodiacs, cranes, helipad, rearm) as long as a living, conscious enemy is on board (fn_friendlyCrew).
* Cruise missiles in flight once more twice as loud and twice as far (3000 m).
* Missile camera: the picture no longer stays after the player's death and a restart (fn_camEnd).
* CIWS fires at all its ground targets reported by a drone, not only in the water: the ship's crew never spotted anybody in 2443 scans. More details in the SCAN log line.

## v0.42 (26.12.2026)

* CIWS: the ship turns to bring a gun to bear on targets close by which only its position protects (dead angle, own superstructure), and first sails away from targets which are too close to aim down at (fn_ciwsTurn). Swimmers up to the CIWS range, others within 1000 m, at most 180 s per target.
* CIWS respects the real limits of the turret: 052D 90 degrees to each side (HAFM's arc says 125), 15 degrees down.
* Impact sound of the cruise missiles as in v0.40, only the flight stays louder.

## v0.43 (26.12.2026)

* CIWS against jumpers: free fall seen up to 1500 m, parachute up to 2500 m, reaction 12 s (difficulty 0) to 3 s (7) (fn_airWatch).
* Diver alarm: a jumper comes down in the water within 500 m, or a charge explodes at the hull -> the ship gets under way for 5 minutes (needs the mod NIC HAFM Fleet v0.5).
* Explosive charges below the water line: demo charge 8 points (10 % of a 052D), satchel 24 (at least 34 %), at the stern also the propulsion. Several charges at once all count (fn_charges, fn_chargeHit).
* Cruise missiles are reported to the server (event and list NIC_HAFM_cruiseFlying), used by the Mammoth tank.

## v0.44 (26.12.2026)

* New ship HAFM_GunBoat_OPF: HSY-56A for CSAT with our crew. Its zodiacs move with it in the Eden editor (HAFM's own versions leave them behind there).
* Ships with ordinary cannons (HSY-56A, Roussen): targets reported by the drones are given to the gunners (fn_gunOrders).
* CIWS reaction time 3 s (difficulty 0) to 0.3 s (6 and 7), for jumpers and for everything the drones report (fn_ciwsReact). Was 12-3 s and 90-10 s.
* The ship no longer sails away from a jumper high above it, it turns instead.
* Flight sound of the cruise missiles twice as loud.

## v0.45 (26.12.2026)

* CIWS rounds burst on the water within 8 m of a swimmer, at most 10 per second and gun (fn_waterBurst, ammo NIC_HAFM_waterBlast with the power of the 30 mm round).

## v0.46 (26.12.2026)

* Deck guns: parked aircraft are targets as well (manned or unmanned), if a drone reports them.

## v0.47 (26.12.2026)

* HSY-56A (all versions): 76 mm (also on the Roussen) and 40 mm guns have the fire control of the vanilla tanks: T measures the distance and sets the gun, by hand up to 4000 m (was 1200 m).
* 76 mm shells live 60 s instead of 6 s (they vanished after 2.6 km).
* HSY-56A turns about twice as fast: 4.9 instead of 2.3 degrees per second at 31 km/h (rudderForceCoef 4, at full speed 1.5; HAFM 2 and 0.5).
* fn_gunElev (shells above the 5 degree limit of the barrels) is in, but switched off: NIC_HAFM_gunElevOn.

## v0.48 (26.12.2026)

* HSY-56A, AI gunners (fn_boatGuns): the turrets are aimed so that the barrels really point at the target, although the model turns them by wrong angles. Front gun 128 degrees to each side, rear gun 128 degrees around the stern. Before: front gun only straight ahead, rear gun never.
* Lead, drop with air friction, bursts of 2 (front) and 3 (rear), pause 10 s (level 0) to 2 s (7), first burst off by up to 1.6 (0) to 0.25 degrees (7), then closer. Rear gun with armour piercing shells against tanks and APCs.
* Targets above 5 degrees as well (fn_gunElev, for AI gunners only).
* Without drone reports the gunners take what they see themselves, after the reaction time of the difficulty.

## v0.49 (27.12.2026)

* The deck gun leaves tanks to the cruise missiles: from difficulty 5 on all reported tanks, at 3 and 4 those which hit the ship. It still fires at tanks when there is no missile for them, after two missiles without success, closer than 500 m, or with own people close to the tank.

## v0.50 (27.12.2026)

* SAMs against aircraft which Arma's AI ignores (config threat 0 / 0 / 0, e.g. the unarmed Hummingbird): fn_samWatch gives the order to fire. One missile at a time per target, reaction 30 s (difficulty 0) to 5 s (7), pause 20 to 4 s. Armed aircraft first, they are left to Arma's AI. Small drones are no targets.

## v0.51 (27.12.2026)

* Gun CIWS fires at enemy helicopters and planes in the air up to 2000 m, at small drones (AR-2 and the like) up to 1000 m. Missiles still come first.
* Fixed (v0.50): the SAM orders took jumpers under a parachute for harmless helicopters.
* Tanks which only a drone has reported: the deck gun fires at them while the ship waits for its next cruise missile.
* Cruise missiles are ordered up to 100 km (was 20 km): they fly 480 s, about 120 km. Fixed: at targets more than about 10 km away they ran out of speed on the way down and never arrived.
* Missile camera (Chris): starts when the missile is above 50 m, no longer inside the ship.

## v0.52 (27.12.2026)

* Ships on their way to the tanker only defend themselves: SAMs and CIWS against aircraft and missiles, cruise missiles only at vehicles which hit the ship, CIWS only at boats and vehicles which hit it. No deck gun, no infantry, no targets of the drones.
* Cruise missiles: every vehicle within 10 m of the impact is destroyed, up to 20 m it loses half of its health. Mammoths lose half and a third.
* Deck guns: the shot is louder and can be heard up to 8 km (was 1.5 km), 76 mm of the HSY-56A up to 6 km.

## v0.53 (28.12.2026)

* Cruise missiles hit on slopes as well (Chris): in the final dive the target height is the difference of the ground heights. 6 of 6 tanks, slopes up to 26 degrees.
* Ships are levelled from 1 degree on, fully from 4 (was 3 and 8).

## v0.54 (28.12.2026)

* Map: the sea outside of the terrain has the same colour as inside (addons NIC_OpenSea*). Also with ACE, Enhanced Map and Enhanced GPS.

## v0.55 (28.12.2026)

* Cruise missiles never fly faster than 1000 km/h (the 3M-14T reached 1400).
* No cruise missile at targets closer than 1200 m (was 500 m): they flew over them. The deck gun takes tanks which are closer.
* Hearing range of the deck guns, measured by the Slammer 120 mm (2500 m): 76 mm 2000 m, 100 mm 2250 m, 127 and 130 mm 3000 m.

## v0.56 (28.12.2026)

* Warning of the HQ for players near the impact point of a cruise missile (idea of Chris): 1 s after the launch, with distance, direction, countdown and escape route. English and German. CBA setting for the radius.
* The escape line also says: or get behind cover.
* Warning radius 200 m by default: the blast kills up to 160 m.

## v0.57 (28.12.2026)

* Addon options in sections, both mods on one page "NIC HAFM Fleet": Debug and tests, Difficulty, Guns, Cruise missiles, Patrols, Drones.
* Main switch "Debug mode" (off by default): off = all test and debug settings are inactive and grey, they keep their values.
* Cruise missile warning: fixed text box, no flicker any more.
* Cruise missile warning starts with the order, about 5 s earlier. Ships wait at least 4 s between order and launch (was about 2 s).
* Cruise missile warning: arrow with the escape direction, up = straight ahead.

## v0.58 (28.12.2026)

* Addon options: section Debug and tests is the last one.

## v0.59 (29.12.2026)

* Cruise missiles at reported targets: a second ship does not fire at a target while the missile of another one is on its way.

## v0.60 (29.12.2026)

* Without the HAFM mods this mod is skipped by the game, no error message. Part of the Chris Liberation Pack.
