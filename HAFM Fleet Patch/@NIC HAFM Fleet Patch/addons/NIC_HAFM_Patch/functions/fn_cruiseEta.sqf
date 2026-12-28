/*
	NIC HAFM Fleet Patch - seconds until a cruise missile hits.
	[missile, target position, seconds since the launch] call NIC_HAFM_fnc_cruiseEta
	During the climb from measured flight times (27./28.12.2026), later from distance and speed: 3 m/s2 up to 1000 km/h.
*/
params ["_missile", "_pos", "_age"];
private _dist = _missile distance2D _pos;
if (_age > 18) exitWith {
	private _v = (vectorMagnitude velocity _missile) max 50;
	private _top = 277 max _v;
	private _tUp = (_top - _v) / 3;
	private _dUp = (_v + _top) / 2 * _tUp;
	if (_dist < _dUp) then {(sqrt (_v ^ 2 + 6 * _dist) - _v) / 3} else {_tUp + (_dist - _dUp) / _top}
};
// whole distance from the ship
private _from = _missile getVariable ["NIC_HAFM_launchPos", getPosASL _missile];
private _range = _from distance2D _pos;
private _table = [[1200, 15], [2000, 20], [3100, 21], [5600, 31], [12300, 57], [19600, 87], [35800, 150], [100000, 382]];
private _i = _table findIf {(_x select 0) >= _range};
private _eta = 15;
if (_i != 0) then {
	if (_i < 0) then {_i = count _table - 1};
	(_table select (_i - 1)) params ["_d0", "_t0"];
	(_table select _i) params ["_d1", "_t1"];
	_eta = linearConversion [_d0, _d1, _range, _t0, _t1, false];
};
(_eta - _age) max 1
