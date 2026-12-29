/*
	The ship leaves for the tanker and does not wait for its drones (Chris, 27.12.2026): they fly to the nearest ship on patrol and stay there.
	Is there none, they search the island on their own as long as their ship has something which reaches it. Otherwise they are given up.
	[ship] call NIC_SERVICE_fnc_drones
*/
params ["_ship"];
_ship setVariable ["NIC_DRONE_waiting", []];
_ship setVariable ["NIC_DRONE_takeOver", []];
_ship setVariable ["NIC_DRONE_searchOrders", []];
private _list = (_ship getVariable ["NIC_DRONE_list", []]) select {alive _x};
if (_list isEqualTo []) exitWith {};
{_x setVariable ["NIC_DRONE_search", []];} forEach _list;
private _ships = NIC_FLEET_ships select {alive _x && {_x != _ship} && {(_x getVariable ["NIC_SERVICE_state", ""]) == ""} && {(_x getVariable ["NIC_FLEET_role", ""]) == ""}};
if (_ships isNotEqualTo []) exitWith {
	{
		private _drone = _x;
		private _homes = _ships apply {[_x distance2D _drone, _x getVariable ["NIC_FLEET_id", 0], _x]};
		_homes sort true;
		(_homes select 0) params ["_dist", "_id", "_new"];
		{_drone setVariable _x;} forEach [["NIC_DRONE_home", _new], ["NIC_DRONE_state", "return"], ["NIC_DRONE_overLand", false], ["NIC_DRONE_goalTime", -100]];
		_ship setVariable ["NIC_DRONE_list", (_ship getVariable ["NIC_DRONE_list", []]) - [_drone]];
		_new setVariable ["NIC_DRONE_list", (_new getVariable ["NIC_DRONE_list", []]) + [_drone]];
		["HANDOVER", format ["D%1 flies to ship %2, %3 m", _drone getVariable ["NIC_DRONE_id", 0], _id, round _dist], true] call NIC_DRONE_fnc_log;
	} forEach _list;
};
([_ship, true] call NIC_SERVICE_fnc_reasons) params ["_shells", "_silo"];
private _reach = _shells > 0 || {round NIC_HAFM_gunDifficulty >= 5 && {_silo > ([1, 0] select (round NIC_HAFM_gunDifficulty >= 7))}};
{
	if (_reach) then {
		_x setVariable ["NIC_DRONE_roam", true];
		if ((_x getVariable ["NIC_DRONE_state", ""]) == "return") then {_x setVariable ["NIC_DRONE_state", "patrol"];};
		_x setVariable ["NIC_DRONE_goalTime", -1000];		// new goal at once
	} else {
		[_x, false] call NIC_DRONE_fnc_remove;
	};
} forEach _list;
["HANDOVER", format [["no other ship on patrol and nothing left which reaches the island, %1 drones given up", "no other ship on patrol, %1 drones search the island on their own"] select _reach, count _list], true] call NIC_DRONE_fnc_log;
