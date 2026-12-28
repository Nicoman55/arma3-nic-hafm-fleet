/*
	NIC HAFM Fleet Patch - deck guns: aim and fire at the current target (CBA per frame handler, ends itself with the target).
	The turret follows lockCameraTo. That aims the optics, the barrel stays 1-3 deg off, so the lock point is shifted by the barrel's
	remaining error. Fires when the barrel is within 0.5 deg for 0.2 s, fn_gunFired gives the shell the exact direction and speed.
	Direct fire with a free line of fire, otherwise indirect fire at the position the drones reported (up to 45 s after the last sight).
*/
params ["_args", "_handle"];
_args params ["_ship", "_st"];
(_ship getVariable "NIC_HAFM_gun") params ["_path", "_weapon", "_muzzle", "_chamber", "_barrel", "_charge", "", "_hits", "", "_v0"];
private _target = _st get "target";
private _gunner = _ship turretUnit _path;
private _end = "";
private _pause = 0;

if (!alive _ship || {isNull _gunner} || {!alive _gunner} || {!local _gunner} || {isPlayer _gunner}) then {_end = "ship or gunner out of action"};
if (_end == "" && {!alive _target}) then {_end = "target destroyed"};
if (_end == "" && {_ship getVariable ["NIC_HAFM_selfDefense", false]}) then {_end = "self defence only"};
if (_end == "" && {(_st get "shots") >= (_st get "maxShots")}) then {
	_end = "enough shells for now";
	_pause = 60;
};
if (_end == "" && {time >= _st get "nextCheck"}) then {
	_st set ["nextCheck", time + 0.5];
	if ((_hits findIf {(_ship getHit _x) > 0.8}) >= 0) then {_end = "gun shot up"};
	private _range = [NIC_HAFM_gunRange, NIC_HAFM_gunRange max NIC_HAFM_gunRangeIndirect] select (_st get "reported");
	if (_end == "" && {!([_ship, _target, side group _gunner, _range * 1.05] call NIC_HAFM_fnc_gunValid)}) then {_end = "no longer valid (crew dead or left, range, friends close)"};
	if (_end == "" && {[_ship, _target] call NIC_HAFM_fnc_tankMissile}) then {_end = "left to the cruise missiles"};
	if (_end == "" && {(_st get "shots") > 0} && {count ((_ship getVariable ["NIC_HAFM_attackers", createHashMap]) getOrDefault [hashValue _target, []]) != 5}
		&& {!(([_ship, getPosASL _target] call NIC_HAFM_fnc_place) select 0)}) then {_end = "limit of this place reached"};
	if (_end == "") then {
		private _los = if (_ship distance2D _target <= NIC_HAFM_gunRange * 1.05) then {[_ship, _target] call NIC_HAFM_fnc_gunLos} else {2};
		if (_los == 0) then {
			_st set ["direct", true];
			_st set ["v", _v0 * _charge];
			_st set ["high", false];
			_st set ["los", 0];
		} else {
			if (time >= _st get "nextPlan") then {
				_st set ["nextPlan", time + 2];
				private _report = (_ship getVariable ["NIC_HAFM_reports", createHashMap]) getOrDefault [hashValue _target, []];
				private _fresh = _report isNotEqualTo [] && {time - (_report select 2) < 45};
				if (_fresh) then {_st set ["reported", true]};
				_st set ["direct", !_fresh];
				if (_fresh || {_los == 1}) then {
					([_ship, ([_ship, _st] call NIC_HAFM_fnc_gunTarget) select 0, _st getOrDefault ["onlyHigh", false]] call NIC_HAFM_fnc_gunPlan) params ["_state", "_pv", "_ph"];
					if (_state < 2) then {
						_st set ["v", _pv];
						_st set ["high", _ph];
					};
					_los = _state;
				};
				_st set ["los", _los];
			};
		};
		_los = _st get "los";
		if (_los < 2) then {_st set ["losAt", time]};
		if (_los == 1) then {
			if ((_st get "turnSince") < 0) then {_st set ["turnSince", time]};
			if (time - (_st get "turnSince") > 90) then {_end = "ship could not turn the gun to the target in 90 s"; _pause = 60};
		} else {_st set ["turnSince", -1]};
		if (time - (_st get "losAt") > 8) then {_end = "out of sight"};
	};
};

// steady ship: below 5 km/h and no turns, only if the gun can not reach the target the ship turns towards it.
// Not in a fight against warships, HAFM's ship AI has to maneuver there
if (_end == "" && {!(_target isKindOf "Ship_F") || {_target isKindOf "Boat_F"}}) then {
	private _turn = 0;
	if ((_st get "los") == 1) then {
		_turn = [1, -1] select ((_ship getRelDir _target) > 180);
		_st set ["alignedAt", time];
	};
	[_ship, _turn] call NIC_HAFM_fnc_hold;
};

