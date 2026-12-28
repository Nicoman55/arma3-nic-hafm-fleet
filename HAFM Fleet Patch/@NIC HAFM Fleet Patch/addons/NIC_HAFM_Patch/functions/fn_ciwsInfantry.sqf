/*
	NIC HAFM Fleet Patch - gun CIWS against infantry and light vehicles (called every frame by NIC's CIWS_Search while no missile is within reach)

	Targets: enemy soldiers on foot (alive and conscious, not captive) and crewed enemy light vehicles: cars, MRAPs, wheeled APCs,
	trucks, motorbikes, static weapons and boats with config armor below 500 (no tanks, tracked APCs, aircraft or warships).
	Enemy helicopters and planes in the air up to 2000 m, small drones (AR-2 and the like) up to 1000 m (Chris, 27.12.2026).
	Each target inside the CIWS arc, within NIC_HAFM_ciwsInfantryRange
	(CBA setting, default 2500 m, 0 = off), spotted (knowsAbout >= 1.5) by the ship's crew or by any friendly group within 3 km
	of the ship (drones, spotters, other ships), no friendly soldier within 8 m of him,
	and a free line of fire from the gun (no terrain, building or part of the own ship in between, checked every 0.5 s).
	Aim: lead for the target's movement plus drop of the round (flight simulated with the ammo's air friction).
	Fire: bursts of 1 s (one round per frame, like HAFM's anti-missile fire; hard limit 3 s), then at least 2 s pause (also when
	the target changes), at most 4 bursts per target,
	(8 bursts for vehicles), then that target is left alone for 30 s. A burst starts only when the barrel has been within 0.2 deg
	of the aim point for 0.3 s; during the burst the trigger is held only while the barrel is within 0.3 deg (checked every frame).
	Aim correction: the lock point is shifted by the barrel's remaining error; below 10 deg, only between bursts, by about 4 x the
	error per second (frame-rate independent, up to about 8.6 deg). Frozen during a burst (v0.19: the correction kept moving
	during bursts and the barrel swept over 100+ m at 1.5 km, probe run 13). Lead uses the target's motion relative to the ship (the rounds keep
	the ship's motion).
	Nearest valid target first. If the gun can only not reach a target because of the ship's position (arc, too close, own superstructure),
	the ship turns or sails away from it (fn_ciwsTurn.sqf).
	State per CIWS in a ship variable (hashmap), local to the machine that runs the CIWS.
	Aiming with lockCameraTo on the CIWS turret (the watch order did not follow the correction, probe run 9: 1.3 deg left), released
	(short temporary lock on the rest direction) as soon as there is no ground target or a missile comes.
	Debug (CBA setting NIC_HAFM_ciwsDebug): RPT lines "NIC_HAFM|CIWS|..." for target, line of fire, bursts, and a scan summary every 10 s,
	and a SPREAD line per burst: every 5th round's explosion point compared with the target's position at that moment
	(miss distance, size of the hit pattern, centre of the pattern short/long and left/right, largest aim error during the burst).
*/
params ["_ship", "_pos", "_turret", "_weapon", "_magazine", "_ammo", "_agent", "_covDefault", "_fnc_inArc"];

private _key = format ["NIC_HAFM_ciwsInf_%1", _pos];
private _range = missionNamespace getVariable ["NIC_HAFM_ciwsInfantryRange", 2500];
private _cmd = effectiveCommander _ship;
private _grp = group _cmd;
private _side = side _grp;
private _lockKey = format ["NIC_HAFM_ciwsLock_%1", _pos];
private _burstKey = format ["NIC_HAFM_ciwsBurst_%1", _turret];
private _fnc_rest = {
	private _restASL = AGLToASL (_ship getRelPos [100, _covDefault]);
	if (_ship getVariable [_lockKey, false]) then {
		_ship setVariable [_lockKey, false];
		_ship lockCameraTo [_restASL, _turret, true];											// temporary lock = release (a lock on objNull alone keeps the turret locked)
	};
	_agent doWatch (ASLToAGL _restASL);
};
private _debug = missionNamespace getVariable ["NIC_HAFM_ciwsDebug", false];
private _fnc_log = {
	if (_debug) then {diag_log text format ["NIC_HAFM|CIWS|t=%1|%2 (%3)|ciws %4|%5", round time, typeOf _ship, netId _ship, _pos, _this joinString "|"]};
};
private _fnc_name = {params ["_u"]; if (isNull _u) exitWith {"none"}; format ["%1 (%2) %3 m", typeOf _u, netId _u, round (_ship distance _u)]};

