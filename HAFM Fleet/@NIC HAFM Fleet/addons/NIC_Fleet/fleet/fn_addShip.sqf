/*
	Takes a ship into the fleet: own route, own drones, own contacts. Server only.
	[ship, route (optional), role (optional), place of a guard (optional)] call NIC_FLEET_fnc_addShip
	Role: "" = patrols around the island, "tanker", "guard" = stays with the tanker, compass bearing from it
*/
params ["_ship", ["_route", []], ["_role", ""], ["_slot", 60]];
if (!isServer || {!alive _ship} || {_ship in NIC_FLEET_ships}) exitWith {};
NIC_FLEET_number = NIC_FLEET_number + 1;
// small boats carry fewer drones: [on board, in the air at the same time]
([_ship] call NIC_DRONE_fnc_equip) params ["_stock", "_air"];
{_ship setVariable _x;} forEach [
	["NIC_FLEET_id", NIC_FLEET_number, true], ["NIC_FLEET_next", time + random 1],
	["NIC_DRONE_list", []], ["NIC_DRONE_waiting", []], ["NIC_DRONE_contacts", []], ["NIC_DRONE_stock", _stock], ["NIC_DRONE_air", _air],
	["NIC_DRONE_height", -1], ["NIC_DRONE_nextLaunch", time + 15 + random 45], ["NIC_DRONE_recall", false],
	["NIC_SERVICE_state", ""], ["NIC_SERVICE_since", time], ["NIC_FLEET_role", _role], ["NIC_SERVICE_slot", _slot]
];
if (_role == "tanker") then {
	NIC_FLEET_tanker = _ship;
	// supplies for that many services, by difficulty (Chris, 29.12.2026). A loaded tanker gets its saved number afterwards
	_ship setVariable ["NIC_SERVICE_supplies", [10, 15, 20, 25, 30, 35, 40, 50] select ((round NIC_HAFM_gunDifficulty max 0) min 7)];
	_ship setVariable ["NIC_DRONE_stock", 0];
	_stock = 0;
};
NIC_FLEET_ships pushBack _ship;
NIC_FLEET_stats set [4, (NIC_FLEET_stats select 4) + 1];
["NIC_FLEET_shipJoined", [_ship]] call CBA_fnc_localEvent;		// for the mission
["JOINED", format ["%1 joins the fleet, %2 drones on board, crew %3", getText (configOf _ship >> "displayName"), _stock, count crew _ship], true, _ship] call NIC_PATROL_fnc_log;
[_ship, _route] spawn NIC_PATROL_fnc_newPatrol;
