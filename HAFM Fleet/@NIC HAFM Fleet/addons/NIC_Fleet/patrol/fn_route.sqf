/*
	Random patrol route once around the biggest island.
	[start position, ship or class name] call NIC_PATROL_fnc_route   (scheduled)
	Without a start position the route begins anywhere, otherwise the first waypoint is near it.
	Returns the waypoints as [x, y], [] = no route found.

	Rounds of four attempts: two keep strictly to the values, two make exceptions where nothing else
	fits (shorter legs, waypoints farther from the coast). After each round without a result the values
	get wider: coast minimum +100 m (closes narrow inlets), coast maximum +250 m, longest leg +200 m.
	The minimum water depth always holds, and no waypoint is ever closer to the coast than set.
*/
params [["_from", []], ["_ship", ""]];
[] call NIC_PATROL_fnc_scan;

private _coastMin = NIC_PATROL_coastMin min NIC_PATROL_coastMax;
private _coastMax = NIC_PATROL_coastMin max NIC_PATROL_coastMax;
private _wpMin = NIC_PATROL_wpMin min NIC_PATROL_wpMax;
private _wpMax = NIC_PATROL_wpMin max NIC_PATROL_wpMax;
private _depth = NIC_PATROL_depth max (([_ship] call NIC_PATROL_fnc_draft) select 0);
private _cell = NIC_PATROL_grid select 0;
private _start = diag_tickTime;

private _points = [];
private _out = [];
private _n = 0;
private _shift = 0;		// index of W1 on the contour, all indexes below count from there
private _relaxed = false;
private _wpTolerance = 0;

private _place = {
	params ["_i", "_off"];
	private _k = (_i + _shift) % _n;
	private _p = _points select _k;
	private _o = _out select _k;
	[(_p select 0) + (_o select 0) * _off, (_p select 1) + (_o select 1) * _off]
};
private _valid = {
	params ["_p", ["_max", _coastMax]];
	if (_p findIf {_x < 50 - NIC_PATROL_outside || _x > worldSize - 50 + NIC_PATROL_outside} >= 0) exitWith {false};
	if (getTerrainHeightASL _p > -_depth) exitWith {false};
	private _d = [_p, _coastMax] call NIC_PATROL_fnc_coastDist;
	_d >= _coastMin && {_d <= _max}
};

// next waypoint after [position, index, offset]: [position, index, offset] or []
private _step = {
	params ["_cur", "_i", "_curOff", "_last", "_home", "_homeOff"];
	private _found = [];
	for "_t" from 0 to ([39, 79] select _relaxed) do {
		isNil {
			private _exception = _t >= 40;
			private _low = [_wpMin, _wpMin min 500] select _exception;
			private _max = [_coastMax, 1e5] select _exception;
			// the longer it takes, the shorter the legs
			private _want = _low + (_wpMax - _low) * ((random 1) ^ (1 + (_t % 40) / 10));
			// distance to the coast: close enough to the last one for this leg, towards the end closer and closer to that of W1
			private _range = _coastMax - _coastMin;
			private _spare = [(_last - _i) * _cell * 0.5 + 1000, 1e6] select (_home isEqualTo []);
			private _offMin = (0 max (_curOff - _want) max (_homeOff - _spare)) min _range;
			private _offMax = (_range min (_curOff + _want) min (_homeOff + _spare)) max _offMin;
			if (_exception) then {_offMax = _offMax min (_offMin + 1000);};
			private _off = _offMin + random (_offMax - _offMin);
			private _p = [];
			private _j = _i;
			for "_k" from (_i + 1) to (_last min (_i + ceil (6 * _want / _cell) + 10)) do {
				private _q = [_k, _off] call _place;
				if (_q distance2D _cur >= _want) exitWith {_p = _q; _j = _k;};
			};
			if (
				_p isNotEqualTo []
				&& {_p distance2D _cur <= _wpTolerance}
				&& {_home isEqualTo [] || {_p distance2D _home >= 1000}}
				&& {[_p, _max] call _valid}
				&& {[_cur, _p, _coastMin, _depth] call NIC_PATROL_fnc_lineClear}
			) then {_found = [_p, _j, _off];};
		};
		if (_found isNotEqualTo []) exitWith {};
	};
	_found
};

// last waypoint, 1000 to 2000 m from W1
private _close = {
	params ["_cur", "_i", "_home", "_homeOff"];
	private _found = [];
	private _tail = ceil (4000 / _cell);
	for "_t" from 0 to ([59, 99] select _relaxed) do {
		isNil {
			private _max = [_coastMax, 1e5] select (_t >= 60);
			private _j = _n - 1 - floor random _tail;
			private _p = [_j, ((_homeOff - 2000 + random 4000) max 0) min (_coastMax - _coastMin)] call _place;
			private _d = _p distance2D _home;
			private _leg = _p distance2D _cur;
			if (
				_j > _i
				&& {_d >= 1000} && {_d <= 2000}
				&& {_leg <= _wpTolerance}
				&& {_leg >= _wpMin || _t > 40}
				&& {[_p, _max] call _valid}
				&& {[_cur, _p, _coastMin, _depth] call NIC_PATROL_fnc_lineClear}
				&& {[_p, _home, _coastMin, _depth] call NIC_PATROL_fnc_lineClear}
			) then {_found = [_p, _j];};
		};
		if (_found isNotEqualTo []) exitWith {};
	};
	_found
};

