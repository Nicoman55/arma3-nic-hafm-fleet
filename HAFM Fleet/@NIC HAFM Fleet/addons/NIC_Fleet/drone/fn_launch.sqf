/*
	Launches one drone from the ship.
	[ship, first position or []] call NIC_DRONE_fnc_launch
*/
params ["_ship", "_goal"];
private _stock = (_ship getVariable ["NIC_DRONE_stock", 0]) - 1;
_ship setVariable ["NIC_DRONE_stock", _stock];

private _pos = getPosASL _ship;
private _drone = createVehicle ["O_UAV_01_F", [_pos select 0, _pos select 1, 100], [], 0, "FLY"];
_drone disableCollisionWith _ship;
_drone setPosASL [_pos select 0, _pos select 1, 70];
_drone setDir getDir _ship;
_drone setVelocity velocity _ship;
createVehicleCrew _drone;
private _group = group driver _drone;
if (side _group != east) then {
	_group = createGroup [east, true];
	(crew _drone) joinSilent _group;
};
[_drone, _group] call NIC_FLEET_fnc_keepLocal;
_group setBehaviour "CARELESS";
_group setCombatMode "BLUE";
// no player can take it over with a UAV terminal, also not on the drone's side (every machine, also players who join later)
[_drone, {if (hasInterface) then {player disableUAVConnectability [_this, true]}}] remoteExec ["call", 0, _drone];

NIC_DRONE_number = NIC_DRONE_number + 1;
_drone setVariable ["NIC_DRONE_id", NIC_DRONE_number, true];		// public: the drone warner of the players looks for it
_drone setVariable ["NIC_DRONE_home", _ship];
_drone setVariable ["NIC_DRONE_state", "patrol"];
private _scouts = {(_x getVariable ["NIC_DRONE_ahead", false]) && {(_x getVariable ["NIC_DRONE_state", ""]) != "return"}} count (_ship getVariable ["NIC_DRONE_list", []]);
private _others = {!(_x getVariable ["NIC_DRONE_ahead", false]) && {(_x getVariable ["NIC_DRONE_state", ""]) != "return"}} count (_ship getVariable ["NIC_DRONE_list", []]);
private _ahead = _scouts <= _others;
_drone setVariable ["NIC_DRONE_ahead", _ahead];
_drone addEventHandler ["Killed", {
	params ["_unit", "_killer", "_instigator"];
	["KILLED", format ["D%1 by %2 (%3), battery %4 %5, height %6 m", _unit getVariable ["NIC_DRONE_id", 0], typeOf _killer, name _instigator,
		round (100 * fuel _unit), "%", (getPosASL _unit select 2) toFixed 0]] call NIC_DRONE_fnc_log;
}];
_drone setVariable ["NIC_DRONE_start", time];
_drone setVariable ["NIC_DRONE_trail", []];
_drone setVariable ["NIC_DRONE_moved", [_pos, time]];
// a little apart, so that the drones of a ship do not collide
_drone setVariable ["NIC_DRONE_height", (_ship getVariable ["NIC_DRONE_height", 300]) + 8 * (NIC_DRONE_number % 6)];
_ship setVariable ["NIC_DRONE_list", (_ship getVariable ["NIC_DRONE_list", []]) + [_drone]];
if (_goal isEqualTo []) then {_goal = [_ship, NIC_DRONE_radius, objNull, _ahead] call NIC_DRONE_fnc_patrolPos;};
[_drone, _goal, _drone getVariable "NIC_DRONE_height"] call NIC_DRONE_fnc_flyTo;
["LAUNCH", format ["D%1%3 from ship %4, %2 left on board", NIC_DRONE_number, _stock, ["", " scouts ahead"] select _ahead, _ship getVariable ["NIC_FLEET_id", 0]], true] call NIC_DRONE_fnc_log;
_drone