private _state = weaponState [_ship, _path];
private _mag = _state select 3;
if (_end == "" && {_mag != ""} && {!((getText (configFile >> "CfgMagazines" >> _mag >> "ammo")) isKindOf ["Sh_155mm_AMOS", configFile >> "CfgAmmo"])}) then {
	_end = format ["no shells left (loaded: %1)", _mag];
	_pause = 60;
};
if (_end == "" && {_mag == ""}) then {		// changing the magazine (30 s): wait, unless nothing is left
	_st set ["alignedAt", time];
	private _left = magazinesAllTurrets _ship select {
		(_x select 1) isEqualTo _path && {(_x select 2) > 0}
		&& {(getText (configFile >> "CfgMagazines" >> (_x select 0) >> "ammo")) isKindOf ["Sh_155mm_AMOS", configFile >> "CfgAmmo"]}
	};
	if (_left isEqualTo []) then {
		_end = "no shells left";
		_pause = 60;
	};
};

private _sol = [];
private _from = _ship modelToWorldVisualWorld (_ship selectionPosition [_chamber, "Memory"]);
if (_end == "") then {
	([_ship, _st] call NIC_HAFM_fnc_gunTarget) params ["_pos", "_vel"];
	private _aim = _pos vectorAdd (_st get "error") vectorAdd (_st get "adjust") vectorAdd (_st get "noise");
	_sol = [_from, _aim, _vel, velocity _ship, _st get "v", _st get "high"] call NIC_HAFM_fnc_gunSolve;
	if (_sol isEqualTo []) then {
		_end = "out of reach";
		_pause = 30;
	};
};
if (_end == "" && {time - (_st get "alignedAt") > 25}) then {
	_end = format ["barrel did not get on target in 25 s, %1 deg off, wanted elevation %2", (_st getOrDefault ["err", -1]) toFixed 1, (_sol param [2, -1]) toFixed 1];
	_pause = 30;
};

if (_end != "") exitWith {
	[_handle] call CBA_fnc_removePerFrameHandler;
	_ship setVariable ["NIC_HAFM_gunBusy", false];
	_ship setVariable ["NIC_HAFM_gunLast", [getPosASL _target, _st get "error", _st get "adjust", time]];
	if (_pause > 0) then {
		private _ignore = _ship getVariable ["NIC_HAFM_gunIgnore", createHashMap];
		_ignore set [hashValue _target, time + _pause];
		_ship setVariable ["NIC_HAFM_gunIgnore", _ignore];
	};
	if (alive _ship) then {_ship lockCameraTo [AGLToASL (_ship getRelPos [200, 0]), _path, true]};		// temporary lock = release
	[_ship, "END", format ["%1 after %2 shots: %3", typeOf _target, _st get "shots", _end]] call NIC_HAFM_fnc_gunLog;
};

private _want = _sol select 0;
private _dir = if (_barrel > 0.5) then {
	_from vectorFromTo (_ship modelToWorldVisualWorld (_ship selectionPosition [_muzzle, "Memory"]))
} else {
	_ship weaponDirection _weapon
};
private _err = acos (((_dir vectorDotProduct _want) min 1) max -1);
_st set ["err", _err];
private _corr = _st get "corr";
// turret does not follow: release it once and start again
if (time - (_st get "alignedAt") > 9 && {!(_st getOrDefault ["retry", false])}) exitWith {
	_st set ["retry", true];
	_st set ["corr", [0, 0, 0]];
	_ship lockCameraTo [_from vectorAdd (_want vectorMultiply 1000), _path, true];
};
if (_err < 10 && {_err > 0.05}) then {
	_corr = _corr vectorAdd ((_want vectorDiff _dir) vectorMultiply ((4 * diag_deltaTime) min 0.3));
	if (vectorMagnitude _corr > 0.15) then {_corr = (vectorNormalized _corr) vectorMultiply 0.15};
	_st set ["corr", _corr];
};
_ship lockCameraTo [_from vectorAdd ((vectorNormalized (_want vectorAdd _corr)) vectorMultiply 1000), _path, false];

if (_err > 0.5) exitWith {_st set ["steady", -1]};
_st set ["alignedAt", time];
_st set ["retry", false];
if ((_st get "steady") < 0) then {_st set ["steady", time]};
if (_mag == "" || {time - (_st get "steady") < 0.2} || {time < _st get "nextShot"} || {(_st get "los") != 0} || {(_state select 5) > 0} || {(_state select 6) > 0}) exitWith {};
_st set ["nextShot", time + 1];		// fn_gunFired sets the real pause, this one only counts if no shell came out
_st set ["shot", [_st get "v", time]];
[_ship, _weapon, _path] call BIS_fnc_fire;
