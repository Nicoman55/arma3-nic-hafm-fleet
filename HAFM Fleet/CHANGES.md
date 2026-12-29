# NIC HAFM Fleet

The enemy fleet for KP Liberation: several warships with own patrols and drones, runs on the server. Replaces the mods Patrol Test and Drone Test (do not load them together). Needs CBA, HAFM and the NIC HAFM Fleet Patch (weapons, damage, warnings).

## 0.21 (29.12.2026)
- Without the HAFM mods this mod is skipped by the game, no error message. Part of the Chris Liberation Pack.

## 0.20 (29.12.2026)
- Joint attack at difficulty 7: the drones report to every attack ship (NIC_DRONE_fnc_share). Ships still stop only for what their own drones have found.

## 0.19 (29.12.2026)
- NIC_DRONE_fnc_search: ships within 12 km send 2 to 4 extra drones to search a place, used by KP Liberation for sectors under assault.

## 0.18 (29.12.2026)
- Drones notice radar stations from 2500 m (was 1200 m, like any static weapon).

## 0.17 (29.12.2026)
- Supplies of the tanker by difficulty: 10, 15, 20, 25, 30, 35, 40, 50 services at level 0 to 7 (was 10).

## 0.16 (28.12.2026)
- Headless clients: ships and drones stay on the server. ACE Headless skips them, and if a script hands a group over anyway, the server takes it back (log NIC_FLEET|LOCAL).

## 0.15 (28.12.2026)
- Addon options in sections with a main switch "Debug mode" (needs Fleet Patch v0.57). The test actions appear and disappear with it, without a restart.

## 0.14 (28.12.2026)
- After the service (and when the fleet arrives) a ship does not stop for targets and only defends itself until it has reached the first waypoint of its new patrol. Its drones stay over the island until then.

## 0.13 (28.12.2026)
- Drones see flying aircraft only up to 300 m above themselves, stealth aircraft from a third of the distance.

## 0.12 (28.12.2026)
- Course to the tanker: no detour over a first waypoint when the ship starts in a bay and the direct line is no closer to the coast than the way out.
- Log: position of the bow in degrees.

## 0.11 (27.12.2026)
- A ship on its way to the tanker only defends itself (needs Fleet Patch v0.52), so it does not stop for every shot any more.

## 0.10 (27.12.2026)
- The fleet has its own tanker: 32 to 38 km off the coast, waypoints 20 to 30 km apart, 24 hours to 3 days (in-game) at each of them. It stops while a ship is on its way to it.
- Guards by difficulty: 1 destroyer at level 0-3, 2 at 4-6, 3 at 7. They stay about 620 m from the tanker. When it is sunk they patrol like the others.
- The whole fleet starts there and sails to the island at full speed. Test action "Fleet: whole fleet with tanker, 35 km out".
- Role, supplies, route and pause of the tanker are saved.
- All ships count for the victory, the tanker and its guards too.

## 0.9 (27.12.2026)
- Service at the tanker, first part (new folder service). The tanker is the ship with the name "Tanker" on the map.
- A ship goes there with more than 50 % damage, less than 25 % fuel, main gun, CIWS, cruise missiles or long-range SAMs empty, or without drones.
- Course: straight if the line stays 3 km clear of the coast, otherwise the shorter way around the island, 4 to 5 km off the coast. Full speed there and back. Drawn on the map.
- Drones are not collected: they fly to the nearest ship on patrol. Without one they search the island on their own.
- Within 400 m: engines off, service, then a new patrol. A second ship waits 1000 m away.
- Test action "Send to Service" with "deplete fuel", "deplete ammo" and "deplete health". Such a service takes 2 minutes.
- Big ships are not refuelled by the script any more.

## 0.8 (26.12.2026)
- Drones: hidden targets (fn_cover). Camouflage net: seen from a quarter of the distance, useless while moving. Industrial shed and airport hangar with all doors closed: a sixth. Firing gives everybody away.
- Drones hunt unmanned vehicles as well (UGVs, parked large UAVs), but no flying ones and no small drones.
- fn_saveFleet, fn_loadFleet for the save game of a mission.

## 0.7 (26.12.2026)
- HSY-56A carries 20 drones, CB90 10, both with 2 in the air at the same time (fn_equip).

## 0.6 (26.12.2026)
- Test action "Fleet: HALO jump": click on the map, jump with everything you carry. Height 1000-3000 m (CBA). The backpack comes back on the ground or in the water.

## 0.5 (26.12.2026)
- Diver alarm of the Fleet Patch v0.43: the ship ends its stop and sails its route with at least 20 km/h.

## 0.4 (26.12.2026)
- The helmsman sails away from targets which are too close for the CIWS (needs Fleet Patch v0.42).

## 0.3 (25.12.2026)
- Fixed: an enemy small boat or SDV within 3 km switched off the helmsman, the ship was no longer levelled and tipped over (72 degrees). Only real warships do that now, and the ship is kept upright then as well.
- Drones: swimmers are seen from half the distance (only the head is visible), divers not at all from 2 m depth, boats and SDVs not from 3.5 m.

## 0.2 (25.12.2026)
- The last ship is sunk: big message with music and radio call for all players, English and German. For 10 minutes they have the action "Fall to the ground and cry with relief".
- Radio call for every other ship sunk, with the number of ships left.
- Counts shells, cruise missiles, lost drones and ships (NIC_FLEET_stats) for the closing credits of KP Liberation. Events for the mission: NIC_FLEET_shipJoined, NIC_FLEET_destroyed.

## 0.1 (25.12.2026)
- Patrol Test v0.11 and Drone Test v0.6.1 made ready for several ships: every ship has its own route, drones, stock and contacts. Runs on a dedicated server as well, there without markers and chat.
- Ships keep clear of each other: every ship looks for the smallest detour which stays 500 m away from all others.
- A ship which has found something stops and fights: 30 minutes to 4 in-game hours, plus 10 / 30 / 60 minutes per soldier / vehicle / tank, 24 hours at most. Ends early when all targets are gone. Then 6 hours without another stop.
- Drones which lose their ship fly to the nearest other one and stay there.
- One difficulty for everything: the setting of the Fleet Patch.
- Shots of players on other machines are reported to the server, so the drones notice them there too.
- Log line PATROL|LOAD once per minute: how much time the fleet costs.
- Test actions: one ship near me, whole fleet arrives, remove all ships, destroy the nearest drone, sink the nearest ship.
