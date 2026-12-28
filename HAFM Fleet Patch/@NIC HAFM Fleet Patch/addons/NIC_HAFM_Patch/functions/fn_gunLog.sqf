// NIC HAFM Fleet Patch - one RPT line (ship, category, text, show in chat: only with the mod NIC HAFM Drone Test)
params ["_ship", "_cat", "_text", ["_chat", false]];
if !(missionNamespace getVariable ["NIC_HAFM_gunDebug", false]) exitWith {};
diag_log text format ["NIC_HAFM|GUN|t=%1|%2 (%3)|%4|%5", time toFixed 1, typeOf _ship, netId _ship, _cat, _text];
if (_chat && {hasInterface} && {missionNamespace getVariable ["NIC_FLEET_chat", !isNil "NIC_DRONE_home"]}) then {systemChat format ["Ship %1: %2", _ship getVariable ["NIC_FLEET_id", ""], _text]};
