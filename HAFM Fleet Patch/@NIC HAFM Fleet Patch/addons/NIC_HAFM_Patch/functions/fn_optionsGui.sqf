/*
	NIC HAFM Fleet Patch - addon options: greys out the debug settings while the box "Debug mode" is not ticked (display event RscDisplayGameOptions).
	Works with the box on the screen, before the options are saved. Names of the controls and variables from CBA 3.20 (cba_settings).
	If CBA changes them, only the grey colour is lost.
*/
params ["_display"];
[_display] spawn {
	params ["_display"];
	disableSerialization;
	while {!isNull _display} do {
		uiSleep 0.1;
		private _group = (_display getVariable ["cba_settings_optionsGroups", createHashMap]) getOrDefault ["nic hafm fleet", controlNull];
		if (!isNull _group && {ctrlShown _group}) then {
			private _rows = _group getVariable ["cba_settings_rows", []];
			private _i = _rows findIf {(_x getVariable ["cba_settings_setting", ""]) == "NIC_HAFM_debug"};
			if (_i >= 0) then {
				private _on = cbChecked ((_rows select _i) controlsGroupCtrl 5100);
				private _names = (missionNamespace getVariable ["NIC_HAFM_debugList", []]) apply {toLower (_x select 0)};
				private _debug = _rows select {toLower (_x getVariable ["cba_settings_setting", ""]) in _names};
				if (_on) then {
					// back to what CBA would show
					if ((_debug findIf {_x getVariable ["NIC_HAFM_grey", false]}) >= 0) then {
						{_x setVariable ["NIC_HAFM_grey", false]} forEach _debug;
						call (missionNamespace getVariable ["cba_settings_fnc_gui_refresh", {}]);
					};
				} else {
					{
						private _row = _x;
						if (!(_row getVariable ["NIC_HAFM_grey", false]) || {_row getVariable ["cba_settings_enabled", true]}) then {
							_row setVariable ["NIC_HAFM_grey", true];
							_row setVariable ["cba_settings_enabled", false];
							{(_row controlsGroupCtrl _x) ctrlEnable false} forEach [5020, 5040, 5041, 5100, 5110, 5120, 5121];
							(_row controlsGroupCtrl 5010) ctrlSetTextColor [1, 1, 1, 0.4];
						};
					} forEach _debug;
				};
			};
		};
	};
};
