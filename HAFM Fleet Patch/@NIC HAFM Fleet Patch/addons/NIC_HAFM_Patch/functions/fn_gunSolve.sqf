/*
	NIC HAFM Fleet Patch - deck guns: ballistic solution without air friction (the shells have none)
	Parameters: gun position ASL, target position ASL, velocity of the target, velocity of the ship, muzzle speed, high angle
	Returns [direction, flight time, elevation] or [] if out of reach. Lead for at most 15 s, farther ahead is guessing.
*/
params ["_from", "_target", "_vTarget", "_vShip", "_v", ["_high", false]];
private _res = [];
private _p = _target;
for "_i" from 1 to 4 do {
	private _d = (_from distance2D _p) max 1;
	private _h = (_p select 2) - (_from select 2);
	private _disc = _v ^ 4 - 9.81 * (9.81 * _d ^ 2 + 2 * _h * _v ^ 2);
	if (_disc < 0) exitWith {_res = []};
	private _root = sqrt _disc;
	if (!_high) then {_root = -_root};
	private _el = atan ((_v ^ 2 + _root) / (9.81 * _d));
	private _az = _from getDir _p;
	private _tof = _d / (_v * cos _el);
	_res = [[(sin _az) * cos _el, (cos _az) * cos _el, sin _el], _tof, _el];
	_p = (_target vectorAdd (_vTarget vectorMultiply (_tof min 15))) vectorDiff (_vShip vectorMultiply _tof);
};
_res
