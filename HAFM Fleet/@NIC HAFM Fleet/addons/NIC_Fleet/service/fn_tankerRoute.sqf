/*
	Patrol of the tanker: once around all land of the map, 32 to 38 km off the coast, waypoints 20 to 30 km apart.
	[] call NIC_SERVICE_fnc_tankerRoute   (scheduled)
	Returns the waypoints as [x, y], [] = no route found. The first one is at a random place.
*/
[] call NIC_PATROL_fnc_scan;
([32000] call NIC_PATROL_fnc_farContour) params [["_points", []], ["_out", []]];
private _n = count _points;
if (_n < 10) exitWith {[]};
private _route = [];
for "_try" from 1 to 20 do {
	if (_try % 2 == 0 || {_try == 1 && {random 1 < 0.5}}) then {reverse _points; reverse _out;};
	private _begin = floor random _n;
	private _wps = [];
	private _i = 0;
	private _ok = true;
	while {_i < _n && {_ok}} do {
		private _k = (_begin + _i) % _n;
		private _off = random 6000;
		private _p = [((_points select _k) select 0) + ((_out select _k) select 0) * _off, ((_points select _k) select 1) + ((_out select _k) select 1) * _off];
		// deep water there and on the way
		if (_wps isNotEqualTo []) then {
			private _from = _wps select (count _wps - 1);
			private _len = _from distance2D _p;
			for "_s" from 0 to _len step 300 do {
				if (getTerrainHeightASL [(_from select 0) + ((_p select 0) - (_from select 0)) * _s / _len, (_from select 1) + ((_p select 1) - (_from select 1)) * _s / _len] > -15) exitWith {_ok = false;};
			};
		};
		_wps pushBack _p;
		private _want = 20000 + random 9000;
		private _here = _points select _k;
		while {_i < _n && {(_points select ((_begin + _i) % _n)) distance2D _here < _want}} do {_i = _i + 1;};
	};
	if (_ok && {count _wps > 2}) exitWith {_route = _wps;};
};
["ROUTE", format ["tanker: %1 waypoints, 32 to 38 km off the coast", count _route]] call NIC_PATROL_fnc_log;
_route
