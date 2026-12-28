/*
	All living ships as simple data for the save game of a mission. Server only.
	[] call NIC_FLEET_fnc_saveFleet
	Returns an array of [class, position [x, y], direction, damage, damage of the parts, ship variables [[name, value]]]
	Role, supplies, route and pause of the tanker are saved as well.
	Not saved: shells in the guns (full after loading), the routes of the others and the contacts (new ones after loading), drones in the air (back on board).
*/
if (!isServer) exitWith {[]};
private _fnc_simple = {
	if (_this isEqualType []) exitWith {(_this findIf {!(_x call _fnc_simple)}) < 0};
	_this isEqualType 0 || {_this isEqualType ""} || {_this isEqualType true}
};
private _ships = NIC_FLEET_ships select {alive _x};
private _tanker = _ships select {(_x getVariable ["NIC_FLEET_role", ""]) == "tanker"};		// first, the guards look for it when they are loaded
(_tanker + (_ships - _tanker)) apply {
	private _ship = _x;
	private _vars = [["NIC_DRONE_stock", (_ship getVariable ["NIC_DRONE_stock", 0]) + ({alive _x} count (_ship getVariable ["NIC_DRONE_list", []]))]];
	private _names = ["Silo Status", "Anti-Ship Tube Status", "Torpedo Tube Status", "AI Harpoon", "AI Torpedo", "NIC_FLEET_role", "NIC_SERVICE_slot", "NIC_SERVICE_supplies", "NIC_SERVICE_back"];
	if (_ship in _tanker) then {
		_names pushBack "NIC_PATROL_pause";
		private _route = _ship getVariable ["NIC_PATROL_route", []];
		private _i = _ship getVariable ["NIC_PATROL_index", 0];
		_vars pushBack ["NIC_SERVICE_route", _route select [_i, count _route]];
	};
	_names append (allVariables _ship select {(toLower _x) find "nic_hafm_ciwsspare_" == 0});
	{
		private _value = _ship getVariable _x;
		if (!isNil "_value" && {_value call _fnc_simple}) then {_vars pushBack [_x, _value]};
	} forEach _names;
	private _parts = (getAllHitPointsDamage _ship) param [2, []];
	[typeOf _ship, (getPosWorld _ship) select [0, 2], round getDir _ship, damage _ship, _parts apply {(round (_x * 100)) / 100}, _vars]
}
