/*
	NIC HAFM Fleet Patch - angular velocity which keeps a ship upright while a script forces its speed (otherwise the bow climbs out of the water).
	[ship, sign, turn in rad/s (false = leave it as it is)] call NIC_HAFM_fnc_level
	Free up to 1 degree, above 4 degrees fully turned back to upright (was 3 and 8: 3 degrees are 4 m at the bow of a destroyer, it dived
	its nose under. Chris, 28.12.2026). NIC_HAFM_levelRange = [free, full] for tests.
*/
params ["_ship", ["_sign", 1], ["_yaw", false]];
private _up = vectorUp _ship;
private _tilt = acos (((_up select 2) max -1) min 1);
(missionNamespace getVariable ["NIC_HAFM_levelRange", [1, 4]]) params ["_free", "_full"];
private _level = (((_tilt - _free) / (_full - _free)) max 0) min 1;
private _spin = angularVelocity _ship;
private _keep = _yaw isEqualType false;
if (_keep && {_level <= 0}) exitWith {};
if (_keep) then {_yaw = _spin select 2;};
_ship setAngularVelocity [
	(_spin select 0) * (1 - _level) - _sign * 0.4 * _level * (_up select 1),
	(_spin select 1) * (1 - _level) + _sign * 0.4 * _level * (_up select 0),
	_yaw
];
