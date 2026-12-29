/*
	Takes a ship out of the fleet, sunk or deleted.
	[ship, delete it] call NIC_FLEET_fnc_removeShip
	Its drones look for another ship: they fly there, land and belong to it from now on. Without another ship they are removed.
*/
params ["_ship", ["_delete", false]];
private _id = _ship getVariable ["NIC_FLEET_id", 0];
NIC_FLEET_ships = NIC_FLEET_ships - [_ship];
if (_delete) then {
	NIC_FLEET_stats set [4, ((NIC_FLEET_stats select 4) - 1) max 0];		// taken away, does not count
	if (NIC_FLEET_ships isEqualTo [] && {!(missionNamespace getVariable ["NIC_FLEET_arriving", false])}) then {["NIC_FLEET_gone", []] call CBA_fnc_localEvent;};
} else {
	NIC_FLEET_stats set [3, (NIC_FLEET_stats select 3) + 1];
	private _left = count NIC_FLEET_ships;
	if (_left > 0 || {missionNamespace getVariable ["NIC_FLEET_arriving", false]}) then {
		["STR_NIC_FLEET_SUNK", [getText (configOf _ship >> "displayName"), _left]] remoteExec ["NIC_FLEET_fnc_radio", 0];
	} else {
		["VICTORY", format ["the whole fleet is destroyed, %1 ships", NIC_FLEET_stats select 3]] call NIC_PATROL_fnc_log;
		[NIC_FLEET_stats select 3] remoteExec ["NIC_FLEET_fnc_victory", 0];
		["NIC_FLEET_destroyed", []] call CBA_fnc_localEvent;		// for the mission
	};
};
{
	private _drone = _x;
	private _ships = NIC_FLEET_ships select {alive _x};
	private _patrol = _ships select {(_x getVariable ["NIC_SERVICE_state", ""]) == "" && {(_x getVariable ["NIC_FLEET_role", ""]) == ""}};		// not one on its way to the tanker
	_ships = _ships select {(_x getVariable ["NIC_FLEET_role", ""]) != "tanker"};
	private _homes = ([_patrol, _ships] select (_patrol isEqualTo [])) apply {[_x distance2D _drone, _x getVariable ["NIC_FLEET_id", 0], _x]};
	if (_homes isEqualTo [] || {_delete} || {!alive _drone}) then {
		[_drone, false] call NIC_DRONE_fnc_remove;
	} else {
		_homes sort true;
		private _new = (_homes select 0) select 2;
		_drone setVariable ["NIC_DRONE_home", _new];
		_drone setVariable ["NIC_DRONE_state", "return"];
		_drone setVariable ["NIC_DRONE_overLand", false];
		_drone setVariable ["NIC_DRONE_roam", false]; _drone setVariable ["NIC_DRONE_search", []];
		_drone setVariable ["NIC_DRONE_goalTime", -100];
		_new setVariable ["NIC_DRONE_list", (_new getVariable ["NIC_DRONE_list", []]) + [_drone]];
		["ORPHAN", format ["D%1 lost its ship %2 and flies to ship %3, %4 m", _drone getVariable ["NIC_DRONE_id", 0], _id, _new getVariable ["NIC_FLEET_id", 0], round (_drone distance2D _new)], true] call NIC_DRONE_fnc_log;
	};
} forEach +(_ship getVariable ["NIC_DRONE_list", []]);
_ship setVariable ["NIC_DRONE_list", []];
_ship setVariable ["NIC_PATROL_auto", false];
_ship setVariable ["NIC_PATROL_on", false];
_ship setVariable ["NIC_HAFM_reports", createHashMap];
	_ship setVariable ["NIC_DRONE_ownReports", createHashMap];

{deleteMarkerLocal format ["NIC_DRONE_contact%1", _x select 7];} forEach (_ship getVariable ["NIC_DRONE_contacts", []]);
{deleteMarkerLocal _x;} forEach ((_ship getVariable ["NIC_PATROL_markers", []]) + [format ["NIC_FLEET_ship%1", _id], format ["NIC_FLEET_trail%1", _id]]);
if (!_delete) exitWith {};
private _groups = [];
{
	private _boat = _x;
	{_groups pushBackUnique group _x; _boat deleteVehicleCrew _x;} forEach (crew _boat select {!isPlayer _x});
} forEach (attachedObjects _ship + [_ship]);
{deleteVehicle _x;} forEach attachedObjects _ship;
deleteVehicle _ship;
{if (units _x isEqualTo []) then {deleteGroup _x;};} forEach _groups;
