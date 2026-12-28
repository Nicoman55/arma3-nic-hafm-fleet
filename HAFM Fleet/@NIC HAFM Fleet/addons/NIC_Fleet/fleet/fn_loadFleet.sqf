/*
	Brings the ships of a save game back (see fn_saveFleet.sqf). Server only.
	[data] spawn NIC_FLEET_fnc_loadFleet
*/
params [["_data", []]];
if (!isServer || {_data isEqualTo []}) exitWith {};
NIC_FLEET_arriving = true;
private _total = NIC_FLEET_stats select 4;		// they have been counted before
{
	_x params ["_class", "_pos", "_dir", ["_damage", 0], ["_parts", []], ["_vars", []]];
	private _ship = [_class, _pos, _dir] call NIC_FLEET_fnc_createShip;
	if (!isNull _ship) then {
		sleep 4;		// HAFM sets the ship up first
		private _data = createHashMapFromArray _vars;
		private _role = _data getOrDefault ["NIC_FLEET_role", ""];
		if (_data getOrDefault ["NIC_SERVICE_back", false]) then {_ship setVariable ["NIC_SERVICE_back", true];};
		[_ship, _data getOrDefault ["NIC_SERVICE_route", []], _role, _data getOrDefault ["NIC_SERVICE_slot", 60]] call NIC_FLEET_fnc_addShip;
		[_ship] call NIC_SERVICE_fnc_full;		// what a full ship carries, before the saved numbers come in
		{_ship setVariable [_x select 0, _x select 1, true];} forEach _vars;
		if (_damage > 0) then {_ship setDamage [_damage min 0.95, false];};
		{_ship setHitIndex [_forEachIndex, _x, false];} forEach _parts;
		["LOADED", format ["%1, damage %2, %3 drones", _class, _damage toFixed 2, _ship getVariable ["NIC_DRONE_stock", 0]], false, _ship] call NIC_PATROL_fnc_log;
	};
	sleep 1;
} forEach _data;
NIC_FLEET_stats set [4, _total];
NIC_FLEET_arriving = false;
if (NIC_FLEET_ships isEqualTo []) then {["NIC_FLEET_gone", []] call CBA_fnc_localEvent;};
