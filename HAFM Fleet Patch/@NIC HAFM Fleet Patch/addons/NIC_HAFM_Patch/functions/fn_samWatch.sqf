/*
	NIC HAFM Fleet Patch - SAMs against helicopters and planes which Arma's AI ignores, every 2 s per ship.
	The AI never fires at aircraft whose config says threat[] = {0, 0, 0}, e.g. the unarmed Hummingbird (measured 27.12.2026: known for 40 s,
	no shot. An unarmed Huron or a Pawnee: two missiles after 7 s). Here the gunner gets the order to fire, one missile at a time per target.
	Reaction 30 s at difficulty 0, 5 s at 7, pause after a missile 20 ... 4 s. Armed aircraft come first, they are left to Arma's AI.
	Small drones are no targets. Launchers from longest to shortest range, the next one if one does not fire within 12 s.
*/
params ["_ship"];
if (!alive _ship) exitWith {};
[NIC_HAFM_fnc_samWatch, [_ship], 2] call CBA_fnc_waitAndExecute;

// launchers with missiles against aircraft: [range, turret, weapon]
private _launchers = _ship getVariable "NIC_HAFM_samLaunchers";
if (isNil "_launchers") then {
	_launchers = [];
	{
		private _path = _x;
		{
			private _cfg = configFile >> "CfgWeapons" >> _x;
			private _mag = (getArray (_cfg >> "magazines")) param [0, ""];
			private _ammo = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
			if (_ammo isKindOf ["MissileCore", configFile >> "CfgAmmo"] && {getNumber (configFile >> "CfgAmmo" >> _ammo >> "airLock") > 0}) then {
				_launchers pushBack [(getNumber (_cfg >> "maxRange")) min 8000, _path, _x];
			};
		} forEach (_ship weaponsTurret _path);
	} forEach allTurrets _ship;
	_launchers sort false;
	_ship setVariable ["NIC_HAFM_samLaunchers", _launchers];
	if (_launchers isNotEqualTo []) then {_ship addEventHandler ["Fired", {_this call NIC_HAFM_fnc_samFired}]};
	if (_launchers isNotEqualTo []) then {[_ship, "SAM", format ["launchers %1", _launchers]] call NIC_HAFM_fnc_gunLog};
};
if (_launchers isEqualTo []) exitWith {};
private _cmd = effectiveCommander _ship;
if (!alive _cmd || {!local _ship} || {isPlayer _cmd}) exitWith {};
private _grp = group _cmd;
private _side = side _grp;
if (_side in [sideUnknown, civilian, sideEmpty, sideLogic]) exitWith {};

// order still running?
(_ship getVariable ["NIC_HAFM_samOrder", []]) params [["_target", objNull], ["_gunner", objNull], ["_since", 0], ["_index", 0]];
private _seen = _ship getVariable ["NIC_HAFM_samSeen", createHashMap];		// hashValue -> [object, first seen, last seen, missile, free again from, launcher]
private _fnc_stop = {
	if (!isNull _gunner && {!isPlayer _gunner}) then {_gunner doTarget objNull; _gunner doWatch objNull};
	_ship setVariable ["NIC_HAFM_samOrder", []];
};
private _range = (_launchers select 0) select 0;
private _eye = getPosASL _ship vectorAdd [0, 0, 20];
private _enemies = (_ship nearEntities [["Helicopter", "Plane"], _range]) select {
	private _men = (crew _x) select {alive _x};
	_men isNotEqualTo [] && {_side getFriend (side group (_men select 0)) < 0.6} && {!captive (_men select 0)} && {!isTouchingGround _x} && {!(_x isKindOf "ParachuteBase")}		// parachutes are "helicopters" for Arma, jumpers are a job for the CIWS
	&& {((boundingBoxReal _x) select 2) > 3.5} && {!terrainIntersectASL [_eye, aimPos _x]}
};
private _spotters = if (_enemies isEqualTo []) then {[]} else {[_ship, _grp] call NIC_HAFM_fnc_spotters};
_enemies = _enemies select {private _e = _x; (_spotters findIf {_x knowsAbout _e >= 1.5}) >= 0};
private _harmless = _enemies select {(selectMax getArray (configOf _x >> "threat")) <= 0};

{if (time - (_y select 2) > 60 || {!alive (_y select 0)}) then {_seen deleteAt _x}} forEach +_seen;
{
	private _old = _seen getOrDefault [hashValue _x, []];
	if (_old isEqualTo []) then {_seen set [hashValue _x, [_x, time, time, objNull, 0, 0]]} else {_old set [2, time]};
} forEach _harmless;
_ship setVariable ["NIC_HAFM_samSeen", _seen];

if (!isNull _target || {!isNull _gunner}) then {
	if (!(_target in _harmless) || {count _harmless < count _enemies}) exitWith {
		call _fnc_stop;
		_target = objNull;
		_gunner = objNull;
	};
	if (time - _since > 12) then {		// this launcher does not fire: the next one next time
		private _entry = _seen getOrDefault [hashValue _target, []];
		if (_entry isNotEqualTo []) then {_entry set [5, (_index + 1) % count _launchers]};
		[_ship, "SAM", format ["%1 did not fire at %2", (_launchers select _index) select 2, typeOf _target]] call NIC_HAFM_fnc_gunLog;
		call _fnc_stop;
		_gunner = objNull;
	};
};
if (!isNull _gunner || {_harmless isEqualTo []} || {count _harmless < count _enemies}) exitWith {};

private _reaction = [30, 5] call NIC_HAFM_fnc_gunLevel;
private _list = [];
{
	private _entry = _seen get hashValue _x;
	_entry params ["", "_first", "", "_missile", "_free", "_try"];
	if (time - _first >= _reaction && {!alive _missile} && {time >= _free}) then {_list pushBack [_ship distance _x, _try, _forEachIndex]};
} forEach _harmless;
if (_list isEqualTo []) exitWith {};
_list sort true;
(_list select 0) params ["_dist", "_try", "_i"];
_target = _harmless select _i;
private _pick = -1;
for "_n" from 0 to (count _launchers - 1) do {
	private _k = (_try + _n) % count _launchers;
	(_launchers select _k) params ["_max", "_path", "_weapon"];
	private _man = _ship turretUnit _path;
	if (_pick < 0 && {_dist < _max} && {alive _man} && {local _man} && {!isPlayer _man}
		&& {((magazinesAllTurrets _ship) findIf {(_x select 1) isEqualTo _path && {(_x select 2) > 0} && {(_x select 0) in (getArray (configFile >> "CfgWeapons" >> _weapon >> "magazines"))}}) >= 0}
	) then {_pick = _k};
};
if (_pick < 0) exitWith {};
_gunner = _ship turretUnit ((_launchers select _pick) select 1);
_ship setVariable ["NIC_HAFM_samOrder", [_target, _gunner, time, _pick]];
[_ship, "SAM", format ["%1 ordered at %2, %3 m", (_launchers select _pick) select 2, typeOf _target, round _dist], true] call NIC_HAFM_fnc_gunLog;
(group _gunner) reveal [_target, 4];
_ship selectWeaponTurret [(_launchers select _pick) select 2, (_launchers select _pick) select 1];
_gunner doTarget _target;
_gunner doFire _target;