if (_range <= 0 || {isNull _grp} || {_side in [sideUnknown, civilian, sideEmpty, sideLogic]}) exitWith {
	if (_debug && {!isNil {_ship getVariable _key}}) then {[format ["off: range %1, crew group %2, side %3", _range, _grp, _side]] call _fnc_log};
	_ship setVariable [_key, nil];
	call _fnc_rest;
};

private _st = _ship getVariable _key;
if (isNil "_st") then {
	_st = createHashMapFromArray [["target", objNull], ["nextScan", 0], ["nextLos", 0], ["los", false], ["burstEnd", 0], ["pauseEnd", 0], ["bursts", 0], ["ignore", createHashMap], ["flight", [0, 0]], ["nextSummary", 0]];
	// gun geometry once: chamber point and barrel length (rays start in front of the muzzle, wherever the barrel points)
	private _tcfg = [_ship, _turret] call BIS_fnc_turretConfig;
	private _beg = getText (_tcfg >> "gunBeg");
	private _end = getText (_tcfg >> "gunEnd");
	private _barrel = (_ship selectionPosition [_beg, "Memory"]) distance (_ship selectionPosition [_end, "Memory"]);
	_st set ["chamber", _end];
	_st set ["muzzle", _beg];
	_st set ["rayStart", _barrel + 1.5];
	_st set ["v0", getNumber (configFile >> "CfgMagazines" >> _magazine >> "initSpeed")];
	_st set ["minElev", getNumber (_tcfg >> "minElev")];
	private _traverse = (getNumber (_tcfg >> "maxTurn") - getNumber (_tcfg >> "minTurn")) / 2;
	_st set ["traverse", [_traverse - 2, 180] select (_traverse >= 180)];		// 052D: only 90 deg to each side, HAFM's arc says 125
	// arcs of the other gun CIWS of this ship (no missile launchers)
	private _arcs = [];
	{
		_x params ["_t", "", "_cov"];
		private _w = (_ship weaponsTurret _t) param [0, ""];
		private _m = getArray (configFile >> "CfgWeapons" >> _w >> "magazines") param [0, ""];
		if (_forEachIndex != _pos && {!((getText (configFile >> "CfgMagazines" >> _m >> "ammo")) isKindOf ["M_Zephyr", configFile >> "CfgAmmo"])}) then {_arcs pushBack _cov};
	} forEach (_ship getVariable ["Ship CIWS", []]);
	_st set ["arcs", _arcs];
	_st set ["friction", getNumber (configFile >> "CfgAmmo" >> _ammo >> "airFriction")];
	_ship setVariable [_key, _st];
};
// debug: one Fired handler per ship samples every 5th round of a running burst (its explosion point goes into the burst record)
if (_debug && {!(_ship getVariable ["NIC_HAFM_ciwsFiredEH", false])}) then {
	_ship setVariable ["NIC_HAFM_ciwsFiredEH", true];
	_ship addEventHandler ["Fired", {
		params ["_veh", "", "", "", "", "", "_proj", "_gunner"];
		if (isNull _gunner) exitWith {};
		private _b = _veh getVariable [format ["NIC_HAFM_ciwsBurst_%1", _veh unitTurret _gunner], []];
		if (_b isEqualTo [] || {time > (_b select 8) + 0.1}) exitWith {};
		private _n = (_b select 6) + 1;
		_b set [6, _n];
		if (_n % 5 == 1) then {
			_proj setVariable ["NIC_HAFM_burst", _b];
			_proj addEventHandler ["Explode", {
				params ["_p"];
				private _b = _p getVariable ["NIC_HAFM_burst", []];
				if (_b isEqualTo []) exitWith {};
				private _t = _b select 1;
				(_b select 2) pushBack [getPosASL _p, if (alive _t || {!isNull _t}) then {getPosASL _t} else {[]}];
			}];
		};
	}];
};

