/*
	NIC HAFM Fleet Patch - somebody hits the ship (called by fn_shipDamage.sqf). Remembers tanks, APCs and artillery vehicles as
	targets for a cruise missile (fn_strike.sqf). Only from difficulty 3 on, only for ships with cruise missiles.
*/
params ["_ship", "_source"];
private _veh = vehicle _source;
if (isNull _veh || {_veh == _ship} || {round NIC_HAFM_gunDifficulty < 3}) exitWith {};
private _list = _ship getVariable ["NIC_HAFM_attackers", createHashMap];
private _key = hashValue _veh;
private _old = _list getOrDefault [_key, []];
if (_old isNotEqualTo []) exitWith {
	_old set [2, time];
	if (count _old > 5) then {_old resize 5; _old set [1, time]};		// so far only reported by a drone, now a real attacker
};
private _cfg = configOf _veh;
if !(_veh isKindOf "Tank" || {_veh isKindOf "Wheeled_APC_F"} || {_veh isKindOf "LandVehicle" && {!(_veh isKindOf "StaticWeapon")} && {getNumber (_cfg >> "artilleryScanner") > 0}}) exitWith {};
if (((_ship getVariable ["Silo Status", [0]]) select 0) < 1) exitWith {};
if ((side group effectiveCommander _ship) getFriend (side group effectiveCommander _veh) >= 0.6) exitWith {};
_list set [_key, [_veh, time, time, 0, -1]];		// vehicle, first hit, last hit, missiles fired at it, time of the last launch
_ship setVariable ["NIC_HAFM_attackers", _list];
[_ship, "ATTACKER", format ["%1 %2 m", typeOf _veh, round (_ship distance2D _veh)]] call NIC_HAFM_fnc_gunLog;
if (_ship getVariable ["NIC_HAFM_striking", false]) exitWith {};
_ship setVariable ["NIC_HAFM_striking", true];
[NIC_HAFM_fnc_strike, [_ship], 1] call CBA_fnc_waitAndExecute;
