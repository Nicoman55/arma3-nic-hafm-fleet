/*
	Test action "Send to Service": the nearest HAFM ship to the player gets below a limit and goes to the tanker at once.
	["deplete fuel"] call NIC_SERVICE_fnc_send
*/
params ["_kind"];
private _list = (NIC_FLEET_ships select {alive _x && {(_x getVariable ["NIC_FLEET_role", ""]) != "tanker"}}) apply {[_x distance player, _x getVariable ["NIC_FLEET_id", 0], _x]};
if (_list isEqualTo []) exitWith {systemChat "Service: no ship of the fleet.";};
_list sort true;
private _ship = (_list select 0) select 2;
if (isNull ([] call NIC_SERVICE_fnc_tanker)) exitWith {systemChat "Service: there is no living ship with the name Tanker on the map.";};
if ((_ship getVariable ["NIC_SERVICE_state", ""]) != "") exitWith {systemChat "Service: the nearest ship is on its way to the tanker already.";};
if (isNil {_ship getVariable "NIC_SERVICE_full"}) exitWith {systemChat "Service: the ship is too new, try again in 15 seconds.";};
[_ship, _kind] call NIC_SERVICE_fnc_deplete;
_ship setVariable ["NIC_SERVICE_quick", true];		// test: the service takes 2 real minutes
_ship setVariable ["NIC_SERVICE_nextCheck", 0];