// rounds fired at a swimmer burst on the water next to him (fn_waterBurst.sqf)
if !(_ship getVariable ["NIC_HAFM_waterFiredEH", false]) then {
	_ship setVariable ["NIC_HAFM_waterFiredEH", true];
	_ship addEventHandler ["Fired", {
		params ["_veh", "", "", "", "", "", "_round", "_gunner"];
		if (isNull _gunner || {!local _round}) exitWith {};
		(_veh getVariable [format ["NIC_HAFM_ciwsSwim_%1", _veh unitTurret _gunner], [objNull, 0]]) params ["_swimmer", "_until"];
		if (time < _until && {alive _swimmer}) then {[_round, _swimmer, _veh, _gunner] call NIC_HAFM_fnc_waterBurst};
	}];
};

private _chamber = _ship modelToWorldVisualWorld (_ship selectionPosition [_st get "chamber", "Memory"]);
// barrel direction from the gun's own memory points (weaponDirection returns nothing for HAFM's CIWS turrets: probe run 8 aim error always exactly 90 deg)
private _fnc_barrelDir = {_chamber vectorFromTo (_ship modelToWorldVisualWorld (_ship selectionPosition [_st get "muzzle", "Memory"]))};

// jumpers seen by the ship's radar (fn_airWatch.sqf): free fall or under a parachute
private _fnc_jumper = {
	private _j = (_ship getVariable ["NIC_HAFM_jumpers", createHashMap]) getOrDefault [hashValue (_this select 0), []];
	_j isNotEqualTo [] && {time - (_j select 2) < 2.5} && {time - (_j select 1) >= ([] call NIC_HAFM_fnc_ciwsReact)}
};
private _fnc_isMan = {(_this select 0) isKindOf "CAManBase"};
// aircraft: 2000 m, small drones 1000 m. Parachutes are "helicopters" for Arma, their jumpers are handled as soldiers
private _fnc_isAir = {
	params ["_u"];
	_u isKindOf "Air" && {!(_u isKindOf "ParachuteBase")} && {!isTouchingGround _u} && {_ship distance _u <= ([2000, 1000] select (((boundingBoxReal _u) select 2) < 3.5))}
};
private _fnc_targetSide = {params ["_u"]; if (_u isKindOf "CAManBase") then {side group _u} else {side group effectiveCommander _u}};
// what the gun can not reach: arc of HAFM, traverse of the turret, too far down (target too close)
private _fnc_side = {abs ((((_ship getRelDir (_this select 0)) - _covDefault + 900) % 360) - 180) <= (_st get "traverse") && {_this call _fnc_inArc}};
private _fnc_low = {
	private _p = aimPos (_this select 0);
	((_p select 2) - (_chamber select 2)) atan2 ((_chamber distance2D _p) max 1) < (_st get "minElev") + 1
};
private _selfDefense = _ship getVariable ["NIC_HAFM_selfDefense", false];
private _fnc_valid = {
	params ["_u", ["_anywhere", false]];
	alive _u && {!_selfDefense || {[_u] call _fnc_isAir} || {[_ship, _u] call NIC_HAFM_fnc_hitBy}} && {_ship distance _u <= _range} && {_anywhere || {[_u] call _fnc_side && {!([_u] call _fnc_low)}}}
	&& {
		if ([_u] call _fnc_isMan) then {
			(isNull objectParent _u || {objectParent _u isKindOf "ParachuteBase"}) && {!captive _u} && {lifeState _u != "INCAPACITATED"}
		} else {
			((crew _u) findIf {alive _x}) >= 0 && {!(_u isKindOf "Tank")}
			&& {[_u] call _fnc_isAir || {_u isKindOf "Car"} || {_u isKindOf "Boat_F"} || {_u isKindOf "StaticWeapon"}} && {getNumber (configOf _u >> "armor") < 500}
		}
	}
	&& {(([_u] call NIC_HAFM_fnc_depth) select 0) < ([1.5, 0.8] select ([_u] call _fnc_isMan))}		// not under water
	&& {_side getFriend ([_u] call _fnc_targetSide) < 0.6}
	&& {((_u nearEntities ["CAManBase", 8]) findIf {alive _x && {isNull objectParent _x} && {_side getFriend (side group _x) >= 0.6}}) < 0}
};
// a swimmer's body is under water, only the head can be hit
private _fnc_aimPos = {
	params ["_u"];
	([_u] call NIC_HAFM_fnc_depth) params ["_depth", "_swims"];
	if (_swims) then {(eyePos _u) vectorAdd [0, 0, _depth max 0]} else {aimPos _u}
};
// reported by a drone (the crew itself hardly ever spots anybody). Reaction time: fn_ciwsReact.sqf
private _fnc_reported = {
	params ["_u"];
	private _r = (_ship getVariable ["NIC_HAFM_reports", createHashMap]) getOrDefault [hashValue _u, []];
	[_u] call _fnc_jumper || {_r isNotEqualTo [] && {time - (_r select 2) < 15} && {time - (_r select 1) >= ([] call NIC_HAFM_fnc_ciwsReact)}}
};
private _fnc_los = {
	params ["_u"];
	private _b = [_u] call _fnc_aimPos;
	private _a = _chamber vectorAdd ((_chamber vectorFromTo _b) vectorMultiply (_st get "rayStart"));
	(lineIntersectsSurfaces [_a, _b, _u, objectParent _u, true, 1, "FIRE", "GEOM"]) isEqualTo []
};
// flight time and drop over a distance (step simulation with the ammo's air friction)
private _fnc_flight = {
	params ["_d"];
	private _k = _st get "friction";
	private _vx = _st get "v0";
	private _vz = 0;
	private _dx = 0;
	private _z = 0;
	private _t = 0;
	private _dt = 0.02;
	while {_dx < _d && {_t < 8}} do {
		private _sp = sqrt (_vx ^ 2 + _vz ^ 2);
		_vx = _vx + _k * _sp * _vx * _dt;
		_vz = _vz + (_k * _sp * _vz - 9.81) * _dt;
		_dx = _dx + _vx * _dt;
		_z = _z + _vz * _dt;
		_t = _t + _dt;
	};
	[_t, -_z]
};

