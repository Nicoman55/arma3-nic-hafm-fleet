/*
	NIC HAFM Fleet Patch - ships with ordinary cannons (HSY-56A, Roussen): Arma's AI fires them, but the crew hardly ever spots anybody.
	Every 3 s: the nearest target reported by the ship's drones (reaction time like the deck guns) within 3000 m and in line of sight is
	shown to the gunners, with the order to fire. No CIWS on board, so swimmers are targets as well.
*/
params ["_ship"];
if (!alive _ship) exitWith {};
[NIC_HAFM_fnc_gunOrders, [_ship], 3] call CBA_fnc_waitAndExecute;
private _gunners = ((allTurrets _ship) select {(_ship weaponsTurret _x) isNotEqualTo []}) apply {_ship turretUnit _x};
_gunners = _gunners select {alive _x && {local _x} && {!isPlayer _x}};
if (_gunners isEqualTo []) exitWith {};
private _side = side group (_gunners select 0);
if (_side in [sideUnknown, civilian, sideEmpty, sideLogic]) exitWith {};
private _reaction = [90, 10] call NIC_HAFM_fnc_gunLevel;
private _eye = getPosASL _ship vectorAdd [0, 0, 12];
private _list = [];
{
	_y params ["_obj", "_first", "_seen"];
	if (time - _seen < 10 && {time - _first >= _reaction} && {alive _obj} && {!terrainIntersectASL [_eye, aimPos _obj]}) then {
		([_obj] call NIC_HAFM_fnc_depth) params ["_depth", "_swims"];
		private _ok = if (_swims) then {_depth < 0.8 && {_ship distance2D _obj < 1000}} else {[_ship, _obj, _side, 3000] call NIC_HAFM_fnc_gunValid};
		if (_ok) then {_list pushBack [_ship distance2D _obj, _x, _obj]};
	};
} forEach (_ship getVariable ["NIC_HAFM_reports", createHashMap]);
private _boat = _ship isKindOf "HAFM_GunBoat";
if (_boat && {_list isEqualTo []}) then {
	// nothing from the drones: what the gunners see themselves, after the same reaction time
	private _own = ((_gunners select 0) targets [true, 3000]) select {
		alive _x && {!terrainIntersectASL [_eye, aimPos _x]} && {
			([_x] call NIC_HAFM_fnc_depth) params ["_depth", "_swims"];
			if (_swims) then {_depth < 0.8 && {_ship distance2D _x < 1000}} else {[_ship, _x, _side, 3000] call NIC_HAFM_fnc_gunValid}
		}
	};
	(_ship getVariable ["NIC_HAFM_ownSeen", [objNull, 0]]) params ["_seenObj", "_since"];
	if !(_seenObj in _own) then {
		_own = _own apply {[_ship distance2D _x, 0, _x]};
		_seenObj = objNull;
		if (_own isNotEqualTo []) then {
			private _best = 0;
			{if ((_x select 0) < ((_own select _best) select 0)) then {_best = _forEachIndex}} forEach _own;
			_seenObj = (_own select _best) select 2;
		};
		_since = time;
		_ship setVariable ["NIC_HAFM_ownSeen", [_seenObj, _since]];
	};
	if (!isNull _seenObj && {time - _since >= _reaction}) then {_list pushBack [_ship distance2D _seenObj, 0, _seenObj]};
};
if (_ship getVariable ["NIC_HAFM_selfDefense", false]) then {_list = _list select {[_ship, _x select 2] call NIC_HAFM_fnc_hitBy}};
private _old = _ship getVariable ["NIC_HAFM_gunOrder", objNull];
if (_list isEqualTo []) exitWith {
	if (!isNull _old) then {
		{_x doTarget objNull} forEach _gunners;
		_ship setVariable ["NIC_HAFM_gunOrder", objNull];
	};
};
_list sort true;
(_list select 0) params ["_dist", "", "_target"];
if (_target != _old) then {
	_ship setVariable ["NIC_HAFM_gunOrder", _target];
	[_ship, "ORDER", format ["gunners take %1 at %2 m", typeOf _target, round _dist], true] call NIC_HAFM_fnc_gunLog;
};
// the turrets of the HSY-56A need help: fn_boatGuns.sqf
if (_boat) exitWith {
	if !(_ship getVariable ["NIC_HAFM_boatGunsOn", false]) then {
		_ship setVariable ["NIC_HAFM_boatGunsOn", true];
		[_ship] call NIC_HAFM_fnc_boatGuns;
	};
};
{
	_x reveal [_target, 4];
	_x doTarget _target;
	_x doFire _target;
} forEach _gunners;
