/*
	Is the straight line between two positions free for a ship?
	[from, to, minimum coast distance, minimum depth] call NIC_PATROL_fnc_lineClear
*/
params ["_from", "_to", "_coast", "_depth"];
private _len = _from distance2D _to;
private _steps = ceil (_len / ([40, 250] select (_coast > 4500))) max 1;		// far out there is nothing to miss
private _dx = ((_to select 0) - (_from select 0)) / _steps;
private _dy = ((_to select 1) - (_from select 1)) / _steps;
private _clear = true;
for "_i" from 0 to _steps do {
	private _p = [(_from select 0) + _i * _dx, (_from select 1) + _i * _dy];
	if (
		getTerrainHeightASL _p > -_depth
		|| {_p findIf {_x < -NIC_PATROL_outside || _x > worldSize + NIC_PATROL_outside} >= 0}
		|| {_coast > 0 && {([_p, _coast] call NIC_PATROL_fnc_coastDist) < _coast}}
	) exitWith {_clear = false;};
};
_clear