// debug: evaluate finished bursts (after the last sampled round has landed)
private _pend = _st getOrDefault ["pending", []];
if (_pend isNotEqualTo [] && {time > ((_pend select 0) select 5)}) then {
	(_pend deleteAt 0) params ["_no", "_t", "_imp", "_maxErr", "_held", "", "_rounds", "_name"];
	private _hits = _imp select {(_x select 1) isNotEqualTo []};
	if (_hits isEqualTo []) exitWith {
		["SPREAD", _name, format ["no. %1, %2 rounds, %3 sampled, no explosion recorded, largest aim error %4 deg, trigger held %5 frames", _no, _rounds, ceil (_rounds / 5), _maxErr toFixed 2, _held]] call _fnc_log;
	};
	private _k = 1 / count _hits;
	private _cent = [0, 0, 0];
	private _tc = [0, 0, 0];
	{_cent = _cent vectorAdd (_x select 0); _tc = _tc vectorAdd (_x select 1)} forEach _hits;
	_cent = _cent vectorMultiply _k;
	_tc = _tc vectorMultiply _k;
	private _miss = _hits apply {(_x select 0) distance (_x select 1)};
	private _rad = _hits apply {(_x select 0) distance _cent};
	private _dir = _chamber vectorFromTo _tc;
	_dir = vectorNormalized [_dir select 0, _dir select 1, 0];
	private _off = _cent vectorDiff _tc;
	private _long = _off vectorDotProduct _dir;
	private _rightOff = _off vectorDotProduct [_dir select 1, -(_dir select 0), 0];
	private _sum = {private _s = 0; {_s = _s + _x} forEach _this; _s};
	["SPREAD", _name, format ["no. %1, %2 rounds, %3 explosions sampled, miss avg %4 m (min %5, max %6), pattern radius avg %7 m (max %8), centre %9 m %10 and %11 m %12, height %13 m, largest aim error %14 deg, trigger held %15 frames",
		_no, _rounds, count _hits, round ((_miss call _sum) * _k), round (selectMin _miss), round (selectMax _miss), round ((_rad call _sum) * _k), round (selectMax _rad),
		round abs _long, ["short", "long"] select (_long > 0), round abs _rightOff, ["left", "right"] select (_rightOff > 0), round ((_cent select 2) - (_tc select 2)),
		_maxErr toFixed 2, _held]] call _fnc_log;
};

