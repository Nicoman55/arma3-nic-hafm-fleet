/*
	NIC HAFM Fleet Patch - CIWS control (own version of HAFM_fnc_CIWS_Search)

	Per-frame handler started by HAFM (CIWS_Toggle / ship AI): [[ship, CIWS index, "Search" or "Track"], handler id].
	Runs where HAFM's CIWS agent is local. Uses HAFM's ship variables unchanged ("Ship CIWS", radar targets) and hands
	missile engagements to HAFM's own CIWS_Attack, exactly like HAFM.

	Difference to HAFM: while no missile is within reach, a gun CIWS (not the RAM launchers) engages enemy infantry
	(NIC_HAFM_fnc_ciwsInfantry). Missiles always come first: as soon as one is within reach, the infantry target is dropped.
	A gun that is empty loads one of its spare magazines (NIC_HAFM_fnc_ciwsReload).
	HAFM's version also picked the closest missile from all radar targets; this one picks the closest one inside the CIWS arc.
*/
params ["_args", "_pfID"];
_args params ["_ship", "_pos", "_phase"];

private _all = _ship getVariable ["Ship CIWS", []];
if (!alive _ship || {count _all <= _pos}) exitWith {[_pfID] call CBA_fnc_removePerFrameHandler};
(_all select _pos) params ["_turret", "_paa", "_coverage", "_active", "_agent", "_missile"];
private _infKey = format ["NIC_HAFM_ciwsInf_%1", _pos];
private _lockKey = format ["NIC_HAFM_ciwsLock_%1", _pos];
private _fnc_unlock = {
	params ["_towardsASL"];
	if (_ship getVariable [_lockKey, false]) then {
		_ship setVariable [_lockKey, false];
		_ship lockCameraTo [_towardsASL, _turret, true];										// temporary lock = release of the ground-target lock
	};
};
if (!_active || {!alive _agent}) exitWith {
	[_pfID] call CBA_fnc_removePerFrameHandler;
	_ship setVariable [_infKey, nil];
	[AGLToASL (_ship getRelPos [100, 0])] call _fnc_unlock;
};
_coverage params ["_covStart", "_covDefault", "_covEnd"];

private _weapon = (_ship weaponsTurret _turret) param [0, ""];										// HAFM: first weapon of the turret is the CIWS
private _magazine = getArray (configFile >> "CfgWeapons" >> _weapon >> "magazines") param [0, ""];
private _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
private _isRam = _ammo isKindOf "M_Zephyr";
private _extra = [0, 1000] select _isRam;

private _fnc_inArc = {
	private _rd = _ship getRelDir (_this select 0);
	if (_covStart > _covEnd) then {_rd >= _covStart || {_rd <= _covEnd}} else {_rd > _covStart && {_rd < _covEnd}}
};
private _fnc_flyingAway = {
	private _d = (_this select 0) getRelDir _ship;
	_d > 100 && {_d < 260}
};

// tracking a missile (HAFM_fnc_CIWS_Attack fires): lost -> back to search
if (_phase == "Track") exitWith {
	if (isNull _missile || {_ship distance2D _missile > 1200 + _extra} || {[_missile] call _fnc_flyingAway}) then {
		(_all select _pos) set [5, objNull];
		_ship setVariable ["Ship CIWS", _all, true];
		[_pfID] call CBA_fnc_removePerFrameHandler;
		[HAFM_fnc_CIWS_Search, 0, [_ship, _pos, "Search"]] call CBA_fnc_addPerFrameHandler;
	} else {
		_agent doWatch _missile;
		_agent doTarget _missile;
	};
};

// gun empty: load a spare magazine, silent meanwhile
if (!_isRam && {(_ship magazineTurretAmmo [_magazine, _turret]) < 1}) exitWith {
	[_ship, _pos, _turret, _magazine] call NIC_HAFM_fnc_ciwsReload;
	_ship setVariable [_infKey, nil];
	[AGLToASL (_ship getRelPos [100, _covDefault])] call _fnc_unlock;
};

// search: closest missile in the arc that is not flying away
private _radar = ((_ship getVariable ["Ship Anti-Missile Radar Targets", []]) apply {_x select 0}) select {!isNull _x};
private _cands = _radar select {[_x] call _fnc_inArc && {!([_x] call _fnc_flyingAway)}};
_missile = objNull;
{
	if (isNull _missile || {_ship distance2D _x < _ship distance2D _missile}) then {_missile = _x};
} forEach _cands;

if (isNull _missile || {_ship distance2D _missile > 2000 + _extra}) exitWith {
	if (!_isRam) then {
		[_ship, _pos, _turret, _weapon, _magazine, _ammo, _agent, _covDefault, _fnc_inArc] call NIC_HAFM_fnc_ciwsInfantry;
	} else {
		_agent doWatch (_ship getRelPos [100, _covDefault]);
	};
};

// missile within reach: drop any infantry target, watch the missile
if (!isNil {_ship getVariable _infKey}) then {
	_ship setVariable [_infKey, nil];
	_agent doTarget objNull;
};
[getPosASL _missile] call _fnc_unlock;
private _dist = _ship distance2D _missile;
_agent doWatch _missile;
_agent doTarget _missile;

if (_dist <= 1300 + _extra && {!(_ship getVariable ["Ship Missile Alarm", false])}) then {
	_ship setVariable ["Ship Missile Alarm", true, true];
	playSound3D ["HAFM_Navy_Core\sound\missile_alert.ogg", _ship, false, getPosASL _ship, 5, 1, 300];
	[{(_this select 0) setVariable ["Ship Missile Alarm", false, true]}, [_ship], 7.5] call CBA_fnc_waitAndExecute;
};

// close enough and flying at the ship: hand over to HAFM's CIWS_Attack
private _toShip = round (_missile getRelDir _ship);
if (_dist <= 1000 + _extra && {_toShip >= 300 || {_toShip <= 60}}) then {
	(_all select _pos) set [5, _missile];
	_ship setVariable ["Ship CIWS", _all, true];
	[_pfID] call CBA_fnc_removePerFrameHandler;

	private _wcfg = configFile >> "CfgWeapons" >> _weapon;
	private _muzzles = getNumber (_wcfg >> "CM_Muzzle_Count");
	private _delay = _muzzles / ((getNumber (_wcfg >> "CM_RateOfFire")) / 60);
	private _resist = getNumber (configFile >> "CfgAmmo" >> typeOf _missile >> "CM_CIWS_Resistance");
	if (_resist == 0) then {_resist = 1};
	private _success = getNumber (_wcfg >> "CM_Success_Rate");
	[HAFM_fnc_CIWS_Search, 0, [_ship, _pos, "Track"]] call CBA_fnc_addPerFrameHandler;
	[HAFM_fnc_CIWS_Attack, _delay, [_ship, _pos, _missile, _resist, _weapon, _muzzles, _success]] call CBA_fnc_addPerFrameHandler;
};
