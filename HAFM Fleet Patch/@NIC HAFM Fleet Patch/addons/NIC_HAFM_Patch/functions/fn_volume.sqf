/*
	NIC HAFM Fleet Patch - window "Volume Control" of the drone warner.
	["load", display] / ["change", new value] / ["close"] call NIC_HAFM_fnc_volume
	The new volume counts at once, moving the slider plays the beep. OK and Esc both keep it, it is saved in the player's profile.
*/
params ["_mode", "_arg"];
private _fnc_text = {
	params ["_display"];
	(_display displayCtrl 1901) ctrlSetText ([format ["%1 %2", round NIC_HAFM_beepVolume, "%"], localize "STR_NIC_HAFM_WARNER_SILENT"] select (NIC_HAFM_beepVolume < 1));
};
switch (_mode) do {
	case "load": {
		uiNamespace setVariable ["NIC_HAFM_volumeDisplay", _arg];
		private _slider = _arg displayCtrl 1900;
		_slider sliderSetRange [0, 100];
		_slider sliderSetSpeed [5, 10];
		_slider sliderSetPosition NIC_HAFM_beepVolume;
		[_arg] call _fnc_text;
		ctrlSetFocus _slider;
	};
	case "change": {
		NIC_HAFM_beepVolume = (round _arg) max 0 min 100;
		[uiNamespace getVariable ["NIC_HAFM_volumeDisplay", displayNull]] call _fnc_text;
		// one beep at a time while the slider is dragged
		if (diag_tickTime - (missionNamespace getVariable ["NIC_HAFM_volumeBeep", -1]) > 0.35) then {
			NIC_HAFM_volumeBeep = diag_tickTime;
			[] call NIC_HAFM_fnc_beep;
		};
	};
	case "close": {
		profileNamespace setVariable ["NIC_HAFM_beepVolume", NIC_HAFM_beepVolume];
		saveProfileNamespace;
	};
};
