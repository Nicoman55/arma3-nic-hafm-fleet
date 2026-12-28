/*
	Finds the way to the patrol and sends the ship off. The ship waits until the way is known.
	[ship, first waypoint index] spawn NIC_PATROL_fnc_approach
*/
params ["_ship", ["_first", 0]];
if (_ship getVariable ["NIC_PATROL_planning", false]) exitWith {};
_ship setVariable ["NIC_PATROL_planning", true];
private _found = [_ship, _first] call NIC_PATROL_fnc_findWay;
_ship setVariable ["NIC_PATROL_planning", false];
if (!alive _ship || {_ship getVariable ["NIC_PATROL_busy", false]} || {!(_ship in NIC_FLEET_ships)}) exitWith {};
if (_ship getVariable ["NIC_PATROL_contact", false]) exitWith {};		// starts again after the contact

if (_found isEqualTo []) exitWith {
	["END", "the ship can not get to the patrol by water and stays where it is", true, _ship] call NIC_PATROL_fnc_log;
	_ship setVariable ["NIC_PATROL_auto", false];
};
_found params ["_index", "_way"];
[_ship, _index, _way] call NIC_PATROL_fnc_sailTo;
[_ship, false] call NIC_PATROL_fnc_habits;
["SAIL", format ["sails to W%1%2", _index + 1, ["", format [", with %1 turning points on the way", count _way]] select (_way isNotEqualTo [])], false, _ship] call NIC_PATROL_fnc_log;