private _route = [];
private _attempt = 0;
private _round = -1;
private _set = [_coastMin, _coastMax, _wpMin, _wpMax];
while {_route isEqualTo [] && {_attempt < 48} && {diag_tickTime - _start < 120}} do {
	// four attempts with the settings, then four with slightly wider values and so on
	if (_attempt % 4 == 0) then {
		_round = _round + 1;
		_coastMin = (_set select 0) + _round * 100;
		_coastMax = (_set select 1) + _round * 250;
		_wpMax = (_set select 3) + _round * 200;
		_wpTolerance = _wpMax max (_wpMin + 2 * _cell);
		(if (_coastMin > 4500) then {[_coastMin] call NIC_PATROL_fnc_farContour} else {[_coastMin, _depth] call NIC_PATROL_fnc_contour}) params [["_newPoints", []], ["_newOut", []]];
		_points = _newPoints;
		_out = _newOut;
		if (random 1 < 0.5) then {reverse _points; reverse _out;};
		_n = count _points;
	};
	_attempt = _attempt + 1;
	_relaxed = (_attempt - 1) % 4 > 1;
	if (_n == 0) then {_attempt = (_round + 1) * 4; continue;};

	// first waypoint
	private _w1 = [];
	private _w1Off = 0;
	_shift = floor random _n;
	if (_from isNotEqualTo []) then {
		private _best = 1e9;
		{
			private _d = _x distance2D _from;
			if (_d < _best) then {_best = _d; _shift = _forEachIndex;};
		} forEach _points;
		private _s = [_from, 0, 0, floor (_n / 3), [], 0] call _step;
		if (_s isNotEqualTo []) then {
			_w1 = _s select 0;
			_w1Off = _s select 2;
			_shift = (_shift + (_s select 1)) % _n;
		} else {
			_shift = (_shift + floor random (4000 / _cell)) % _n;
		};
	};
	for "_t" from 0 to 40 do {
		if (_w1 isNotEqualTo []) exitWith {};
		private _o = random (_coastMax - _coastMin);
		private _p = [0, _o] call _place;
		if ([_p, [_coastMax, 1e5] select (_relaxed && {_t > 20})] call _valid) then {_w1 = _p; _w1Off = _o;};
	};

	if (_w1 isNotEqualTo []) then {
		private _wps = [[_w1, 0, _w1Off]];
		private _budget = 600;
		private _last = _n - 1 - floor (1000 / _cell);
		while {_route isEqualTo [] && {_budget > 0} && {diag_tickTime - _start < 120}} do {
			_budget = _budget - 1;
			(_wps select (count _wps - 1)) params ["_cur", "_i", "_curOff"];
			private _end = [];
			if (_i > _n / 2 && {_cur distance2D _w1 <= _wpTolerance + 2000}) then {
				_end = [_cur, _i, _w1, _w1Off] call _close;
			};
			if (_end isNotEqualTo []) then {
				_wps pushBack _end;
				_route = _wps apply {_x select 0};
			} else {
				private _next = [_cur, _i, _curOff, _last, _w1, _w1Off] call _step;
				if (_next isNotEqualTo []) then {
					_wps pushBack _next;
				} else {
					// dead end: one or two waypoints back
					if (count _wps < 2) then {_budget = 0;} else {
						_wps resize ((count _wps - 1 - floor random 2) max 1);
					};
				};
			};
		};
	};
};

if (_route isNotEqualTo [] && {_round > 0}) then {
	["ROUTE", format ["no route with these settings, found one with coast %1-%2 m, legs %3-%4 m", _coastMin toFixed 0, _coastMax toFixed 0, _wpMin toFixed 0, _wpMax toFixed 0], true] call NIC_PATROL_fnc_log;
};
private _far = {([_x, _coastMax] call NIC_PATROL_fnc_coastDist) > _coastMax} count _route;
private _short = 0;
{if (_forEachIndex > 0 && {_forEachIndex < count _route - 1} && {_x distance2D (_route select (_forEachIndex - 1)) < _wpMin}) then {_short = _short + 1;};} forEach _route;
if (_far + _short > 0) then {
	["ROUTE", format ["single exceptions: %1 waypoints farther from the coast, %2 legs shorter than set", _far, _short], true] call NIC_PATROL_fnc_log;
};
private _length = 0;
{if (_forEachIndex > 0) then {_length = _length + (_x distance2D (_route select (_forEachIndex - 1)));};} forEach _route;
["ROUTE", format ["%1 waypoints, %2 km, attempt %3, took %4 s (coast %5-%6 m, legs %7-%8 m, depth %9 m)",
	count _route, (_length / 1000) toFixed 1, _attempt, (diag_tickTime - _start) toFixed 1,
	_coastMin toFixed 0, _coastMax toFixed 0, _wpMin toFixed 0, _wpMax toFixed 0, _depth toFixed 0]] call NIC_PATROL_fnc_log;
_route
