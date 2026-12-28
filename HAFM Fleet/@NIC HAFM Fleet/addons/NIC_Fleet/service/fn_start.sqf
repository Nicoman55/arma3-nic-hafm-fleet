/*
	Sends a ship to the tanker.
	[ship, reasons] spawn NIC_SERVICE_fnc_start
*/
params ["_ship", ["_reasons", []]];
if ((_ship getVariable ["NIC_SERVICE_state", ""]) != "") exitWith {};
_ship setVariable ["NIC_SERVICE_state", "planning"];
[_ship, true] call NIC_HAFM_fnc_defenseMode;		// Fleet Patch: fires only at aircraft, missiles and whoever hits the ship (Chris, 27.12.2026)
["SERVICE", format ["has to go to the tanker: %1", _reasons joinString ", "], true, _ship] call NIC_PATROL_fnc_log;

// a route or a way which is being planned right now has to be finished first
private _calm = 0;
waitUntil {
	sleep 0.5;
	_calm = [0, _calm + 1] select (!(_ship getVariable ["NIC_PATROL_busy", false]) && {!(_ship getVariable ["NIC_PATROL_planning", false])});
	!alive _ship || {_calm >= 3}
};
if (!alive _ship || {!(_ship in NIC_FLEET_ships)}) exitWith {};
_ship setVariable ["NIC_PATROL_busy", true];
[_ship] call NIC_SERVICE_fnc_drones;
private _tanker = [] call NIC_SERVICE_fnc_tanker;
private _found = [];
if (!isNull _tanker) then {
	_found = [getPosWorld _ship select [0, 2], getPosWorld _tanker select [0, 2], _ship] call NIC_SERVICE_fnc_course;
};
if (!alive _ship) exitWith {};
_ship setVariable ["NIC_PATROL_busy", false];
if (_found isEqualTo [] || {!alive _tanker}) exitWith {[_ship, "no course to the tanker, next try in 10 minutes"] call NIC_SERVICE_fnc_cancel;};
_found params ["_route", "_straight"];
{_ship setVariable _x;} forEach [
	["NIC_PATROL_pause", 0], ["NIC_FLEET_stop", 0], ["NIC_PATROL_route", _route], ["NIC_PATROL_index", 0], ["NIC_PATROL_way", []], ["NIC_PATROL_on", true], ["NIC_PATROL_best", 1e6], ["NIC_PATROL_bestTime", time],
	["NIC_SERVICE_state", "travel"], ["NIC_SERVICE_noWay", time]
];
[_ship, false] call NIC_PATROL_fnc_habits;		// full speed
[_ship] call NIC_PATROL_fnc_draw;
if (_ship getVariable ["NIC_PATROL_contact", false]) exitWith {};		// fights a warship, sails afterwards
if (_straight) then {[_ship, 0] call NIC_PATROL_fnc_sailTo;} else {[_ship, 0] call NIC_PATROL_fnc_approach;};
