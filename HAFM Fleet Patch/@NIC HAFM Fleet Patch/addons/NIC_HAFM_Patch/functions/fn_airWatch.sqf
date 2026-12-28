/*
	NIC HAFM Fleet Patch - surprise guests, at least once per second where the ship is local:
	1. Jumpers: the ship's radar sees enemies in free fall up to 1500 m away and under a parachute up to 2500 m, if no hill is in between.
	   Ship variable NIC_HAFM_jumpers: hashValue -> [soldier, first seen, last seen]. The CIWS uses it (fn_ciwsInfantry.sqf).
	2. Diver alarm: one of them comes down in the water within 500 m of the ship -> it gets under way for 5 minutes, so that nobody can
	   fix a charge to the hull. Ship variable NIC_HAFM_diverAlarm = until when, read by the helmsman of the mod NIC HAFM Fleet.
	3. Explosive charges at the hull (fn_charges.sqf).
*/
params ["_ship"];
if (!alive _ship) exitWith {};
[NIC_HAFM_fnc_airWatch, [_ship], ([] call NIC_HAFM_fnc_ciwsReact) min 1] call CBA_fnc_waitAndExecute;
if (!local _ship) exitWith {};
[_ship] call NIC_HAFM_fnc_charges;

private _cmd = effectiveCommander _ship;
private _side = side group _cmd;
if (!alive _cmd || {_side in [sideUnknown, civilian, sideEmpty, sideLogic]}) exitWith {};
private _list = _ship getVariable ["NIC_HAFM_jumpers", createHashMap];
private _eye = getPosASL _ship vectorAdd [0, 0, 20];
private _air = (_ship nearEntities [["CAManBase"], 1500]) select {
	private _p = getPosASL _x;
	(velocity _x) select 2 < -10 && {(_p select 2) - ((getTerrainHeightASL _p) max 0) > 15}
};
{
	private _p = getPosASL _x;
	if ((_p select 2) - ((getTerrainHeightASL _p) max 0) > 3) then {_air append crew _x};
} forEach (_ship nearEntities [["ParachuteBase"], 2500]);
{
	if (alive _x && {!captive _x} && {_side getFriend (side group _x) < 0.6} && {!terrainIntersectASL [_eye, (getPosASL _x) vectorAdd [0, 0, 1]]}) then {
		private _old = _list getOrDefault [hashValue _x, []];
		if (_old isEqualTo []) then {
			_list set [hashValue _x, [_x, time, time]];
			[_ship, "JUMPER", format ["%1 at %2 m, %3 m high, %4", typeOf _x, round (_ship distance2D _x), round ((getPosASL _x) select 2),
				["free fall", "parachute"] select (!isNull objectParent _x)], true] call NIC_HAFM_fnc_gunLog;
		} else {_old set [2, time]};
	};
} forEach _air;

{
	_y params ["_unit", "", "_last"];
	if (_last < time) then {
		if (alive _unit && {isNull objectParent _unit} && {([_unit] call NIC_HAFM_fnc_depth) select 1 || {([_unit] call NIC_HAFM_fnc_depth) select 0 > 0}}) then {
			_list deleteAt _x;
			if (_ship distance2D _unit < 500) then {
				[_ship, format ["%1 came down in the water at %2 m", typeOf _unit, round (_ship distance2D _unit)]] call NIC_HAFM_fnc_diverAlarm;
			};
		} else {
			if (!alive _unit || {time - _last > 10}) then {_list deleteAt _x};
		};
	};
} forEach +_list;
_ship setVariable ["NIC_HAFM_jumpers", _list];
