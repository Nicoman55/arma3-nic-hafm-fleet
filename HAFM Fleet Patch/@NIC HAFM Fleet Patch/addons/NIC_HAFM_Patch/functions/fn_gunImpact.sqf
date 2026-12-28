/*
	NIC HAFM Fleet Patch - deck guns: a shell came down, correct the aim.
	Every shell remembers the correction it was fired with, so several shells in the air do not correct the same miss twice.
	Somebody has to see it: the ship itself or a drone which has the target in sight.
*/
params ["_shell", "_pos"];
private _shot = _shell getVariable ["NIC_HAFM_shot", []];
if (_shot isEqualTo []) exitWith {};
_shell setVariable ["NIC_HAFM_shot", nil];
_shot params ["_ship", "_st", "_target", "_usedAdjust", "_n", "_tof"];
if (isNull _target || {isNull _ship}) exitWith {};
private _miss = _pos vectorDiff (getPosASL _target);
_miss set [2, 0];
private _m = vectorMagnitude _miss;
private _seen = (_st get "direct") || {
	private _report = (_ship getVariable ["NIC_HAFM_reports", createHashMap]) getOrDefault [hashValue _target, []];
	_report isNotEqualTo [] && {time - (_report select 2) < 10}
};
[_ship, "IMPACT", format ["no. %1, %2 m from %3%4", _n, round _m, typeOf _target, ["", ", nobody saw it"] select (!_seen)]] call NIC_HAFM_fnc_gunLog;
// enemy players close to the impact: their HQ calls them
private _side = side group effectiveCommander _ship;
private _players = allPlayers select {alive _x && {_x distance2D _pos < 250} && {vehicle _x != _ship} && {_side getFriend (side group _x) < 0.6}};
if (_players isNotEqualTo []) then {[!(_st get "direct")] remoteExec ["NIC_HAFM_fnc_warn", _players]};
if (!alive _target || {!_seen} || {_tof > 8 && {vectorMagnitude velocity _target > 1.5}}) exitWith {};
// far off although the aim was good: it has hit a ridge on the way. No correction, high shots from now on
if (!(_st get "direct") && {_m > 150 + 2 * vectorMagnitude ((_st get "error") vectorAdd _usedAdjust)}) exitWith {
	if !(_st getOrDefault ["onlyHigh", false]) then {
		_st set ["onlyHigh", true];
		_st set ["nextPlan", 0];
		[_ship, "RIDGE", "shells hit a ridge, switching to high shots"] call NIC_HAFM_fnc_gunLog;
	};
};
if (_m > 200) then {_miss = (vectorNormalized _miss) vectorMultiply 200};
private _adjust = _st get "adjust";
private _wanted = _usedAdjust vectorDiff _miss;
_st set ["adjust", _adjust vectorAdd ((_wanted vectorDiff _adjust) vectorMultiply ([0.35, 0.8] call NIC_HAFM_fnc_gunLevel))];
