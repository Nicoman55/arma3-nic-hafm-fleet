/*
	NIC HAFM Fleet Patch - deck guns: indirect fire. Finds the charge and the angle with the shortest flight whose path clears the terrain.
	Flat shots first (strongest charge first), then high ones (weakest charge first).
	Parameters: ship, target position ASL, only high shots (flat ones have hit a ridge)
	Returns [state, muzzle speed, high angle, flight time], state 0 = possible, 1 = the ship has to turn, 2 = no way
*/
params ["_ship", "_pos", ["_onlyHigh", false]];
(_ship getVariable "NIC_HAFM_gun") params ["", "", "", "_chamber", "_barrel", "", "_arc", "", "_charges", "_v0", "_maxElev"];
private _rel = _ship getRelDir _pos;
if (_rel > 180) then {_rel = _rel - 360};
private _inArc = abs _rel <= _arc;
private _from = _ship modelToWorldVisualWorld (_ship selectionPosition [_chamber, "Memory"]);
private _d = _from distance2D _pos;
private _az = _from getDir _pos;
private _result = [2, 0, false, 0];
private _weakFirst = +_charges;
reverse _weakFirst;
{
	_x params ["_high", "_list"];
	{
		private _v = _v0 * _x;
		private _sol = [_from, _pos, [0, 0, 0], [0, 0, 0], _v, _high] call NIC_HAFM_fnc_gunSolve;
		if (_sol isNotEqualTo [] && {(_sol select 2) < _maxElev - 1} && {!_onlyHigh || {(_sol select 2) > 30}}) then {
			_sol params ["_dir", "_tof", "_el"];
			private _clear = true;
			private _drop = 9.81 / (2 * (_v * cos _el) ^ 2);
			for "_i" from 1 to 32 do {
				private _s = _d * _i / 33;
				private _z = (_from select 2) + _s * tan _el - _drop * _s ^ 2;
				private _ground = getTerrainHeightASL [(_from select 0) + _s * sin _az, (_from select 1) + _s * cos _az];
				if (_z < _ground + ([8 + 0.008 * _d, 1] select (_i > 30))) exitWith {_clear = false};
			};
			if (_clear) then {
				private _own = !_inArc || {
					((lineIntersectsSurfaces [_from vectorAdd (_dir vectorMultiply (_barrel + 1.5)), _from vectorAdd (_dir vectorMultiply 160), objNull, objNull, true, 3, "FIRE", "GEOM"]) findIf {
						private _obj = _x select 2;
						_obj == _ship || {!isNull attachedTo _obj && {attachedTo _obj == _ship}}
					}) >= 0
				};
				if (_own) then {
					if ((_result select 0) == 2) then {_result = [1, _v, _high, _tof]};
				} else {
					_result = [0, _v, _high, _tof];
				};
			};
		};
		if ((_result select 0) == 0) exitWith {};
	} forEach _list;
	if ((_result select 0) == 0) exitWith {};
} forEach [[false, _charges], [true, _weakFirst]];
_result
