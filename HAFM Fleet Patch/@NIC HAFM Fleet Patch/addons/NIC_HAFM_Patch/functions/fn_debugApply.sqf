/*
	NIC HAFM Fleet Patch - debug mode: gives the debug variables the value which counts (CBA event CBA_SettingChanged, every machine).
	CBA writes the box of a setting into its variable. While the debug mode is off, the "off" value goes there instead, the box keeps its state.
	[name of the changed setting] call NIC_HAFM_fnc_debugApply
*/
params ["_name"];
private _all = _name == "NIC_HAFM_debug";
private _on = missionNamespace getVariable ["NIC_HAFM_debug", false];
{
	_x params ["_setting", "_off"];
	if (_all || {_name == _setting}) then {
		private _value = _off;
		if (_on) then {_value = [_setting] call cba_settings_fnc_get};
		if (!isNil "_value") then {missionNamespace setVariable [_setting, _value]};
	};
} forEach NIC_HAFM_debugList;
