/*
	Start of the fleet mod (postInit). The fleet lives on the server, the test actions only in the editor or on a host.
*/
if (isClass (configFile >> "CfgPatches" >> "NIC_Patrol") || {isClass (configFile >> "CfgPatches" >> "NIC_Drone")}) exitWith {
	if (hasInterface) then {["NIC HAFM Fleet: please unload the mods NIC HAFM Patrol Test and NIC HAFM Drone Test, they are part of this mod now."] spawn {sleep 3; hint (_this select 0); systemChat (_this select 0);};};
	diag_log text "NIC_FLEET|not started, Patrol Test or Drone Test is loaded";
};
if (!isServer) exitWith {};

NIC_FLEET_ships = [];			// all living ships of the fleet
NIC_FLEET_number = 0;
if (isNil "NIC_FLEET_stats") then {NIC_FLEET_stats = [0, 0, 0, 0, 0];};		// shells, cruise missiles, drones lost, ships sunk, ships in total
NIC_DRONE_number = 0;
NIC_DRONE_contactNumber = 0;
NIC_FLEET_load = 0;
NIC_FLEET_loadSteer = 0;
NIC_FLEET_loadMax = 0;
NIC_FLEET_loadStart = diag_tickTime;

["NIC_FLEET_fired", {
	params ["_obj", "_loud"];
	_obj setVariable ["NIC_DRONE_fired", time - _loud];
}] call CBA_fnc_addEventHandler;

[{[] call NIC_FLEET_fnc_tick}, 0.2] call CBA_fnc_addPerFrameHandler;
[{
	if (NIC_FLEET_ships isEqualTo []) exitWith {};
	private _begin = diag_tickTime;
	{
		if (alive _x) then {
			[_x] call NIC_PATROL_fnc_steer;
			[_x] call NIC_DRONE_fnc_steer;
		};
	} forEach NIC_FLEET_ships;
	NIC_FLEET_loadSteer = NIC_FLEET_loadSteer + diag_tickTime - _begin;
}, 0] call CBA_fnc_addPerFrameHandler;

if (!hasInterface) exitWith {};
// always there, but only visible in the debug mode with the test actions ticked: no restart needed
NIC_SERVICE_menu = false;		// the three actions behind "Send to Service"
NIC_FLEET_addActions = {
	params ["_unit"];
	{_unit disableUAVConnectability [_x, true];} forEach (NIC_FLEET_ships apply {_x getVariable ["NIC_DRONE_list", []]} call {private _all = []; {_all append _x;} forEach _this; _all});
	_unit addAction ["<t color='#FF9F7F'>Fleet: one ship near me</t>", {[] call NIC_FLEET_fnc_testShip;}, nil, 0.9, false, true, "", "NIC_FLEET_testActions"];
	_unit addAction ["<t color='#FF9F7F'>Fleet: whole fleet arrives</t>", {
		private _classes = [];
		for "_i" from 1 to round NIC_FLEET_size do {_classes pushBack (["HAFM_052D", "HAFM_Admiral", "HAFM_BUYAN", "HAFM_052C"] select ((_i - 1) % 4));};
		[_classes] spawn NIC_FLEET_fnc_addFleet;
		systemChat format ["Fleet: %1 ships are on their way, this takes a while.", count _classes];
	}, nil, 0.8, false, true, "", "NIC_FLEET_testActions"];
	_unit addAction ["<t color='#FF9F7F'>Fleet: whole fleet with tanker, 35 km out</t>", {
		private _classes = [];
		for "_i" from 1 to round NIC_FLEET_size do {_classes pushBack (["HAFM_052D", "HAFM_Admiral", "HAFM_BUYAN", "HAFM_052C"] select ((_i - 1) % 4));};
		private _guards = [NIC_HAFM_gunDifficulty] call NIC_SERVICE_fnc_guards;
		[_classes, _guards] spawn NIC_FLEET_fnc_addFleet;
		systemChat format ["Fleet: tanker, %1 guards and %2 ships are on their way, this takes a while.", count _guards, count _classes];
	}, nil, 0.79, false, true, "", "NIC_FLEET_testActions"];
	_unit addAction ["<t color='#FF9F7F'>Fleet: remove all ships</t>", {
		{[_x, true] call NIC_FLEET_fnc_removeShip;} forEach +NIC_FLEET_ships;
		systemChat "Fleet: removed.";
	}, nil, 0.4, false, true, "", "NIC_FLEET_testActions && {NIC_FLEET_ships isNotEqualTo []}"];
	_unit addAction ["<t color='#9FFF7F'>Fleet: HALO jump</t>", {[] call NIC_FLEET_fnc_haloJump;}, nil, 0.7, false, true, "", "NIC_FLEET_testActions"];
	_unit addAction ["<t color='#7F9FFF'>Fleet: destroy the nearest drone</t>", {
		private _list = [];
		{{if (alive _x) then {_list pushBack [_x distance player, netId _x, _x];};} forEach (_x getVariable ["NIC_DRONE_list", []]);} forEach NIC_FLEET_ships;
		if (_list isEqualTo []) exitWith {systemChat "Drones: none in the air.";};
		_list sort true;
		((_list select 0) select 2) setDamage 1;
	}, nil, 0.5, false, true, "", "NIC_FLEET_testActions && {NIC_FLEET_ships isNotEqualTo []}"];
	_unit addAction ["<t color='#7F9FFF'>Fleet: sink the nearest ship</t>", {
		private _list = (NIC_FLEET_ships select {alive _x}) apply {[_x distance player, netId _x, _x]};
		_list sort true;
		((_list select 0) select 2) setDamage 1;
	}, nil, 0.3, false, true, "", "NIC_FLEET_testActions && {NIC_FLEET_ships isNotEqualTo []}"];
	_unit addAction ["<t color='#FFE07F'>Send to Service</t>", {
		NIC_SERVICE_menu = !NIC_SERVICE_menu;
		if (NIC_SERVICE_menu && {isNull ([] call NIC_SERVICE_fnc_tanker)}) then {systemChat "Service: there is no living ship with the name Tanker on the map.";};
	}, nil, 0.65, false, false, "", "NIC_FLEET_testActions && {NIC_FLEET_ships isNotEqualTo []}"];
	{
		_unit addAction [format ["<t color='#FFE07F'>    %1</t>", _x], {
			NIC_SERVICE_menu = false;
			[_this select 3] call NIC_SERVICE_fnc_send;
		}, _x, 0.64 - 0.01 * _forEachIndex, false, true, "", "NIC_FLEET_testActions && {NIC_SERVICE_menu && {NIC_FLEET_ships isNotEqualTo []}}"];
	} forEach ["deplete fuel", "deplete ammo", "deplete health"];
};
[] spawn {
	waitUntil {sleep 0.5; !isNull player && {alive player}};
	[player] call NIC_FLEET_addActions;
	player addEventHandler ["Respawn", {[_this select 0] call NIC_FLEET_addActions}];
	if (NIC_FLEET_testActions) then {[] call NIC_PATROL_fnc_scan;};
};
