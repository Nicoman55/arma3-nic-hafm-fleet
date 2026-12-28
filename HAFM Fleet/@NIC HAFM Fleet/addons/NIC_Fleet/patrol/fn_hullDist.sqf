/*
	Distance to the rubber band around all land of the map (hull of the terrain scan). For positions outside of it.
	[position] call NIC_PATROL_fnc_hullDist
*/
params ["_pos"];
private _hull = NIC_PATROL_grid select 7;
private _n = count _hull;
if (_n < 3) exitWith {1e6};
_pos params ["_px", "_py"];
private _best = 1e6;
{
	_x params ["_ax", "_ay"];
	(_hull select ((_forEachIndex + 1) % _n)) params ["_bx", "_by"];
	private _dx = _bx - _ax;
	private _dy = _by - _ay;
	private _t = ((((_px - _ax) * _dx + (_py - _ay) * _dy) / ((_dx * _dx + _dy * _dy) max 0.01)) max 0) min 1;
	private _d = sqrt ((_px - _ax - _t * _dx) ^ 2 + (_py - _ay - _t * _dy) ^ 2);
	if (_d < _best) then {_best = _d;};
} forEach _hull;
_best
