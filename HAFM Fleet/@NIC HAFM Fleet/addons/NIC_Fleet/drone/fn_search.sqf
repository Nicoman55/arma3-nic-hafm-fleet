/*
	Sends extra drones to search a place, 2 (difficulty 0) to 4 (7) from every assault ship within 12 km (Chris, 29.12.2026).
	A ship searches one place at a time, the next one has to wait until its drones are on the way home.
	They come from the stock, the drones on patrol stay with their ship. Not from the tanker, its guards or a ship which needs service.
	[position, radius, in-game hours of search per drone, counted over the place] call NIC_DRONE_fnc_search
	Returns the number of drones ordered. fn_tick launches them, one every 10 seconds.
	Drone variable NIC_DRONE_search: [position, radius, in-game seconds left]
*/
params ["_pos", ["_radius", 1000], ["_hours", 2]];
if (!isServer) exitWith {0};
private _wanted = round linearConversion [0, 7, NIC_HAFM_gunDifficulty, 2, 4, true];
private _sum = 0;
{
	private _ship = _x;
	if (
		alive _ship && {_ship distance2D _pos < 12000} && {(_ship getVariable ["NIC_FLEET_role", ""]) == ""}
		&& {(_ship getVariable ["NIC_SERVICE_state", ""]) == ""} && {!(_ship getVariable ["NIC_SERVICE_back", false])}
	) then {
		private _orders = _ship getVariable ["NIC_DRONE_searchOrders", []];
		private _busy = count _orders + ({alive _x && {(_x getVariable ["NIC_DRONE_search", []]) isNotEqualTo []} && {(_x getVariable ["NIC_DRONE_state", ""]) != "return"}} count (_ship getVariable ["NIC_DRONE_list", []]));		// for another sector
		private _n = [_wanted min (_ship getVariable ["NIC_DRONE_stock", 0]), 0] select (_busy > 0);
		if (_n > 0) then {
			for "_i" from 1 to _n do {_orders pushBack [[_pos select 0, _pos select 1, 0], _radius, _hours * 3600]};
			_ship setVariable ["NIC_DRONE_searchOrders", _orders];
			_sum = _sum + _n;
			["SEARCH", format ["ship %1 sends %2 drones to grid %3, %4 m away", _ship getVariable ["NIC_FLEET_id", 0], _n, mapGridPosition _pos, round (_ship distance2D _pos)], true] call NIC_DRONE_fnc_log;
		};
	};
} forEach NIC_FLEET_ships;
_sum
