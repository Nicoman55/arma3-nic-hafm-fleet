/*
	Joint attack at difficulty 7 (Chris, 29.12.2026): every drone reports to all attack ships, not only to its own.
	Puts the reports of all other ships into the reports of this one (ship variable NIC_HAFM_reports, read by the NIC HAFM Fleet Patch).
	The own ones are in NIC_DRONE_ownReports (fn_eyes), so nothing is passed on twice and a ship only stops for what its own drones have found.
	[ship] call NIC_DRONE_fnc_share
*/
params ["_ship"];
if ((_ship getVariable ["NIC_FLEET_role", ""]) != "") exitWith {};		// the tanker and its guards only give
private _now = time;
private _before = _ship getVariable ["NIC_DRONE_merged", createHashMap];
private _all = +(_ship getVariable ["NIC_DRONE_ownReports", createHashMap]);
{
	private _from = _x;
	if (alive _from && {_from != _ship}) then {
		{
			_y params ["_obj", "", "_seen", "_posASL", "_kind"];
			if (alive _obj && {_now - _seen < 30} && {_seen > ((_all getOrDefault [_x, [objNull, 0, -1]]) select 2)}) then {
				private _known = _all getOrDefault [_x, _before getOrDefault [_x, []]];
				if (_known isEqualTo []) then {
					["SHARED", format ["ship %1 gets %2 at grid %3 from ship %4, %5 m away", _ship getVariable ["NIC_FLEET_id", 0], _kind, mapGridPosition _obj, _from getVariable ["NIC_FLEET_id", 0], round (_ship distance2D _obj)], true] call NIC_DRONE_fnc_log;
				};
				_all set [_x, [_obj, _known param [1, _now], _seen, _posASL, _kind]];
			};
		} forEach (_from getVariable ["NIC_DRONE_ownReports", createHashMap]);
	};
} forEach NIC_FLEET_ships;
_ship setVariable ["NIC_DRONE_merged", _all];
_ship setVariable ["NIC_HAFM_reports", _all];
