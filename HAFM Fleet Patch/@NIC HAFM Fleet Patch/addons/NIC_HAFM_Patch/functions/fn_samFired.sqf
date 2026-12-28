/*
	NIC HAFM Fleet Patch - "fired" event of ships with SAMs: the ordered missile is on its way (fn_samWatch.sqf), so the gunner stops firing.
*/
params ["_ship", "_weapon", "", "", "", "", "_missile", "_gunner"];
(_ship getVariable ["NIC_HAFM_samOrder", []]) params [["_target", objNull], ["_ordered", objNull]];
if (isNull _ordered || {_gunner != _ordered} || {(((_ship getVariable ["NIC_HAFM_samLaunchers", []]) findIf {(_x select 2) == _weapon}) < 0)}) exitWith {};
private _entry = (_ship getVariable ["NIC_HAFM_samSeen", createHashMap]) getOrDefault [hashValue _target, []];
if (_entry isNotEqualTo []) then {
	_entry set [3, _missile];
	_entry set [4, time + ([20, 4] call NIC_HAFM_fnc_gunLevel)];
};
_ship setVariable ["NIC_HAFM_samOrder", []];
_gunner doTarget objNull;
_gunner doWatch objNull;
[_ship, "SAM", format ["%1 fired at %2, %3 m", _weapon, typeOf _target, round (_ship distance _target)]] call NIC_HAFM_fnc_gunLog;
