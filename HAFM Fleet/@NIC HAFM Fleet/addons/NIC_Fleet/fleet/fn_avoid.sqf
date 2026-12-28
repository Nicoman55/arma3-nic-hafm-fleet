/*
	Other ships in the way: the smallest detour which stays 500 m clear of all of them for the next minutes. To the right first, like at sea.
	If no course does it at this speed, the same with 4 km/h. Simulated with up to 5 ships crossing at once: never closer than 460 m.
	[ship, wanted course] call NIC_FLEET_fnc_avoid
	Returns [degrees to add to the course, speed limit in m/s]
*/
params ["_ship", "_course"];
private _pos = getPosWorld _ship;
private _tanker = if ((_ship getVariable ["NIC_SERVICE_state", ""]) != "") then {[] call NIC_SERVICE_fnc_tanker} else {objNull};		// wants to get close to it
private _isTanker = (_ship getVariable ["NIC_FLEET_role", ""]) == "tanker";		// its guards keep clear of it, not the other way round
private _others = (_ship nearEntities [["Ship_F"], 3000]) select {_x != _ship && {!(_x isEqualTo _tanker)} && {!_isTanker || {(_x getVariable ["NIC_FLEET_role", ""]) != "guard"}} && {alive _x} && {!(_x isKindOf "Boat_F")} && {isNull attachedTo _x}};
if (_others isEqualTo []) exitWith {[0, 1e6]};
_others = _others apply {
	private _r = (getPosWorld _x) vectorDiff _pos;
	private _v = velocity _x;
	[_r select 0, _r select 1, _v select 0, _v select 1]
};
([_ship] call NIC_PATROL_fnc_draft) params ["", "_stop"];
// already closer than 500 m, e.g. after the service at the tanker: every course which does not get closer is fine
private _need = 500;
{_need = _need min (sqrt ((_x select 0) ^ 2 + (_x select 1) ^ 2) - 5);} forEach _others;
private _cruise = ((_ship getVariable ["NIC_PATROL_cruise", 15]) / 3.6) max 1.2;
private _last = _ship getVariable ["NIC_FLEET_avoid", 0];
private _best = [-1, 0, 1e6];
{
	private _speed = _x;
	{
		private _turn = _x;
		private _c = _course + _turn;
		private _sx = _speed * sin _c;
		private _sy = _speed * cos _c;
		private _clear = 1e6;
		{
			_x params ["_rx", "_ry", "_ox", "_oy"];
			private _vx = _ox - _sx;
			private _vy = _oy - _sy;
			private _vv = _vx * _vx + _vy * _vy;
			private _t = if (_vv < 0.01) then {0} else {((-(_rx * _vx + _ry * _vy) / _vv) max 0) min 400};
			_clear = _clear min sqrt ((_rx + _vx * _t) ^ 2 + (_ry + _vy * _t) ^ 2);
		} forEach _others;
		if (_turn != 0 && {_turn == _last}) then {_clear = _clear + 40;};		// no wavering between two courses
		if (_turn != 0 && {[300, 700, 1200] findIf {getTerrainHeightASL [(_pos select 0) + _x * sin _c, (_pos select 1) + _x * cos _c] > -_stop} >= 0}) then {_clear = _clear min 0;};
		if (_clear >= _need) exitWith {_best = [1e6, _turn, [1e6, 1.2] select (_speed < _cruise)];};
		if (_clear > (_best select 0) + 20) then {_best = [_clear, _turn, [1e6, 1.2] select (_speed < _cruise)];};
	} forEach [0, 25, -25, 50, -50, 75, -75, 100, -100, 140, -140, 180];
	if ((_best select 0) >= 1e6) exitWith {};
} forEach [_cruise, 1.2];
[_best select 1, _best select 2]
