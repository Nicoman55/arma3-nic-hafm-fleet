/*
	NIC HAFM Fleet Patch - steady ship for firing: brakes to below 5 km/h and stops turning. Call it every frame as long as it is needed.
	Parameters: ship, turn (0 = none, 1 = slowly to the right, -1 = to the left, only to bring the gun to bear)
	The orders of the crew are not touched, afterwards the ship goes on by itself. A torpedo in the water comes first: no hold.
	With the mod NIC HAFM Patrol Test the helmsman of the patrol does the work.
*/
params ["_ship", ["_turn", 0]];
if (!local _ship || {isPlayer driver _ship}) exitWith {};
(_ship getVariable ["NIC_HAFM_holdState", [-1, -1, 0, 0, 0, 0, false, 0]]) params ["_frame", "_last", "_speed", "_rate", "_turnStart", "_dirStart", "_torpedo", "_nextLook"];
if (_frame == diag_frameNo) exitWith {};
if (_turn == 0) then {		// a CIWS wants to reach a target (fn_ciwsTurn.sqf)
	(_ship getVariable ["NIC_HAFM_ciwsTurn", [-1, 0]]) params ["_ciwsUntil", "_ciwsTurn"];
	if (time < _ciwsUntil) then {_turn = _ciwsTurn};
};

if (time >= _nextLook) then {
	_nextLook = time + 1;
	_torpedo = ((_ship nearEntities ["Ship", 1000]) findIf {
		(_x isKindOf "HAFM_Torpedo" || {_x isKindOf "DEVAS_Torpedo"}) && {(_x getVariable ["Torpedo Target", objNull]) == _ship}
	}) >= 0;
};
private _vel = velocity _ship;
private _now = vectorMagnitude [_vel select 0, _vel select 1, 0];
private _spin = angularVelocity _ship;
if (isNil "NIC_HAFM_spin") then {NIC_HAFM_spin = 1};
if (time - _last > 1) then {		// hold begins
	_speed = _now;
	_rate = NIC_HAFM_spin * deg (_spin select 2);
	_turnStart = 0;
};
private _wanted = 2.5 * _turn;
private _dt = diag_deltaTime min 0.1;

if (_torpedo) exitWith {_ship setVariable ["NIC_HAFM_holdState", [diag_frameNo, -1, 0, 0, 0, 0, true, _nextLook]]};
if (_ship getVariable ["NIC_PATROL_auto", false]) exitWith {
	_ship setVariable ["NIC_PATROL_limit", [1.2, time + 1]];
	_ship setVariable ["NIC_HAFM_hold", [_wanted, time + 0.5]];
	_ship setVariable ["NIC_HAFM_holdState", [diag_frameNo, time, _now, 0, 0, 0, false, _nextLook]];
};

_speed = ((_speed min _now) - _dt) max 1.2;		// 1 m/s2 down to 4.3 km/h
if (_now > _speed) then {
	private _k = _speed / _now;
	_ship setVelocity [(_vel select 0) * _k, (_vel select 1) * _k, _vel select 2];
};
_rate = _rate + (((_wanted - _rate) max (-0.8 * _dt)) min (0.8 * _dt));

// which sign turns to the right? Check after 5 s of turning
if (_turn == 0) then {_turnStart = 0} else {
	if (_turnStart == 0) then {_turnStart = time; _dirStart = getDir _ship};
	if (time - _turnStart > 5) then {
		private _turned = (((getDir _ship) - _dirStart + 900) % 360) - 180;
		if (_turned * _turn < -1) then {NIC_HAFM_spin = -NIC_HAFM_spin};
		_turnStart = 0;
	};
};
[_ship, NIC_HAFM_spin, NIC_HAFM_spin * rad _rate] call NIC_HAFM_fnc_level;
_ship setVariable ["NIC_HAFM_holdState", [diag_frameNo, time, _speed, _rate, _turnStart, _dirStart, false, _nextLook]];
