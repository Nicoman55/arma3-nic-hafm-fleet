/*
	Way by water from the ship to the patrol.
	[ship, first waypoint index] call NIC_PATROL_fnc_findWay   (scheduled)
	Returns [waypoint index, points in between], [] = the ship can not get there by water.

	Straight to the first waypoint if possible. Otherwise a flood fill over the grid of the terrain scan starts
	at the ship; the first waypoint it touches is the nearest one by water. Done with 400 m and with 200 m of
	distance to land, the narrower way has to be clearly shorter. Without any result: every water deep enough.
*/
params ["_ship", ["_first", 0]];
[] call NIC_PATROL_fnc_scan;
NIC_PATROL_grid params ["_cell", "_w", "_pad", "_top", "_near"];
private _start = diag_tickTime;
private _route = +(_ship getVariable ["NIC_PATROL_route", []]);
private _count = count _route;
if (_first >= _count) exitWith {[]};
private _pos = getPosWorld _ship select [0, 2];
([_ship] call NIC_PATROL_fnc_draft) params ["_least", "_stop"];
private _small = _least < 10;

private _to = _route select _first;
if ([_pos, _to, 250 min (NIC_PATROL_coastMin min NIC_PATROL_coastMax), [12, 3] select _small] call NIC_PATROL_fnc_lineClear) exitWith {[_first, []]};

private _toCell = {
	params ["_p"];
	((floor ((_p select 1) / _cell) + _pad) max 1 min (_w - 2)) * _w + ((floor ((_p select 0) / _cell) + _pad) max 1 min (_w - 2))
};
private _toPos = {[(_this % _w - _pad + 0.5) * _cell, (floor (_this / _w) - _pad + 0.5) * _cell]};

private _goals = createHashMap;
{
	private _c = [_x] call _toCell;
	if (_forEachIndex >= _first && {!(_c in _goals)}) then {_goals set [_c, _forEachIndex];};
} forEach _route;

private _result = [];
private _length = 1e9;
{
	_x params ["_coast", "_depth"];
	private _limit = (_coast / _cell) ^ 2;
	private _free = {
		private _c = _this;
		private _cx = _c % _w;
		private _cy = floor (_c / _w);
		if (_cx < 1 || {_cy < 1} || {_cx > _w - 2} || {_cy > _w - 2}) exitWith {false};		// edge of the scan
		private _x0 = _cx - _pad;
		private _y0 = _cy - _pad;
		if (((_x0 min _y0) * _cell) < -NIC_PATROL_outside || {((_x0 max _y0) + 1) * _cell > worldSize + NIC_PATROL_outside}) exitWith {false};
		if ((_top select _c) > -_depth) exitWith {false};
		private _l = _near select _c;
		_l < 0 || {(_l % _w - _c % _w) ^ 2 + (floor (_l / _w) - floor (_c / _w)) ^ 2 > _limit}
	};

	// nearest free cell around the ship
	private _own = [_pos] call _toCell;
	private _begin = [];
	for "_dx" from -5 to 5 do {
		for "_dy" from -5 to 5 do {
			private _c = _own + _dx + _dy * _w;
			if (_c >= 0 && {_c < _w * _w} && {_c call _free}) then {_begin pushBack [(_c call _toPos) distance2D _pos, _c];};
		};
	};
	_begin sort true;
	private _s = _begin findIf {[_pos, (_x select 1) call _toPos, 0, _stop] call NIC_PATROL_fnc_lineClear};
	if (_s < 0 && {_coast == 0} && {_begin isNotEqualTo []}) then {_s = 0;};

	if (_s >= 0) then {
		private _from = (_begin select _s) select 1;
		private _prev = _near apply {-2};		// -2 = not visited
		_prev set [_from, -1];
		private _front = [_from];
		private _wave = 0;
		private _hitCell = -1;
		private _hitWp = -1;
		private _stopAt = 1e6;
		if (_from in _goals) then {_hitCell = _from; _hitWp = _goals get _from; _stopAt = 0;};

		while {_front isNotEqualTo [] && {_wave < _stopAt}} do {
			_wave = _wave + 1;
			private _next = [];
			isNil {
				{
					private _c = _x;
					{
						private _o = _c + _x;
						if ((_prev select _o) == -2 && {_o in _goals || {_o call _free}}) then {
							_prev set [_o, _c];
							_next pushBack _o;
							if (_o in _goals) then {
								private _wp = _goals get _o;
								if (_hitWp < 0) then {
									_hitWp = _wp;
									_hitCell = _o;
									_stopAt = _wave;
									// near the end of the round: W1 is close by, so look a bit further for it
									if (_first == 0 && {_wp >= _count / 2}) then {_stopAt = _wave + ceil (5000 / _cell);};
								} else {
									if (_wp == 0 && {_first == 0} && {_hitWp != 0}) then {_hitWp = 0; _hitCell = _o; _stopAt = _wave;};
								};
							};
						};
					} forEach [-1, 1, -_w, _w, -_w - 1, -_w + 1, _w - 1, _w + 1];
				} forEach _front;
			};
			_front = _next;
		};

		if (_hitWp >= 0) then {
			private _raw = [];
			private _c = _hitCell;
			while {_c >= 0} do {_raw pushBack (_c call _toPos); _c = _prev select _c;};
			reverse _raw;
			_raw set [count _raw - 1, _route select _hitWp];

			// pull the way straight: always as far as the free line reaches
			private _way = [];
			private _cur = _pos;
			private _i = 0;
			while {_i < count _raw} do {
				private _j = _i;
				while {_j + 1 < count _raw && {[_cur, _raw select (_j + 1), _coast * 0.6, _least min _depth] call NIC_PATROL_fnc_lineClear}} do {_j = _j + 1;};
				_cur = _raw select _j;
				_way pushBack _cur;
				_i = _j + 1;
			};
			_way deleteAt (count _way - 1);		// the waypoint itself

			// a narrower passage only if it saves at least a quarter of the way
			private _new = 0;
			private _last = _pos;
			{_new = _new + (_last distance2D _x); _last = _x;} forEach (_way + [_route select _hitWp]);
			if (_new < _length * 0.75) then {
				_length = _new;
				_result = [_hitWp, _way];
			};
		};
	};
	if (_forEachIndex > 0 && {_result isNotEqualTo []}) exitWith {};		// always compare the first two
} forEach ([[[400, 15], [200, 12], [0, 10]], [[300, 6], [120, 4], [0, 3]]] select _small);

["WAY", if (_result isEqualTo []) then {format ["no way by water, took %1 s", (diag_tickTime - _start) toFixed 1]} else {
	format ["to W%1, %4 m with %2 points in between, took %3 s", (_result select 0) + 1, count (_result select 1), (diag_tickTime - _start) toFixed 1, _length toFixed 0]
}, false, _ship] call NIC_PATROL_fnc_log;
_result
