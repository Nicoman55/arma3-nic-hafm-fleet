/*
	Closed line around the biggest island: the inner edge of the water a ship may use.
	[minimum coast distance, minimum depth] call NIC_PATROL_fnc_contour   (scheduled)
	Returns [points, outward directions], one point per grid cell, clockwise. [] = no such line.
*/
params ["_coast", "_depth"];
NIC_PATROL_grid params ["_cell", "_w", "_pad", "_top", "_near", "", "_main"];
if (_main < 0) exitWith {[]};

// blocked cells: too close to land or too shallow
private _limit = (_coast / _cell) ^ 2;
private _mask = [];
for "_y" from 0 to (_w - 1) do {
	isNil {
		for "_x" from 0 to (_w - 1) do {
			private _c = _y * _w + _x;
			private _l = _near select _c;
			_mask pushBack (
				(_top select _c) > -_depth
				|| {_l >= 0 && {(_l % _w - _x) ^ 2 + (floor (_l / _w) - _y) ^ 2 <= _limit}}
			);
		};
	};
};

private _toPos = {[(_this % _w - _pad + 0.5) * _cell, (floor (_this / _w) - _pad + 0.5) * _cell]};
private _mainPos = _main call _toPos;
private _dirs = [-1, _w - 1, _w, _w + 1, 1, 1 - _w, -_w, -_w - 1];	// W, NW, N, NE, E, SE, S, SW
private _cells = [];
private _c = _main;

// go west from the island to the first free cell and follow the edge clockwise
while {_cells isEqualTo [] && {_c % _w > 0}} do {
	while {_c % _w > 0 && {_mask select _c}} do {_c = _c - 1;};
	if (_c % _w > 0) then {
		private _first = _c + 1;
		private _cur = _first;
		private _back = 0;
		private _firstDir = -1;
		private _trace = [];
		private _run = true;
		while {_run} do {
			private _dir = -1;
			for "_k" from 1 to 8 do {
				private _d = (_back + _k) % 8;
				if (_mask select (_cur + (_dirs select _d))) exitWith {_dir = _d;};
			};
			if (_dir < 0 || {_cur == _first && {_dir == _firstDir}} || {count _trace > 50000}) then {
				_run = false;
			} else {
				if (_firstDir < 0) then {_firstDir = _dir;};
				_trace pushBack _cur;
				_cur = _cur + (_dirs select _dir);
				_back = (_dir + ([6, 5] select (_dir % 2))) % 8;
			};
		};
		private _polygon = _trace apply {(_x call _toPos) + [0]};
		if (count _trace > 20 && {(_mainPos + [0]) inPolygon _polygon}) then {
			_cells = _trace;
		} else {
			// edge of a lagoon: carry on west of it
			while {_c % _w > 0 && {!(_mask select _c)}} do {_c = _c - 1;};
		};
	};
};
if (_cells isEqualTo []) exitWith {[]};

// smooth the steps of the grid
private _raw = _cells apply {_x call _toPos};
private _n = count _raw;
private _points = [];
{
	private _sx = 0;
	private _sy = 0;
	for "_k" from -2 to 2 do {
		private _p = _raw select ((_forEachIndex + _k + _n) % _n);
		_sx = _sx + (_p select 0);
		_sy = _sy + (_p select 1);
	};
	_points pushBack [_sx / 5, _sy / 5];
} forEach _raw;

private _out = [];
private _last = [-1, 0];
{
	private _a = _points select ((_forEachIndex - 4 + _n) % _n);
	private _b = _points select ((_forEachIndex + 4) % _n);
	private _dx = (_b select 0) - (_a select 0);
	private _dy = (_b select 1) - (_a select 1);
	private _len = sqrt (_dx * _dx + _dy * _dy);
	if (_len > 1) then {_last = [-_dy / _len, _dx / _len];};	// clockwise: open sea is on the left
	_out pushBack _last;
} forEach _points;
[_points, _out]
