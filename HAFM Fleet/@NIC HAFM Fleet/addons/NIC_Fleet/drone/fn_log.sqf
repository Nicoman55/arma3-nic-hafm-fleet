/*
	Writes one line to the RPT.
	[category, text, show in chat] call NIC_DRONE_fnc_log
*/
params ["_cat", ["_text", ""], ["_chat", false]];
diag_log text format ["DRONE|%1|t=%2|%3", _cat, time toFixed 0, _text];
if (_chat && hasInterface && {NIC_FLEET_chat}) then {systemChat format ["Drones: %1", _text];};