private _target = _st get "target";
private _ignore = _st get "ignore";

// current target still valid?
private _maxBursts = [8, 4] select (!isNull _target && {[_target] call _fnc_isMan} && {!([_target] call _fnc_jumper)});
if (!isNull _target && {!([_target] call _fnc_valid) || {(_st get "bursts") >= _maxBursts && {time > _st get "burstEnd"}}}) then {
	if ((_st get "bursts") >= _maxBursts) then {
		_ignore set [hashValue _target, time + ([30, 3] select ([_target] call _fnc_jumper || {_target isKindOf "Air"}))];
		["DONE", [_target] call _fnc_name, str _maxBursts + " bursts fired, left alone for 30 s"] call _fnc_log;
	} else {
		["LOST", [_target] call _fnc_name, ["no longer valid (dead, unconscious, entered a vehicle, empty, out of range or arc, friendly close)", "dead"] select !alive _target] call _fnc_log;
	};
	_target = objNull;
	_st set ["target", objNull];
	_agent doWatch objNull;
};

// look for a target once per second
if (isNull _target && {time >= _st get "nextScan"}) then {
	_st set ["nextScan", time + (([] call NIC_HAFM_fnc_ciwsReact) min 1)];
	// who may report targets: the ship's crew and every friendly group with a living unit within 3 km of the ship
	private _spotters = [_grp] + (allGroups select {
		_x != _grp && {_side getFriend (side _x) >= 0.6} && {((units _x) findIf {alive _x && {_x distance _ship < 3000}}) >= 0}
	});
	private _near = (_ship nearEntities [["CAManBase", "Car", "Boat_F", "StaticWeapon", "Helicopter", "Plane"], _range]) select {alive _x && {!(_x isKindOf "ParachuteBase")} && {_side getFriend ([_x] call _fnc_targetSide) < 0.6}};
	{
		_near append ((crew _x) select {alive _x && {_side getFriend (side group _x) < 0.6}});
	} forEach (_ship nearEntities [["ParachuteBase"], _range]);
	private _cands = _near select {
		private _u = _x;
		time >= (_ignore getOrDefault [hashValue _u, 0]) && {(_spotters findIf {_x knowsAbout _u >= 1.5}) >= 0 || {[_u] call _fnc_reported}} && {[_u] call _fnc_valid}
	};
	_cands = _cands apply {[_ship distance _x, _x]};
	_cands sort true;
	private _blocked = 0;
	{
		private _u = _x select 1;
		if (_forEachIndex > 2) exitWith {};																// max 3 line-of-fire checks per scan
		private _free = [_u] call _fnc_los;
		if (!_free) then {_blocked = _blocked + 1};
		if (_free) exitWith {
			private _by = _spotters select {_x knowsAbout _u >= 1.5};
			["TARGET", [_u] call _fnc_name, "spotted by " + (([_by apply {groupId _x}, ["drone"]] select (_by isEqualTo [])) joinString ", ")] call _fnc_log;
			_target = _u;
			_st set ["target", _u];
			_st set ["los", true];
			_st set ["nextLos", time + 0.5];
			_st set ["bursts", 0];
			_st set ["corr", [0, 0, 0]];
			_st set ["since", time];
			_st set ["steadySince", -1];
			if (time < _st get "burstEnd") then {											// a burst still running for the old target ends here, then 2 s pause
				_st set ["burstEnd", time];
				_st set ["pauseEnd", (_st get "pauseEnd") max (time + 2)];
			};
			_st set ["flight", [_chamber distance _u] call _fnc_flight];
			_agent doTarget objNull;
		};
	} forEach _cands;
	// nothing in reach: is there a target which only the position of the ship protects? Swimmers up to the full range, others within 1000 m
	if (isNull _target && {_near isNotEqualTo []} && {time >= (_st getOrDefault ["nextTurn", 0])}) then {
		_st set ["nextTurn", time + 1];
		private _turnFor = [];
		{
			private _u = _x;
			private _d = _ship distance2D _u;
			if (
				!(_u isKindOf "Air") && {_d < 1000 || {([_u] call NIC_HAFM_fnc_depth) select 1} || {[_u] call _fnc_jumper}} && {time >= (_ignore getOrDefault [hashValue _u, 0])}
				&& {[_u] call _fnc_reported || {(_spotters findIf {_x knowsAbout _u >= 1.5}) >= 0}} && {[_u, true] call _fnc_valid}
				&& {!terrainIntersectASL [_chamber vectorAdd [0, 0, 10], (aimPos _u) vectorAdd [0, 0, 1]]}
			) then {
				private _rd = _ship getRelDir _u;
				private _outside = !([_u] call _fnc_side);
				private _other = (_st get "arcs") findIf {
					_x params ["_a", "", "_b"];
					if (_a > _b) then {_rd >= _a || {_rd <= _b}} else {_rd > _a && {_rd < _b}}
				};
				if (_outside && {_other >= 0}) exitWith {};		// a job for the other gun
				private _need = _outside || {[_u] call _fnc_low};
				if (!_need) then {		// own superstructure in the line of fire?
					private _b = [_u] call _fnc_aimPos;
					private _hit = lineIntersectsSurfaces [_chamber vectorAdd ((_chamber vectorFromTo _b) vectorMultiply (_st get "rayStart")), _b, _u, objectParent _u, true, 1, "FIRE", "GEOM"];
					_need = _hit isNotEqualTo [] && {((_hit select 0) select 2) == _ship || {((_hit select 0) select 3) == _ship}};
				};
				if (_need) then {_turnFor pushBack [_d, _forEachIndex, _u, _outside]};
			};
		} forEach _near;
		if (_turnFor isEqualTo []) exitWith {};
		_turnFor sort true;
		private _closest = (((_chamber select 2) max 3) / tan ((-(_st get "minElev") - 1) max 1)) min 400;
		[_ship, _pos, _turnFor apply {_x select 2}, _covDefault, _closest, _turnFor apply {_x select 3}] call NIC_HAFM_fnc_ciwsTurn;
	};
	if (_debug && {time >= _st get "nextSummary"}) then {
		_st set ["nextSummary", time + 10];
		[format ["SCAN: %1 enemy soldiers/vehicles within %2 m, %3 spotted and valid, %4 of the nearest without line of fire, %5 spotter groups, target %6, in the arc %7, reported by drones %8, valid without spotting %9",
			count _near, _range, count _cands, _blocked, count _spotters, [_target] call _fnc_name, {[_x] call _fnc_inArc} count _near,
			{[_x] call _fnc_reported} count _near, {[_x] call _fnc_valid} count _near]] call _fnc_log;
	};
};

