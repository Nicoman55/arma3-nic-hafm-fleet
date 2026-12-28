/*
	Scans the terrain once per mission. Scheduled, the work is split into rows.

	Result in NIC_PATROL_grid:
	0 cell size, 1 cells per row, 2 cells of open sea added around the map
	3 highest terrain point per cell (m ASL)
	4 index of the nearest land cell per cell (-1 = none)
	5 land sample points per cell, 6 western cell of the biggest island (-1 = no land)
	7 hull: corners of a rubber band around all land of the map, clockwise [x, y]
*/
if (!isNil "NIC_PATROL_grid") exitWith {};
if (!isNil "NIC_PATROL_scanning") exitWith {waitUntil {sleep 0.2; !isNil "NIC_PATROL_grid"};};
NIC_PATROL_scanning = true;
private _start = diag_tickTime;

private _cell = (worldSize / 200) max 100;
private _pad = ceil (5200 / _cell) + 4;		// 3 km for ships outside the map, the rest for the coast distance
private _n = ceil (worldSize / _cell);
private _w = _n + 2 * _pad;
private _sub = _cell / 4;
private _top = [];
private _near = [];
private _land = [];

for "_y" from 0 to (_w - 1) do {
	isNil {
		for "_x" from 0 to (_w - 1) do {
			private _max = -1000;
			private _pts = [];
			if (_x >= _pad && {_x < _pad + _n} && {_y >= _pad} && {_y < _pad + _n}) then {
				private _px = (_x - _pad) * _cell + _sub / 2;
				private _py = (_y - _pad) * _cell + _sub / 2;
				for "_i" from 0 to 3 do {
					for "_j" from 0 to 3 do {
						private _p = [_px + _i * _sub, _py + _j * _sub];
						private _h = getTerrainHeightASL _p;
						if (_h > _max) then {_max = _h;};
						if (_h > 0) then {_pts pushBack _p;};
					};
				};
			} else {
				// outside the map one sample is enough. The outer ring always counts as open sea
				if (_x > 2 && {_x < _w - 3} && {_y > 2} && {_y < _w - 3}) then {
					private _p = [(_x - _pad + 0.5) * _cell, (_y - _pad + 0.5) * _cell];
					_max = getTerrainHeightASL _p;
					if (_max > 0) then {_pts pushBack _p;};
				};
			};
			_top pushBack _max;
			_land pushBack _pts;
			_near pushBack ([-1, _y * _w + _x] select (_pts isNotEqualTo []));
		};
	};
};

// nearest land cell: two sweeps over the grid, every cell asks its neighbours
private _ask = {
	params ["_x", "_y", "_steps"];
	private _c = _y * _w + _x;
	private _best = _near select _c;
	if (_best == _c) exitWith {};
	private _bestD = 1e12;
	if (_best >= 0) then {_bestD = (_best % _w - _x) ^ 2 + (floor (_best / _w) - _y) ^ 2;};
	{
		private _l = _near select (_c + _x);
		if (_l >= 0 && {_l != _best}) then {
			private _d = (_l % _w - (_c % _w)) ^ 2 + (floor (_l / _w) - _y) ^ 2;
			if (_d < _bestD) then {_best = _l; _bestD = _d;};
		};
	} forEach _steps;
	_near set [_c, _best];
};
for "_y" from 1 to (_w - 2) do {
	isNil {
		for "_x" from 1 to (_w - 2) do {[_x, _y, [-1, -_w, -_w - 1, -_w + 1]] call _ask;};
		for "_x" from (_w - 2) to 1 step -1 do {[_x, _y, [1]] call _ask;};
	};
};
for "_y" from (_w - 2) to 1 step -1 do {
	isNil {
		for "_x" from (_w - 2) to 1 step -1 do {[_x, _y, [1, _w, _w - 1, _w + 1]] call _ask;};
		for "_x" from 1 to (_w - 2) do {[_x, _y, [-1]] call _ask;};
	};
};

// biggest island
private _seen = _near apply {false};
private _mainCell = -1;
private _mainSize = 0;
{
	if (_x isNotEqualTo [] && {!(_seen select _forEachIndex)}) then {
		private _west = _forEachIndex;
		private _size = 0;
		private _front = [_forEachIndex];
		_seen set [_forEachIndex, true];
		while {_front isNotEqualTo []} do {
			private _next = [];
			{
				private _c = _x;
				_size = _size + 1;
				if (_c % _w < _west % _w) then {_west = _c;};
				{
					private _o = _c + _x;
					if (!(_seen select _o) && {(_land select _o) isNotEqualTo []}) then {
						_seen set [_o, true];
						_next pushBack _o;
					};
				} forEach [-1, 1, -_w, _w];
			} forEach _front;
			_front = _next;
		};
		if (_size > _mainSize) then {_mainSize = _size; _mainCell = _west;};
	};
} forEach _land;

// rubber band around all land, for distances beyond the scan
private _ends = [];
for "_y" from 0 to (_w - 1) do {
	private _row = _land select [_y * _w, _w];
	private _west = _row findIf {_x isNotEqualTo []};
	if (_west >= 0) then {
		reverse _row;
		private _east = _w - 1 - (_row findIf {_x isNotEqualTo []});
		{_ends pushBackUnique [(_x - _pad + 0.5) * _cell, (_y - _pad + 0.5) * _cell];} forEach [_west, _east];
	};
};
_ends sort true;
private _half = {
	private _r = [];
	{
		private _z = _x;
		while {
			count _r > 1 && {
				private _o = _r select (count _r - 2);
				private _a = _r select (count _r - 1);
				((_a select 0) - (_o select 0)) * ((_z select 1) - (_o select 1)) - ((_a select 1) - (_o select 1)) * ((_z select 0) - (_o select 0)) <= 0
			}
		} do {_r deleteAt (count _r - 1);};
		_r pushBack _z;
	} forEach _this;
	_r deleteAt (count _r - 1);
	_r
};
private _hull = _ends call _half;
reverse _ends;
_hull append (_ends call _half);
reverse _hull;

// what is out there: seabed 500, 1500 and 3000 m beyond the middle of each edge
private _mid = worldSize / 2;
private _outside = [500, 1500, 3000] apply {
	private _d = _x;
	[[-_d, _mid], [worldSize + _d, _mid], [_mid, -_d], [_mid, worldSize + _d]] apply {round getTerrainHeightASL _x}
};
["OUTSIDE", format ["map %1 m, seabed [W, E, S, N] at 500 m %2, 1500 m %3, 3000 m %4", worldSize, _outside select 0, _outside select 1, _outside select 2]] call NIC_PATROL_fnc_log;

NIC_PATROL_grid = [_cell, _w, _pad, _top, _near, _land, _mainCell, _hull];
["SCAN", format ["%1: %2 x %2 cells of %3 m, biggest island %4 km2, took %5 s", worldName, _w, _cell toFixed 0, (_mainSize * _cell * _cell / 1e6) toFixed 1, (diag_tickTime - _start) toFixed 1]] call NIC_PATROL_fnc_log;
