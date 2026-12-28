/*
	Distance of a position to the nearest land.
	[position, limit] call NIC_PATROL_fnc_coastDist
	Exact (about 40 m) near and below the limit, rough far beyond it. Needs the terrain scan.
*/
params ["_pos", ["_limit", 0]];
NIC_PATROL_grid params ["_cell", "_w", "_pad", "", "_near", "_land"];

// beyond the scan: distance to the rubber band around the land, never more than the real distance
private _gx = floor ((_pos select 0) / _cell) + _pad;
private _gy = floor ((_pos select 1) / _cell) + _pad;
if ((_gx min _gy) < 1 || {(_gx max _gy) > _w - 2}) exitWith {[_pos] call NIC_PATROL_fnc_hullDist};

private _cx = ((floor ((_pos select 0) / _cell) + _pad) max 1) min (_w - 2);
private _cy = ((floor ((_pos select 1) / _cell) + _pad) max 1) min (_w - 2);
private _l = _near select (_cy * _w + _cx);
if (_l < 0) exitWith {1e6};

private _dist = _pos distance2D [(_l % _w - _pad + 0.5) * _cell, (floor (_l / _w) - _pad + 0.5) * _cell];
if (_dist > _limit + 3 * _cell) exitWith {_dist};
private _best = 1e6;
{
	{
		private _d = _pos distance2D _x;
		if (_d < _best) then {_best = _d;};
	} forEach (_land select (_l + _x));
} forEach [0, -1, 1, -_w, _w, -_w - 1, -_w + 1, _w - 1, _w + 1];
_best
