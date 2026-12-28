/*
	NIC HAFM Fleet Patch - deck guns: look for a target, every 2 s.
	1. What the ship knows itself: spotted (knowsAbout >= 1.5) by the crew, a friendly group within 3 km or a friendly drone within 8 km,
	   up to NIC_HAFM_gunRange with a free line of fire.
	2. What drones report (ship variable NIC_HAFM_reports, hashmap: hashValue of the object -> [object, first seen, last seen, position ASL]),
	   up to NIC_HAFM_gunRangeIndirect, over hills as well (fn_gunPlan). Reaction time 90 s at difficulty 0, 10 s at 7.
	Order: whoever fires at the ship, then soft vehicles, static weapons and infantry, tanks last (shells hardly hurt them), nearest first.
	Tanks only if there is no cruise missile for them (fn_tankMissile).
*/
params ["_ship"];
if (!alive _ship) exitWith {};
[NIC_HAFM_fnc_gunScan, [_ship], 2] call CBA_fnc_waitAndExecute;
(_ship getVariable "NIC_HAFM_gun") params ["_path", "_weapon", "", "", "", "_charge", "", "_hits", "", "_v0"];
private _gunner = _ship turretUnit _path;
if (isNull _gunner || {!alive _gunner} || {!local _gunner} || {isPlayer _gunner}) exitWith {};

// a warship's crew has radar and good optics: they spot well, whatever their skill is
{
	if (local _x && {!isPlayer _x} && {!(_x getVariable ["NIC_HAFM_spotter", false])}) then {
		_x setVariable ["NIC_HAFM_spotter", true];
		_x setSkill ["spotDistance", 1];
		_x setSkill ["spotTime", 1];
	};
} forEach crew _ship;

private _grp = group _gunner;
private _side = side _grp;
if (_side in [sideUnknown, civilian, sideEmpty, sideLogic]) exitWith {};
if (_ship getVariable ["NIC_HAFM_selfDefense", false]) exitWith {};		// on the way to the tanker: the deck gun stays silent, the ship must not slow down
[_ship, _side] call NIC_HAFM_fnc_decide;
if (NIC_HAFM_gunRange <= 0 || {_ship getVariable ["NIC_HAFM_gunBusy", false]}) exitWith {};
if ((_hits findIf {(_ship getHit _x) > 0.8}) >= 0) exitWith {};		// gun shot up

private _ignore = _ship getVariable ["NIC_HAFM_gunIgnore", createHashMap];
private _known = (_ship nearEntities [["CAManBase", "LandVehicle", "Ship"], NIC_HAFM_gunRange]) select {
	_x != _ship && {_side getFriend (side group ((crew _x) param [0, objNull])) < 0.6} && {time >= (_ignore getOrDefault [hashValue _x, 0])}
};
if (_known isNotEqualTo []) then {
	private _spotters = [_ship, _grp] call NIC_HAFM_fnc_spotters;
	_known = _known select {
		private _u = _x;
		(_spotters findIf {_x knowsAbout _u >= 1.5}) >= 0 && {[_ship, _u, _side, NIC_HAFM_gunRange] call NIC_HAFM_fnc_gunValid}
	};
};
private _reaction = [90, 10] call NIC_HAFM_fnc_gunLevel;
private _reported = [];
{
	_y params ["_obj", "_first", "_seen"];
	if (
		time - _seen < 15 && {time - _first >= _reaction} && {time >= (_ignore getOrDefault [_x, 0])}
		&& {[_ship, _obj, _side, NIC_HAFM_gunRangeIndirect] call NIC_HAFM_fnc_gunValid}
	) then {_reported pushBack _obj};
} forEach (_ship getVariable ["NIC_HAFM_reports", createHashMap]);