if (isNull _target) exitWith {call _fnc_rest};

// line of fire and flight data every 0.5 s
if (time >= _st get "nextLos") then {
	_st set ["nextLos", time + 0.5];
	_st set ["los", [_target] call _fnc_los];
	_st set ["flight", [_chamber distance _target] call _fnc_flight];
};
if (!(_st get "los")) exitWith {
	["LOST", [_target] call _fnc_name, "no line of fire"] call _fnc_log;
	_st set ["target", objNull];
	_st set ["nextScan", time + 1];
	call _fnc_rest;
};

// aim: lead relative to the moving ship (the rounds keep the ship's motion) + drop
(_st get "flight") params ["_tof", "_drop"];
private _vRel = (velocity vehicle _target) vectorDiff (velocity _ship);
private _aim = ([_target] call _fnc_aimPos) vectorAdd (_vRel vectorMultiply _tof) vectorAdd [0, 0, _drop];
private _wanted = _chamber vectorFromTo _aim;
private _corr = _st getOrDefault ["corr", [0, 0, 0]];
private _wd = call _fnc_barrelDir;
private _err = acos (((_wd vectorDotProduct _wanted) min 1) max -1);
private _inBurst = time < _st get "burstEnd";
// correction of the barrel's remaining error: only between bursts (frozen while firing), below 10 deg, about 4 x the error per second
// (frame-rate independent); above 10 deg the turret is still swinging, no correction
if (!_inBurst && {_err >= 0.05} && {_err < 10} && {time - (_st getOrDefault ["since", 0]) > 0.5}) then {
	_corr = _corr vectorAdd ((_wanted vectorDiff _wd) vectorMultiply ((4 * diag_deltaTime) min 0.3));
	if (vectorMagnitude _corr > 0.15) then {_corr = (vectorNormalized _corr) vectorMultiply 0.15};
	_st set ["corr", _corr];
};
_ship lockCameraTo [_chamber vectorAdd ((vectorNormalized (_wanted vectorAdd _corr)) vectorMultiply (_chamber distance _aim)), _turret, false];
_ship setVariable [_lockKey, true];
// barrel steady on the aim point?
if (_err < 0.2) then {
	if ((_st getOrDefault ["steadySince", -1]) < 0) then {_st set ["steadySince", time]};
} else {
	_st set ["steadySince", -1];
};

