/*
	Plans a route, one at a time for the whole fleet: it takes some seconds of computing.
	[start position or [], class name] call NIC_FLEET_fnc_plan   (scheduled)
*/
params ["_from", "_class"];
private _mine = false;
waitUntil {
	sleep (0.2 + random 0.3);
	isNil {if !(missionNamespace getVariable ["NIC_FLEET_planning", false]) then {NIC_FLEET_planning = true; _mine = true;};};
	_mine
};
private _route = [_from, _class] call NIC_PATROL_fnc_route;
NIC_FLEET_planning = false;
_route