private _attackers = _ship getVariable ["NIC_HAFM_attackers", createHashMap];
private _list = [];
{
	private _score = (_ship distance2D _x) * (switch (true) do {
		case (count (_attackers getOrDefault [hashValue _x, []]) == 5): {0.3};		// has hit the ship, reported ones have 6 values
		case (_x isKindOf "Tank"): {2};
		case (_x isKindOf "CAManBase"): {1};
		case (_x isKindOf "StaticWeapon"): {0.7};
		default {0.5};
	});
	_list pushBack [_score, _forEachIndex, _x];
} forEach ((_known + (_reported - _known)) select {
	!([_ship, _x] call NIC_HAFM_fnc_tankMissile) &&
	// limits per place (fn_place), not for those who hit the ship
	{count (_attackers getOrDefault [hashValue _x, []]) == 5 || {([_ship, getPosASL _x] call NIC_HAFM_fnc_place) select 0}}
});
if (_list isEqualTo []) exitWith {};
_list sort true;

private _target = objNull;
private _blocked = objNull;
private _direct = true;
private _speed = _v0 * _charge;
private _high = false;
private _tof = 0;
{
	if (_forEachIndex > 3) exitWith {};
	private _t = _x select 2;
	private _los = if (_ship distance2D _t <= NIC_HAFM_gunRange) then {[_ship, _t] call NIC_HAFM_fnc_gunLos} else {2};
	if (_los == 0) exitWith {_target = _t};
	if (_los == 1 || {_t in _reported}) then {
		([_ship, getPosASL _t] call NIC_HAFM_fnc_gunPlan) params ["_state", "_pv", "_ph", "_ptof"];
		// a fast vehicle is gone before a shell with a long flight arrives
		if (_state == 0 && {_ptof < 20 || {vectorMagnitude velocity _t < 5}}) exitWith {
			_target = _t;
			_direct = false;
			_speed = _pv;
			_high = _ph;
			_tof = _ptof;
		};
		if (_state == 1 && {isNull _blocked}) then {_blocked = _t};
	};
	if (!isNull _target) exitWith {};
} forEach _list;
if (isNull _target && {!isNull _blocked}) then {		// the ship has to turn first
	_target = _blocked;
	_direct = !(_target in _reported);
};
if (isNull _target) exitWith {};

// first shots miss: a fixed aiming error, which the gunners have to find out by watching their impacts. Kept for targets close by
private _dist = _ship distance2D _target;
private _st = createHashMapFromArray [["target", _target], ["corr", [0, 0, 0]], ["adjust", [0, 0, 0]], ["nextShot", time + 1], ["alignedAt", time], ["steady", -1],
	["nextCheck", 0], ["nextPlan", 0], ["los", 0], ["turnSince", -1], ["losAt", time], ["shots", 0], ["noise", [0, 0, 0]], ["shot", []],
	["direct", _direct], ["v", _speed], ["high", _high], ["reported", _target in _reported], ["maxShots", [25, 12] select (_target isKindOf "CAManBase" || {_target isKindOf "Tank"})]];
private _last = _ship getVariable ["NIC_HAFM_gunLast", []];
if (_last isNotEqualTo [] && {(_last select 0) distance2D _target < 150} && {time - (_last select 3) < 90}) then {
	_st set ["error", _last select 1];
	_st set ["adjust", _last select 2];
} else {
	private _r = _dist * ([0.05, 0.015] call NIC_HAFM_fnc_gunLevel) * (0.6 + random 0.8);
	private _a = random 360;
	_st set ["error", [_r * sin _a, _r * cos _a, 0]];
};
_ship setVariable ["NIC_HAFM_gunState", _st];
_ship setVariable ["NIC_HAFM_gunBusy", true];
_gunner doTarget objNull;
_gunner doWatch objNull;
[_ship, "TARGET", format ["deck gun, %1 fire at %2, %3 m%4 (difficulty %5, first error %6 m)", ["indirect", "direct"] select _direct,
	getText (configOf _target >> "displayName"), round _dist, ["", format [", flight %1 s", round _tof]] select (!_direct), NIC_HAFM_gunDifficulty toFixed 0,
	round vectorMagnitude ((_st get "error") vectorAdd (_st get "adjust"))], true] call NIC_HAFM_fnc_gunLog;
[NIC_HAFM_fnc_gunAim, 0, [_ship, _st]] call CBA_fnc_addPerFrameHandler;
