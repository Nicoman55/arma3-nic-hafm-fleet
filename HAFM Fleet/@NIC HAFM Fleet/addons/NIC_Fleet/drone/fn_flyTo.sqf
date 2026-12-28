/*
	Sends a drone to a position.
	[drone, position, height, speed mode] call NIC_DRONE_fnc_flyTo
*/
params ["_drone", "_pos", "_height", ["_speed", "NORMAL"]];
private _group = group driver _drone;
if (isNull _group) exitWith {};
for "_i" from (count waypoints _group - 1) to 0 step -1 do {deleteWaypoint [_group, _i];};
private _wp = _group addWaypoint [[_pos select 0, _pos select 1, 0], 0];
_wp setWaypointType "MOVE";
_wp setWaypointCompletionRadius 50;
_wp setWaypointSpeed _speed;
_group setCurrentWaypoint _wp;
_drone flyInHeight _height;
_drone setVariable ["NIC_DRONE_fly", _height];
_drone setVariable ["NIC_DRONE_goal", _pos];
_drone setVariable ["NIC_DRONE_goalTime", time];
