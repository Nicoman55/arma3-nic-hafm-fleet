/*
	NIC HAFM Fleet Patch - CIWS rounds burst on the water close to a swimmer (Arma's bullets just disappear in the water).
	Called by the Fired event of the ship for every round fired at a swimmer (fn_ciwsInfantry.sqf), where the round is local. A round which
	touches the water within 8 m of him explodes there, at most 10 per second and gun, that is enough and keeps the network calm.
	One handler for all rounds, removes itself.
	Parameters: round, swimmer, ship, gunner
*/
params ["_round", "_target", "_ship", "_gunner"];
if (isNil "NIC_HAFM_waterRounds") then {NIC_HAFM_waterRounds = []};
NIC_HAFM_waterRounds pushBack [_round, getPosASL _round, velocity _round, _target, _ship, _gunner, time];
if (!isNil "NIC_HAFM_waterEH") exitWith {};
NIC_HAFM_waterEH = addMissionEventHandler ["EachFrame", {
	private _keep = [];
	{
		_x params ["_round", "_last", "_vel", "_target", "_ship", "_gunner", "_start"];
		private _hit = [];
		private _gone = isNull _round;
		private _now = if (_gone) then {_last vectorAdd (_vel vectorMultiply 0.1)} else {getPosASL _round};
		if ((_last select 2) > 0 && {(_now select 2) <= 0}) then {
			// where it went through the surface
			private _part = (_last select 2) / ((_last select 2) - (_now select 2));
			_hit = _last vectorAdd ((_now vectorDiff _last) vectorMultiply _part);
		};
		if (_hit isEqualTo []) then {
			if (!_gone && {time - _start < 6}) then {
				_x set [1, _now];
				_x set [2, velocity _round];
				_keep pushBack _x;
			};
		} else {
			private _key = format ["NIC_HAFM_waterNext_%1", _ship unitTurret _gunner];
			if (alive _target && {_hit distance2D _target < 8} && {time >= (_ship getVariable [_key, 0])}) then {
				_ship setVariable [_key, time + 0.1];
				if (!_gone) then {deleteVehicle _round};
				private _blast = createVehicle ["NIC_HAFM_waterBlast", [_hit select 0, _hit select 1, 0], [], 0, "CAN_COLLIDE"];
				_blast setPosASL [_hit select 0, _hit select 1, 0.15];
				if (isServer) then {_blast setShotParents [_ship, _gunner]} else {[_blast, [_ship, _gunner]] remoteExecCall ["setShotParents", 2]};
			};
		};
	} forEach NIC_HAFM_waterRounds;
	NIC_HAFM_waterRounds = _keep;
	if (_keep isEqualTo []) then {
		removeMissionEventHandler ["EachFrame", _thisEventHandler];
		NIC_HAFM_waterEH = nil;
	};
}];
