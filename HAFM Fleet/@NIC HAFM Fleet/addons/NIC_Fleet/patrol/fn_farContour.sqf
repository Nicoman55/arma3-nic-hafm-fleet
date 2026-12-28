/*
	Closed line around the island for distances beyond the terrain scan: the rubber band around the land, moved outwards.
	[distance to coast] call NIC_PATROL_fnc_farContour
	Returns [points, outward directions] like NIC_PATROL_fnc_contour, clockwise, one point per grid cell size.
*/
params ["_dist"];
private _cell = NIC_PATROL_grid select 0;
private _hull = NIC_PATROL_grid select 7;
private _n = count _hull;
if (_n < 3) exitWith {[]};
_dist = _dist + _cell;
private _fnc_out = {
	params ["_a", "_b"];
	private _len = (_a distance2D _b) max 0.01;
	[((_a select 1) - (_b select 1)) / _len, ((_b select 0) - (_a select 0)) / _len]
};
private _points = [];
private _out = [];
{
	private _a = _x;
	private _b = _hull select ((_forEachIndex + 1) % _n);
	private _c = _hull select ((_forEachIndex + 2) % _n);
	private _o1 = [_a, _b] call _fnc_out;
	private _o2 = [_b, _c] call _fnc_out;

	// along the edge
	private _k = ceil ((_a distance2D _b) / _cell) max 1;
	for "_i" from 0 to (_k - 1) do {
		_points pushBack [
			(_a select 0) + ((_b select 0) - (_a select 0)) * _i / _k + (_o1 select 0) * _dist,
			(_a select 1) + ((_b select 1) - (_a select 1)) * _i / _k + (_o1 select 1) * _dist
		];
		_out pushBack _o1;
	};
	// around the corner
	private _angle = (_o1 select 0) atan2 (_o1 select 1);
	private _turn = (((_o2 select 0) atan2 (_o2 select 1)) - _angle + 720) % 360;
	_k = ceil ((rad _turn) * _dist / _cell) max 1;
	for "_i" from 0 to (_k - 1) do {
		private _o = [sin (_angle + _turn * _i / _k), cos (_angle + _turn * _i / _k)];
		_points pushBack [(_b select 0) + (_o select 0) * _dist, (_b select 1) + (_o select 1) * _dist];
		_out pushBack _o;
	};
} forEach _hull;
[_points, _out]
