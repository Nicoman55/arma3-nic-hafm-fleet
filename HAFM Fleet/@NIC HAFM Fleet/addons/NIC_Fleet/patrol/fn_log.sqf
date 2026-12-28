/*
	Writes one line to the RPT, with the number of the ship.
	[category, text, show in chat, ship] call NIC_PATROL_fnc_log
*/
params ["_cat", ["_text", ""], ["_chat", false], ["_ship", objNull]];
private _id = _ship getVariable ["NIC_FLEET_id", 0];
diag_log text format ["PATROL|%1|t=%2|S%3|%4", _cat, time toFixed 0, _id, _text];
if (_chat && hasInterface && {NIC_FLEET_chat}) then {systemChat format ["Ship %1: %2", _id, _text];};
