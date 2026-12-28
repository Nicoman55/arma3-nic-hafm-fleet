/*
	Free line to or from the tanker: 3000 m clear of the coast. Ends closer to the coast are allowed as long as the line leads away from it,
	half a metre more distance for every metre.
	[from, to, clearance, minimum depth] call NIC_SERVICE_fnc_free   (needs the terrain scan)
*/
params ["_from", "_to", ["_coast", 3000], ["_depth", 10]];
private _len = (_from distance2D _to) max 1;
private _ux = ((_to select 0) - (_from select 0)) / _len;
private _uy = ((_to select 1) - (_from select 1)) / _len;
private _near1 = ([_from, _coast] call NIC_PATROL_fnc_coastDist) * 0.9;
private _near2 = ([_to, _coast] call NIC_PATROL_fnc_coastDist) * 0.9;
private _clear = true;
private _s = 0;
while {_clear && {_s < _len}} do {
	private _p = [(_from select 0) + _s * _ux, (_from select 1) + _s * _uy];
	private _need = _coast min (_near1 + _s * 0.5) min (_near2 + (_len - _s) * 0.5);
	private _dist = [_p, _coast] call NIC_PATROL_fnc_coastDist;
	if (_dist < _need) then {_clear = false;};
	_s = _s + ((((_dist - _need) * 0.6) max 60) min 1500);
};
// sandbanks
if (_clear) then {
	for "_d" from 0 to _len step 50 do {
		if (getTerrainHeightASL [(_from select 0) + _d * _ux, (_from select 1) + _d * _uy] > -_depth) exitWith {_clear = false;};
	};
};
_clear
