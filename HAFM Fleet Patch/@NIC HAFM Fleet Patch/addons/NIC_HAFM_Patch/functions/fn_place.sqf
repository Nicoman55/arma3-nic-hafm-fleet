/*
	NIC HAFM Fleet Patch - fire limits per place, so that players can react. A place is 300 m around a target and follows it.
	Difficulty 0 ... 7: 5 ... 40 shells, then 5 minutes of silence there. Below 7 only one ship fires at a place, the next one may
	take over after 3 minutes without fire. Whoever hits a ship is exempt (checked by the callers).
	Parameters: ship, position, a shell was fired (default false)
	FOBs of the players (KP Liberation) are left alone below difficulty 5.
	Returns [deck gun allowed, no other ship is busy there]
*/
params ["_ship", "_pos", ["_shell", false]];
if (!_shell && {round NIC_HAFM_gunDifficulty < 5} && {((missionNamespace getVariable ["GRLIB_all_fobs", []]) findIf {_x distance2D _pos < ((missionNamespace getVariable ["GRLIB_fob_range", 125]) + 75)}) >= 0}) exitWith {[false, false]};
private _all = (missionNamespace getVariable ["NIC_HAFM_places", []]) select {time < (_x select 2) || {time - (_x select 4) < 300}};
private _i = _all findIf {(_x select 0) distance2D _pos < 300};
if (_shell) then {
	if (_i < 0) then {_i = _all pushBack [_pos, 0, -1, _ship, time]};
	private _place = _all select _i;
	_place set [0, _pos];
	_place set [1, (_place select 1) + 1];
	_place set [3, _ship];
	_place set [4, time];
	if ((_place select 1) >= round ([5, 40] call NIC_HAFM_fnc_gunLevel)) then {
		_place set [1, 0];
		_place set [2, time + 300];
		[_ship, "PLACE", format ["enough shells at grid %1, 5 minutes of silence there", mapGridPosition _pos], true] call NIC_HAFM_fnc_gunLog;
	};
};
NIC_HAFM_places = _all;
if (_i < 0) exitWith {[true, true]};
(_all select _i) params ["", "", "_silent", "_owner", "_last"];
private _alone = _owner == _ship || {!alive _owner} || {time - _last > 180} || {round NIC_HAFM_gunDifficulty >= 7};
[_alone && {time >= _silent}, _alone]
