/*
	NIC HAFM Fleet Patch - anti-missile radar of HAFM ships (own version of HAFM_fnc_ShipAntiMissileRadar)

	Called by HAFM as per-frame handler every 0.5 s: [[ship, radar range], handler id].
	Keeps HAFM's ship variables in the same format, so HAFM's GUI, CIWS and RIM scripts work unchanged:
		"Ship Anti-Missile Radar Targets"        [[missile, selected in GUI], ...]
		"Ship Anti-Missile Radar Target Details" [[distance, speed, relative direction], ...]

	Difference to HAFM: missiles launched by this ship, or by the ship's own side or a friendly side, are not tracked.
	Side of a missile: side of its shooter. HAFM's cruise missiles are created by script and have no shooter;
	for them the nearest ship within 300 m when first seen counts as the launcher (its side is used, and the
	launcher itself always ignores the missile, even if its side is unknown, e.g. a ship with only HAFM's CIWS agents).
	Side and launcher are stored on the missile, so they are worked out only once per missile.
*/

params ["_args", "_pfID"];
_args params ["_ship", "_range"];

if (!alive _ship) exitWith {[_pfID] call CBA_fnc_removePerFrameHandler};

private _targets = _ship getVariable ["Ship Anti-Missile Radar Targets", []];
private _details = _ship getVariable ["Ship Anti-Missile Radar Target Details", []];
private _shipSide = side group effectiveCommander _ship;

// returns [side, launcher]
private _fnc_missileOrigin = {
	params ["_missile"];
	private _origin = _missile getVariable "NIC_HAFM_origin";
	if (!isNil "_origin") exitWith {_origin};
	(getShotParents _missile) params [["_shooter", objNull], ["_instigator", objNull]];
	private _mSide = sideUnknown;
	private _launcher = _shooter;
	if (!isNull _instigator) then {
		_mSide = side group _instigator;
	} else {
		if (!isNull _shooter) then {
			_mSide = side group effectiveCommander _shooter;
		} else {
			private _ships = (_missile nearEntities ["Ship", 300]) select {alive _x};
			if (_ships isNotEqualTo []) then {
				_ships = _ships apply {[_x distance _missile, _x]};
				_ships sort true;
				_launcher = (_ships select 0) select 1;
				_mSide = side group effectiveCommander _launcher;
			};
		};
	};
	_origin = [_mSide, _launcher];
	_missile setVariable ["NIC_HAFM_origin", _origin];
	_origin
};

private _isOwn = {
	params ["_mSide", "_launcher"];
	if (_launcher isEqualTo _ship) exitWith {true};
	if (_mSide in [sideUnknown, civilian, sideEmpty] || {_shipSide in [sideUnknown, civilian, sideEmpty]}) exitWith {false};
	_mSide == _shipSide || {_shipSide getFriend _mSide >= 0.6}
};

private _hostile = (_ship nearObjects ["MissileCore", _range]) select {
	!(_x isKindOf "DEVAS_RIM162_ESSM") && {!(_x isKindOf "HAFM_RIM162_ESSM")} && {!(([_x] call _fnc_missileOrigin) call _isOwn)}
};

// drop entries that are gone, out of range or no longer hostile
{
	_x params ["_missile"];
	if (!isNull _missile && {!alive _missile || {_missile distance2D _ship > _range} || {!(_missile in _hostile)}}) then {
		_targets set [_forEachIndex, [objNull, false]];
		_details set [_forEachIndex, [0, 0, 0]];
	};
} forEach _targets;

{
	private _missile = _x;
	private _dist = round (_missile distance2D _ship);
	private _toShip = round (_missile getRelDir _ship);
	private _info = [_dist, round speed _missile, _toShip];
	private _index = _targets findIf {(_x select 0) isEqualTo _missile};

	if (_index >= 0) then {
		_details set [_index, _info];
	} else {
		_index = _targets findIf {isNull (_x select 0)};
		if (_index >= 0) then {
			_targets set [_index, [_missile, false]];
			_details set [_index, _info];

			if (_dist > 100) then {
				[_ship, format ["Missile Alert! Bearing %1°, distance %2 meters.", round (_ship getRelDir _missile), _dist]] remoteExecCall ["vehicleChat", crew _ship];
				private _cmd = commander _ship;
				if (!isNull _cmd && {!([_cmd] call HAFM_fnc_IsPlayer)}) then {
					_cmd setBehaviour "COMBAT";
					if (combatMode group _ship in ["GREEN", "WHITE"]) then {_cmd setCombatMode "YELLOW"};
				};
			};

			// HAFM auto defence: missile 1.3 - 3.2 km away and flying towards the ship -> launch interceptor(s)
			if (!(_ship getVariable ["Ship Auto-Defence Fire", false]) && {(_ship getVariable ["Ship Auto-Defence Setting", 0]) != 0}
				&& {_dist >= 1300} && {_dist <= 3200} && {_toShip >= 300 || {_toShip <= 60}}) then {
				if (!(_ship getVariable ["Ship Missile Alarm", false])) then {
					_ship setVariable ["Ship Missile Alarm", true, true];
					playSound3D ["HAFM_Navy_Core\sound\missile_alert.ogg", _ship, false, getPosASL _ship, 5, 1, 300];
					[{(_this select 0) setVariable ["Ship Missile Alarm", false, true]}, [_ship], 7.5] call CBA_fnc_waitAndExecute;
				};
				_ship setVariable ["Ship Anti-Missile Selected Target ID", _index, true];
				_ship setVariable ["Ship Auto-Defence Fire", true, true];
				{_targets set [_forEachIndex, [_x select 0, false]]} forEach _targets;
				_targets set [_index, [_missile, true]];
				[{["HAFM_ShipRIMFire", [_this select 0]] call CBA_fnc_serverEvent}, [_ship], 1.5] call CBA_fnc_waitAndExecute;
				if (_dist <= 1600) then {
					[{["HAFM_ShipRIMFire", [_this select 0]] call CBA_fnc_serverEvent}, [_ship], random [2, 2.3, 2.6]] call CBA_fnc_waitAndExecute;
				};
			};
		};
	};
} forEach _hostile;

_ship setVariable ["Ship Anti-Missile Radar Targets", _targets, true];
_ship setVariable ["Ship Anti-Missile Radar Target Details", _details, true];
