/*
	NIC HAFM Fleet Patch - cruise missiles at targets reported by drones, every 2 s (called by fn_gunScan.sqf).
	Difficulty 5: tanks (also tracked APCs) and artillery vehicles, 6: wheeled APCs as well, 7: the same, but without a reserve.
	Below 7 one missile is kept for self defence. fn_strike.sqf does the launch.
*/
params ["_ship", "_side"];
private _level = round NIC_HAFM_gunDifficulty;
if (_level < 5 || {((_ship getVariable ["Silo Status", [0]]) select 0) <= ([1, 0] select (_level >= 7))}) exitWith {};
private _reaction = [90, 10] call NIC_HAFM_fnc_gunLevel;
private _list = _ship getVariable ["NIC_HAFM_attackers", createHashMap];
private _new = false;
{
	_y params ["_obj", "_first", "_seen"];
	if (
		alive _obj && {time - _seen < 15} && {time - _first >= _reaction} && {_obj isKindOf "LandVehicle"} && {!(_obj isKindOf "StaticWeapon")}
		&& {_obj isKindOf "Tank" || {getNumber (configOf _obj >> "artilleryScanner") > 0} || {_level >= 6 && {_obj isKindOf "Wheeled_APC_F"}}}
	) then {
		private _men = (crew _obj) select {alive _x};
		if (_men isEqualTo [] || {_side getFriend (side group (_men select 0)) >= 0.6}) exitWith {};
		private _old = _list getOrDefault [_x, []];
		if (_old isNotEqualTo []) exitWith {_old set [2, time]};
		_list set [_x, [_obj, time - 100, time, 0, -1, true]];
		_new = true;
	};
} forEach (_ship getVariable ["NIC_HAFM_reports", createHashMap]);
if (!_new) exitWith {};
_ship setVariable ["NIC_HAFM_attackers", _list];
if (_ship getVariable ["NIC_HAFM_striking", false]) exitWith {};
_ship setVariable ["NIC_HAFM_striking", true];
[NIC_HAFM_fnc_strike, [_ship], 1] call CBA_fnc_waitAndExecute;
