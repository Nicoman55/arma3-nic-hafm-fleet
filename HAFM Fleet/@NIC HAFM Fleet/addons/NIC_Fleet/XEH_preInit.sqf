/*
	NIC HAFM Fleet - CBA settings. The values of the server count for everybody.
	Same names as in the mods Patrol Test and Drone Test, so your values stay. Difficulty: see "NIC HAFM Fleet Patch", one setting for all.
*/
if (isNil "CBA_fnc_addSetting") exitWith {};
// debug settings of this mod, see the main switch in NIC HAFM Fleet Patch: [setting, value while the debug mode is off]
NIC_HAFM_debugList append [
	["NIC_FLEET_testActions", false], ["NIC_FLEET_markers", false], ["NIC_FLEET_chat", false], ["NIC_FLEET_size", 4], ["NIC_FLEET_jumpHeight", 2000],
	["NIC_PATROL_shipClass", "HAFM_052D"], ["NIC_DRONE_trail", 0], ["NIC_DRONE_playerIsEnemy", false], ["NIC_DRONE_showInfo", false]
];

["NIC_FLEET_testActions", "CHECKBOX", ["Test actions of the player", "Action menu in the editor or on a host: ships, service, HALO jump and so on"], ["NIC HAFM Fleet", "6. Debug and tests"], true, 1] call CBA_fnc_addSetting;
["NIC_FLEET_markers", "CHECKBOX", ["Show everything on the map", "Ships, routes, drones and their contacts, only on the host"], ["NIC HAFM Fleet", "6. Debug and tests"], true, 1] call CBA_fnc_addSetting;
["NIC_FLEET_chat", "CHECKBOX", ["Reports in the chat", "Decisions of ships and drones, only on the host"], ["NIC HAFM Fleet", "6. Debug and tests"], true, 1] call CBA_fnc_addSetting;
["NIC_FLEET_size", "SLIDER", ["Test action: ships of the whole fleet", "Used by the action Fleet: whole fleet arrives. Order: 052D, Grigorovich, Buyan, 052C"], ["NIC HAFM Fleet", "6. Debug and tests"], [1, 8, 4, 0], 1] call CBA_fnc_addSetting;
["NIC_FLEET_jumpHeight", "SLIDER", ["Test action: height of the HALO jump (m)", "Used by the action Fleet: HALO jump, height above the ground or the sea"], ["NIC HAFM Fleet", "6. Debug and tests"], [1000, 3000, 2000, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_coastMin", "SLIDER", ["Waypoint minimum distance to coast (m)", "Waypoints and the lines between them never come closer to land than this"], ["NIC HAFM Fleet", "4. Patrols"], [300, 30000, 800, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_coastMax", "SLIDER", ["Waypoint maximum distance to coast (m)", "Waypoints are never farther away from the nearest coast than this"], ["NIC HAFM Fleet", "4. Patrols"], [1000, 40000, 3000, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_wpMin", "SLIDER", ["Waypoint distance to each other: minimum (m)", "The distance to the next waypoint is a random value between minimum and maximum"], ["NIC HAFM Fleet", "4. Patrols"], [500, 10000, 2000, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_wpMax", "SLIDER", ["Waypoint distance to each other: maximum (m)", "The distance to the next waypoint is a random value between minimum and maximum"], ["NIC HAFM Fleet", "4. Patrols"], [500, 10000, 6000, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_depth", "SLIDER", ["Minimum water depth (m)", "Waypoints, lines and the spawn position need at least this depth. The big ships never go below 10 m, only the CB90 uses less"], ["NIC HAFM Fleet", "4. Patrols"], [3, 60, 20, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_outside", "SLIDER", ["Allowed distance outside the map (m)", "0 = ships stay inside the map. How far out waypoints really go also depends on the maximum distance to the coast"], ["NIC HAFM Fleet", "4. Patrols"], [0, 40000, 40000, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_wpRadius", "SLIDER", ["Waypoint radius (m)", "At this distance a waypoint counts as reached and the ship turns to the next one"], ["NIC HAFM Fleet", "4. Patrols"], [100, 1000, 300, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_speedMin", "SLIDER", ["Patrol speed: minimum (km/h)", "Every 5 to 10 waypoints the ship picks a new random speed between minimum and maximum"], ["NIC HAFM Fleet", "4. Patrols"], [10, 100, 10, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_speed", "SLIDER", ["Patrol speed: maximum (km/h)", "Every 5 to 10 waypoints the ship picks a new random speed between minimum and maximum. Slower in tight turns. Never faster than the ship's own top speed"], ["NIC HAFM Fleet", "4. Patrols"], [10, 100, 20, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_turnRate", "SLIDER", ["Turn rate (degrees per second)", "How fast the ship turns. At 40 km/h: 1.5 = turning circle of about 850 m, 3 = about 420 m"], ["NIC HAFM Fleet", "4. Patrols"], [1, 5, 1.5, 1], 1] call CBA_fnc_addSetting;
["NIC_PATROL_pauseChance", "SLIDER", ["Pause: chance per waypoint (%)", "The ship stops there for a while. At least 5 waypoints between two pauses. 0 = no pauses"], ["NIC HAFM Fleet", "4. Patrols"], [0, 100, 4, 0], 1] call CBA_fnc_addSetting;
["NIC_PATROL_pauseMin", "SLIDER", ["Pause: minimum (in-game hours)", "Length of a pause, random between minimum and maximum. A contact ends a pause"], ["NIC HAFM Fleet", "4. Patrols"], [0.1, 12, 1, 1], 1] call CBA_fnc_addSetting;
["NIC_PATROL_pauseMax", "SLIDER", ["Pause: maximum (in-game hours)", "Length of a pause, random between minimum and maximum. A contact ends a pause"], ["NIC HAFM Fleet", "4. Patrols"], [0.1, 12, 8, 1], 1] call CBA_fnc_addSetting;

// all surface ships of HAFM on the OPFOR side, sorted by name
private _ships = [];
{
	private _class = configName _x;
	if (
		(toLower _class) select [0, 5] == "hafm_"
		&& {_class isKindOf "Ship"}
		&& {!(_class isKindOf "HAFM_Torpedo")}
		&& {toLower getText (_x >> "simulation") == "shipx"}
	) then {
		_ships pushBack [getText (_x >> "displayName"), _class];
	};
} forEach ("getNumber (_x >> 'scope') == 2 && {getNumber (_x >> 'side') == 0}" configClasses (configFile >> "CfgVehicles"));
_ships sort true;
if (_ships isEqualTo []) then {_ships = [["No HAFM ships found", ""]];};
private _classes = _ships apply {_x select 1};

["NIC_PATROL_shipClass", "LIST", ["Test action: ship to be spawned", "Used by the action Fleet: one ship near me"], ["NIC HAFM Fleet", "6. Debug and tests"], [_classes, _ships apply {_x select 0}, (_classes find "HAFM_052D") max 0], 1] call CBA_fnc_addSetting;

["NIC_DRONE_stock", "SLIDER", ["Drones per ship", "Stock of the ship when its drones are started"], ["NIC HAFM Fleet", "5. Drones"], [1, 100, 50, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_maxAir", "SLIDER", ["Drones in the air", "Drones on patrol at the same time, without those on their way back"], ["NIC HAFM Fleet", "5. Drones"], [1, 8, 4, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_radius", "SLIDER", ["Patrol radius (m)", "The drones fly to random positions within this distance to the ship"], ["NIC HAFM Fleet", "5. Drones"], [500, 6000, 3000, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_leash", "SLIDER", ["Leash (m)", "Farther away from the ship a drone gets a new position within 1000 m of the ship"], ["NIC HAFM Fleet", "5. Drones"], [1000, 8000, 4000, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_heightMin", "SLIDER", ["Flight height: minimum (m)", "Every ship picks one height for its drones, a new one every day at 3 AM"], ["NIC HAFM Fleet", "5. Drones"], [50, 1000, 300, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_heightMax", "SLIDER", ["Flight height: maximum (m)", "Every ship picks one height for its drones, a new one every day at 3 AM"], ["NIC HAFM Fleet", "5. Drones"], [50, 1000, 500, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_battery", "SLIDER", ["Battery life (minutes)", "0 = by difficulty: 0 = 150 % of the normal 32 minutes (48 min), 7 = 500 % (160 min). Otherwise the battery is empty after this time in the air"], ["NIC HAFM Fleet", "5. Drones"], [0, 120, 0, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_landChance", "SLIDER", ["Land waypoint: chance (%)", "Every waypoint of a drone may lie over land, 1000 m from the coast or less. 0 = by difficulty: 0 = 0 %, 7 = 30 %"], ["NIC HAFM Fleet", "5. Drones"], [0, 100, 0, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_trail", "SLIDER", ["Drones: trail on the map (km)", "Length of the blue line behind every drone. 0 = no trail"], ["NIC HAFM Fleet", "6. Debug and tests"], [0, 50, 10, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_eyesight", "SLIDER", ["Eyesight (%)", "How far the drones see. 50 = half as far"], ["NIC HAFM Fleet", "5. Drones"], [30, 150, 100, 0], 1] call CBA_fnc_addSetting;
["NIC_DRONE_playerIsEnemy", "CHECKBOX", ["Drones hunt the player", "The player's group is a target even on the OPFOR side, so you can test without being shot at by the ship"], ["NIC HAFM Fleet", "6. Debug and tests"], true, 1] call CBA_fnc_addSetting;
["NIC_DRONE_showInfo", "CHECKBOX", ["Show what the drones see of you", "Hint with distance, line of sight, trees and the detection meter"], ["NIC HAFM Fleet", "6. Debug and tests"], true, 1] call CBA_fnc_addSetting;

// who fires is easy to see. Known where the shooter is local, the server gets it at most every 4 seconds
["CAManBase", "FiredMan", {
	params ["_unit", "_weapon", "", "", "", "", "", "_vehicle"];
	if (!local _unit || {_weapon in ["Throw", "Put"]}) exitWith {};
	private _obj = [_vehicle, _unit] select (isNull _vehicle);
	if (time - (_obj getVariable ["NIC_FLEET_firedSent", -10]) < 4) exitWith {};
	_obj setVariable ["NIC_FLEET_firedSent", time];
	private _loud = 0;
	if (_weapon != "" && {isNull _vehicle} && {((_unit weaponAccessories _weapon) param [0, ""]) != ""}) then {_loud = 10;};		// silencer: counts for 5 s only
	["NIC_FLEET_fired", [_obj, _loud]] call CBA_fnc_serverEvent;
}] call CBA_fnc_addClassEventHandler;
