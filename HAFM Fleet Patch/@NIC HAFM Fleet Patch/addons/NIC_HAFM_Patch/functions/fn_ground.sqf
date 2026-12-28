/*
	NIC HAFM Fleet Patch - running aground, twice per second where the ship is local. Not for the CB90, it is made for beaches.
	Damage by speed, once per grounding: below 10 km/h none, 10-30 km/h 5-20 %, above 20-50 % (at 60 km/h) and the engine suffers as well.
	It never sinks the ship. The keel is measured once per ship with rays from below.
*/
params ["_ship"];
if (!alive _ship) exitWith {};
[NIC_HAFM_fnc_ground, [_ship], 0.5] call CBA_fnc_waitAndExecute;
if (!local _ship || {!isNull attachedTo _ship}) exitWith {};
(_ship getVariable ["NIC_HAFM_groundState", [0, 0, false, 0]]) params ["_before", "_top", "_aground", "_freeSince"];
private _speed = vectorMagnitude velocity _ship;
_top = _speed max (_top - 1);		// highest speed of the last seconds, falls 2 m/s2
if (_top < 1 || {getTerrainHeightASL getPosASL _ship < -60}) exitWith {_ship setVariable ["NIC_HAFM_groundState", [_speed, _top, _aground && {_top < 1}, 0]]};

private _keel = _ship getVariable "NIC_HAFM_keel";
if (isNil "_keel") then {
	_keel = [];
	private _half = (((0 boundingBoxReal _ship) select 1) select 1) min 120;
	{
		private _y = _half * _x;
		private _hits = lineIntersectsSurfaces [_ship modelToWorldWorld [0, _y, -60], _ship modelToWorldWorld [0, _y, 30], objNull, objNull, true, 5, "GEOM", "FIRE"];
		private _i = _hits findIf {(_x select 2) == _ship};
		if (_i >= 0) then {_keel pushBack (_ship worldToModel ASLToAGL ((_hits select _i) select 0))};
	} forEach [-0.8, -0.4, 0, 0.4, 0.7, 0.9];
	if (count _keel < 3) then {		// rays found nothing: draught of the ship (m) below the sea level
		private _draught = [6, 2.7] select ((["HAFM_BUYAN", "HAFM_GunBoat", "HAFM_Russen"] findIf {_ship isKindOf _x}) >= 0);
		_keel = [-0.8, -0.4, 0, 0.4, 0.7, 0.9] apply {
			private _p = _ship modelToWorldWorld [0, _half * _x, 0];
			_p set [2, -_draught];
			_ship worldToModel ASLToAGL _p
		};
	};
	_ship setVariable ["NIC_HAFM_keel", _keel];
	[_ship, "KEEL", format ["points %1", _keel apply {[round (_x select 1), (_x select 2) toFixed 1]}]] call NIC_HAFM_fnc_gunLog;
};
private _deep = -1000;		// how far is the keel below the ground?
{
	private _p = _ship modelToWorldWorld _x;
	_deep = _deep max ((getTerrainHeightASL _p) - (_p select 2));
} forEach _keel;
private _contact = _deep > 1 || {_deep > -0.3 && {_before - _speed > 1}};		// clearly in the ground, or touching it and suddenly slower
if (_contact) then {
	_freeSince = 0;
	if (!_aground) then {
		_aground = true;
		private _kmh = _top * 3.6;
		private _loss = 0;
		if (_kmh >= 10) then {_loss = linearConversion [10, 30, _kmh, 0.05, 0.2, true]};
		if (_kmh > 30) then {_loss = linearConversion [30, 60, _kmh, 0.2, 0.5, true]};
		private _old = damage _ship;
		private _new = ((_old + _loss) min 0.9) max _old;
		if (_loss > 0) then {
			(getAllHitPointsDamage _ship) params [["_names", []], "", ["_values", []]];
			_ship setDamage [_new, false];
			{		// setDamage changes all parts, put them back
				private _value = _x;
				if (_kmh > 30 && {"engine" in toLower (_names select _forEachIndex)}) then {_value = _value max ((_value + _loss * 1.2) min 0.89)};
				_ship setHitIndex [_forEachIndex, _value, false];
			} forEach _values;
		};
		[_ship, "AGROUND", format ["ran aground at %1 km/h, hull damage %2 -> %3 %4", round _kmh, round (100 * _old), round (100 * damage _ship), "%"]] call NIC_HAFM_fnc_gunLog;
		private _players = (crew _ship) select {isPlayer _x};
		if (_players isNotEqualTo []) then {
			(["The ship has run aground.", format ["The ship has run aground: %1 %2 hull damage!", round (100 * _loss), "%"]] select (_loss > 0)) remoteExec ["systemChat", _players];
		};
	};
} else {
	if (_aground && {_deep < -1}) then {		// half a minute of free water: counts again
		if (_freeSince == 0) then {_freeSince = time};
		if (time - _freeSince > 30) then {_aground = false};
	};
};
_ship setVariable ["NIC_HAFM_groundState", [_speed, _top, _aground, _freeSince]];
