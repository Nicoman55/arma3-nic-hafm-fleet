/*
	Takes a drone off the map.
	[drone, back into the stock] call NIC_DRONE_fnc_remove
*/
params ["_drone", ["_back", true]];
private _id = _drone getVariable ["NIC_DRONE_id", 0];
{deleteMarkerLocal format [_x, _id];} forEach ["NIC_DRONE_dot%1", "NIC_DRONE_line%1"];
private _home = _drone getVariable ["NIC_DRONE_home", objNull];
_home setVariable ["NIC_DRONE_list", (_home getVariable ["NIC_DRONE_list", []]) - [_drone]];
if (_back && {alive _home}) then {_home setVariable ["NIC_DRONE_stock", (_home getVariable ["NIC_DRONE_stock", 0]) + 1];};
private _group = group driver _drone;
{_drone deleteVehicleCrew _x;} forEach crew _drone;
deleteVehicle _drone;
if (!isNull _group) then {deleteGroup _group;};
