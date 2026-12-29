/*
	A drone holds or follows a spotted target. States: "watch" = has the target, "support" = helps within 500 m.
	[ship, drone] call NIC_DRONE_fnc_watch
	Ends after 30 in-game minutes, when the ship is more than 7000 m away, when the target is destroyed, or when it was not
	seen for the search time (by difficulty 30 s ... 30 min).
*/
params ["_ship", "_drone"];
private _now = time;
private _id = _drone getVariable ["NIC_DRONE_id", 0];
private _pos = getPosWorld _drone;
private _height = _drone getVariable ["NIC_DRONE_height", 300];
private _goal = _drone getVariable ["NIC_DRONE_goal", _pos];
private _age = _now - (_drone getVariable ["NIC_DRONE_goalTime", _now]);

// next point of a circle around the centre, always the same way round
private _fnc_circle = {
	params ["_center", "_min", "_max", ["_random", false]];
	private _dist = _min + random (_max - _min);
	private _dir = if (_random || {_pos distance2D _center > 1000}) then {random 360} else {(_center getDir _pos) + ([-1, 1] select (_id % 2)) * (50 + random 30)};
	[(_center select 0) + _dist * sin _dir, (_center select 1) + _dist * cos _dir, 0]
};

if ((_drone getVariable ["NIC_DRONE_state", ""]) == "support") exitWith {
	private _lead = _drone getVariable ["NIC_DRONE_lead", objNull];
	if (!alive _lead || {(_lead getVariable ["NIC_DRONE_state", ""]) != "watch"}) exitWith {
		_drone setVariable ["NIC_DRONE_state", "patrol"];
		[_drone, [_ship, _drone] call NIC_DRONE_fnc_nextGoal, _height] call NIC_DRONE_fnc_flyTo;
	};
	private _spot = _lead getVariable ["NIC_DRONE_spot", getPosWorld _lead];
	if (_goal distance2D _spot > 600 || {_pos distance2D _goal < 60} || {_age > 60 && {_pos distance2D _spot < 700}}) then {
		[_drone, [_spot, 300, 450] call _fnc_circle, _height, "FULL"] call NIC_DRONE_fnc_flyTo;
	};
};

// the target, or another one close to it
private _target = _drone getVariable ["NIC_DRONE_target", objNull];
private _spot = _drone getVariable ["NIC_DRONE_spot", _pos];
private _i = (_ship getVariable ["NIC_DRONE_contacts", []]) findIf {(_x select 0) == _target && {_x select 4}};
if (_i < 0 || {_now - (((_ship getVariable ["NIC_DRONE_contacts", []]) select _i) select 2) > 10}) then {
	private _other = (_ship getVariable ["NIC_DRONE_contacts", []]) findIf {(_x select 4) && {_now > (_x select 6)} && {_now - (_x select 2) < 5} && {(_x select 3) distance2D _spot < 500}};
	if (_other >= 0) then {
		_i = _other;
		_target = ((_ship getVariable ["NIC_DRONE_contacts", []]) select _i) select 0;
		_drone setVariable ["NIC_DRONE_target", _target];
	};
};

private _end = "";
private _lastSeen = _drone getVariable ["NIC_DRONE_targetSeen", _now];
if (_i >= 0) then {
	private _contact = (_ship getVariable ["NIC_DRONE_contacts", []]) select _i;
	_lastSeen = _contact select 2;
	_spot = _contact select 3;
	_drone setVariable ["NIC_DRONE_targetSeen", _lastSeen];
	_drone setVariable ["NIC_DRONE_spot", _spot];
} else {
	_end = ["target lost", "target destroyed"] select (!alive _target);
};
private _unseen = _now - _lastSeen;
private _search = [30, 1800] call NIC_DRONE_fnc_byDifficulty;

private _time = (_drone getVariable ["NIC_DRONE_watchTime", 0]) + (_now - (_drone getVariable ["NIC_DRONE_watchLast", _now])) * timeMultiplier;
_drone setVariable ["NIC_DRONE_watchTime", _time];
_drone setVariable ["NIC_DRONE_watchLast", _now];
if (_end == "" && {_unseen > _search}) then {_end = format ["target lost, nothing found in %1 s", _search toFixed 0];};
if (_time > 1800) then {_end = "30 in-game minutes are over";};
if (_spot distance2D _ship > 7000 && {!(_drone getVariable ["NIC_DRONE_roam", false])} && {(_drone getVariable ["NIC_DRONE_search", []]) isEqualTo []}) then {_end = "too far away from the ship";};

if (_end != "") exitWith {
	["WATCH", format ["D%1 ends the observation: %2", _id, _end], true] call NIC_DRONE_fnc_log;
	// leave everybody at this place alone for 10 minutes
	{if ((_x select 3) distance2D _spot < 500) then {_x set [6, _now + 600]; _x set [4, false]; _x set [1, 0]; deleteMarkerLocal format ["NIC_DRONE_contact%1", _x select 7];};} forEach (_ship getVariable ["NIC_DRONE_contacts", []]);
	_drone setVariable ["NIC_DRONE_state", "patrol"];
	[_drone, [_ship, _drone] call NIC_DRONE_fnc_nextGoal, _height] call NIC_DRONE_fnc_flyTo;
};

// report: a few seconds after the start, later only when the picture changes
private _group = (_ship getVariable ["NIC_DRONE_contacts", []]) select {(_x select 4) && {(_x select 3) distance2D _spot < 400} && {_now - (_x select 2) < 60}};
if (_group isNotEqualTo [] && {_now >= (_drone getVariable ["NIC_DRONE_nextReport", 0])}) then {
	private _kinds = [];
	private _numbers = [];
	{
		private _k = _kinds find (_x select 5);
		if (_k < 0) then {_kinds pushBack (_x select 5); _numbers pushBack 1;} else {_numbers set [_k, (_numbers select _k) + 1];};
	} forEach _group;
	private _parts = [];
	{_parts pushBack format ["%1 x %2", _numbers select _forEachIndex, _x];} forEach _kinds;
	_parts sort true;
	private _text = _parts joinString ", ";
	if (_text != (_drone getVariable ["NIC_DRONE_lastReport", ""])) then {
		_drone setVariable ["NIC_DRONE_lastReport", _text];
		_drone setVariable ["NIC_DRONE_nextReport", _now + 30];
		["REPORT", format ["D%1 to ship: %2 at grid %3, %4 m from the ship", _id, _text, mapGridPosition _spot, (_spot distance2D _ship) toFixed 0], true] call NIC_DRONE_fnc_log;
	};
};

// out of sight: circle wider and wider around the last place
private _searching = _unseen > 6;
if (_searching isNotEqualTo (_drone getVariable ["NIC_DRONE_searching", false])) then {
	_drone setVariable ["NIC_DRONE_searching", _searching];
	["WATCH", format [["D%1 sees the target again", "D%1 lost sight, searches for up to %2 s"] select _searching, _id, _search toFixed 0], true] call NIC_DRONE_fnc_log;
};
private _min = 150;
private _max = 220;
if (_searching) then {_min = 0; _max = (150 + 2 * _unseen) min 700;};
if (_goal distance2D _spot > _max + 150 || {_pos distance2D _goal < 60} || {_age > 60 && {_pos distance2D _spot < _max + 200}}) then {
	[_drone, [_spot, _min, _max, _searching] call _fnc_circle, _height, ["NORMAL", "FULL"] select (_pos distance2D _spot > 600)] call NIC_DRONE_fnc_flyTo;
};
