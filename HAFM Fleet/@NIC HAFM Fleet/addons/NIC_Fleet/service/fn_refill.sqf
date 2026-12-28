/*
	End of the service: ammunition, fuel, drones, repair up to 80 % (CB90 100 %).
	[ship] call NIC_SERVICE_fnc_refill
*/
params ["_ship"];
(_ship getVariable ["NIC_SERVICE_full", [[], []]]) params ["_mags", "_vars"];

// only the turrets where something is missing: changing magazines makes a gun load again
private _now = (magazinesAllTurrets _ship) apply {_x select [0, 3]};
private _paths = [];
{_paths pushBackUnique (_x select 1);} forEach _mags;
{
	private _path = _x;
	private _want = _mags select {(_x select 1) isEqualTo _path};
	private _have = _now select {(_x select 1) isEqualTo _path};
	private _sorted = [_want, _have] apply {private _l = _x apply {[_x select 0, _x select 2]}; _l sort true; _l};
	if ((_sorted select 0) isNotEqualTo (_sorted select 1)) then {
		{
			private _mag = _x;
			while {_mag in (_ship magazinesTurret _path)} do {_ship removeMagazineTurret [_mag, _path];};
		} forEach ((_want + _have) apply {_x select 0});
		{_ship addMagazineTurret [_x select 0, _path, _x select 2];} forEach _want;
	};
} forEach _paths;
{_ship setVariable [_x select 0, if ((_x select 1) isEqualType []) then {+(_x select 1)} else {_x select 1}, true];} forEach _vars;
{_ship setVariable [_x, NIC_HAFM_ciwsSpares, true];} forEach (allVariables _ship select {(toLower _x) find "nic_hafm_ciwsspare_" == 0});

_ship setFuel 1;
_ship setDamage [(damage _ship) min ([0.2, 0] select (_ship isKindOf "HAFM_CB90")), false];

// drones which are still out there belong to the ship
([_ship] call NIC_DRONE_fnc_equip) params ["_stock"];
_ship setVariable ["NIC_DRONE_stock", (_stock - count (_ship getVariable ["NIC_DRONE_list", []])) max (_ship getVariable ["NIC_DRONE_stock", 0])];
_ship setVariable ["NIC_DRONE_emptyTold", false];