// fire
if (_debug && {time >= _st getOrDefault ["nextAimLog", 0]}) then {
	_st set ["nextAimLog", time + 3];
	["AIM", [_target] call _fnc_name, format ["aim error %1 deg, correction %2 deg, bursts %3", _err toFixed 2, (asin ((vectorMagnitude _corr) min 1)) toFixed 2, _st get "bursts"]] call _fnc_log;
};
// hard limits: a burst never lasts longer than 3 s, and after every burst (also one cut short) 2 s without fire
if (_inBurst && {time - (_st getOrDefault ["burstStart", time]) > 3}) then {
	_st set ["burstEnd", time];
	_inBurst = false;
};
if (!_inBurst && {(_st getOrDefault ["wasFiring", false])}) then {
	_st set ["wasFiring", false];
	_st set ["pauseEnd", (_st get "pauseEnd") max (time + 2)];
};
if (_inBurst) then {
	_st set ["wasFiring", true];
	// trigger only while the barrel is on the aim point
	private _b = _st getOrDefault ["burst", []];
	if (_b isNotEqualTo []) then {_b set [3, (_b select 3) max _err]};
	if (_err < 0.3) then {
		if (_ship magazineTurretAmmo [_magazine, _turret] > 0) then {[_ship, _weapon, _turret] call BIS_fnc_fire};
	} else {
		if (_b isNotEqualTo []) then {_b set [4, (_b select 4) + 1]};
	};
} else {
	private _steady = (_st getOrDefault ["steadySince", -1]) >= 0 && {time - (_st get "steadySince") >= 0.3};
	if (_steady && {time >= _st get "pauseEnd"} && {(_st get "bursts") < _maxBursts}) then {
		_st set ["burstEnd", time + 1];
		_st set ["pauseEnd", time + 3];
		_st set ["bursts", (_st get "bursts") + 1];
		_st set ["burstStart", time];
		if (([_target] call NIC_HAFM_fnc_depth) select 1) then {_ship setVariable [format ["NIC_HAFM_ciwsSwim_%1", _turret], [_target, time + 1.5]]};
		// burst record: no., target, sampled explosions, largest aim error, frames without trigger, time to evaluate, rounds fired, target name, burst end
		private _b = [_st get "bursts", _target, [], _err, 0, time + 1 + _tof + 1.5, 0, [_target] call _fnc_name, time + 1];
		_st set ["burst", _b];
		if (_debug) then {
			_ship setVariable [_burstKey, _b];
			_pend pushBack _b;
			_st set ["pending", _pend];
		};
		["BURST", [_target] call _fnc_name, format ["no. %1, aim error %2 deg, lead %3 m, drop %4 m, flight %5 s, rounds left %6", _st get "bursts", _err toFixed 2,
			round (vectorMagnitude (_vRel vectorMultiply _tof)), _drop toFixed 1, _tof toFixed 2, _ship magazineTurretAmmo [_magazine, _turret]]] call _fnc_log;
	};
};
