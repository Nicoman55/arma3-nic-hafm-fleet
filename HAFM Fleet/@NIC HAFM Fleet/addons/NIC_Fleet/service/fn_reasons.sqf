/*
	Why does this ship have to go to the tanker? Rules of Chris, 25.12.2026.
	[ship] call NIC_SERVICE_fnc_reasons
	Returns a list of texts, [] = no reason. Second call form: [ship, true] returns [shells, cruise missiles] left.
*/
params ["_ship", ["_count", false]];
(_ship getVariable ["NIC_SERVICE_full", [[], []]]) params ["_mags", "_vars"];

// rounds by kind: main gun, CIWS and machine cannons, SAMs
private _fnc_rounds = {
	private _sum = [0, 0, 0];
	{
		_x params ["_mag", "_path", "_rounds"];
		private _ammo = configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
		private _kind = switch (toLower getText (_ammo >> "simulation")) do {
			case "shotshell": {[1, 0] select (_path isEqualTo [0])};
			case "shotbullet": {[1, 0] select (_path isEqualTo [0])};
			// the long-range missiles sit in turret 1, only the Buyan has nothing but its Iglas
			case "shotmissile": {[-1, 2] select (getNumber (_ammo >> "airLock") > 0 && {_path isEqualTo [1] || {_ship isKindOf "HAFM_BUYAN"}})};
			default {-1};
		};
		if (_kind >= 0) then {_sum set [_kind, (_sum select _kind) + _rounds];};
	} forEach _this;
	_sum
};
private _now = ((magazinesAllTurrets _ship) apply {_x select [0, 3]}) call _fnc_rounds;
private _silo = (_ship getVariable ["Silo Status", [0]]) param [0, 0];
if (_count) exitWith {[_now select 0, _silo]};
if (_mags isEqualTo []) exitWith {[]};
private _full = _mags call _fnc_rounds;

private _list = [];
if (damage _ship > 0.5) then {_list pushBack format ["damage %1 %2", round (100 * damage _ship), "%"];};
if (fuel _ship < 0.25) then {_list pushBack format ["fuel %1 %2", round (100 * fuel _ship), "%"];};
if ((_full select 0) > 0 && {(_now select 0) < 1}) then {_list pushBack "main gun empty";};
if ((_full select 1) > 0 && {(_now select 1) < 1}) then {
	// the fleet patch counts the spares, a gun without the variable has not touched them yet
	private _names = allVariables _ship;
	private _spares = 0;
	{_spares = _spares + (_ship getVariable [_x, 0]);} forEach (_names select {(toLower _x) find "nic_hafm_ciwsspare_" == 0});
	private _reloading = (_names findIf {(toLower _x) find "nic_hafm_ciwsreload_" == 0 && {_ship getVariable [_x, false]}}) >= 0;
	if (_spares < 1 && {!_reloading}) then {_list pushBack "CIWS empty";};
};
if ((_full select 2) > 0 && {(_now select 2) < 1}) then {_list pushBack "SAMs empty";};
private _i = _vars findIf {(_x select 0) == "Silo Status"};
if (_i >= 0 && {(((_vars select _i) select 1) param [0, 0]) > 0} && {_silo < 1}) then {_list pushBack "cruise missiles empty";};
if ((_ship getVariable ["NIC_DRONE_stock", 1]) < 1 && {(_ship getVariable ["NIC_DRONE_list", []]) isEqualTo []}) then {_list pushBack "no drones left";};
_list
