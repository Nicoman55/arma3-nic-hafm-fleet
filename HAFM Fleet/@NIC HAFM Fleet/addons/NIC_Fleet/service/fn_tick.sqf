/*
	Service at the tanker, once per second and ship: checks the limits, watches the way to the tanker, then the service itself.
	[ship] call NIC_SERVICE_fnc_tick
	Times (in-game): rearming 2 h, repair 1 h per 10 % up to 80 % health, both at the same time. CB90: 15 min and 5 min per 10 % up to 100 %.
	One ship after the other, a second one waits 1000 m away.
*/
params ["_ship"];
private _state = _ship getVariable ["NIC_SERVICE_state", ""];
// self defence only: to the tanker, during the service and on the long way to the first waypoint (Chris, 28.12.2026)
if ((_ship getVariable ["NIC_FLEET_role", ""]) != "tanker") then {
	private _quiet = _state != "" || {_ship getVariable ["NIC_SERVICE_back", false]};
	if (_quiet isNotEqualTo (_ship getVariable ["NIC_HAFM_selfDefense", false])) then {
		[_ship, _quiet] call NIC_HAFM_fnc_defenseMode;
		if (!_quiet) then {{_x setVariable ["NIC_DRONE_roam", false];} forEach (_ship getVariable ["NIC_DRONE_list", []]);};		// now they come home
		["DEFENCE", ["back to normal", "self defence only"] select _quiet, true, _ship] call NIC_PATROL_fnc_log;
	};
};
private _lastPass = _ship getVariable ["NIC_SERVICE_lastPass", time];
_ship setVariable ["NIC_SERVICE_lastPass", time];
if (_state == "planning" || {!alive _ship}) exitWith {};

// the tanker stops as long as somebody is on the way to it
if ((_ship getVariable ["NIC_FLEET_role", ""]) == "tanker") exitWith {
	private _halt = ([] call NIC_SERVICE_fnc_tanker) isEqualTo _ship && {(NIC_FLEET_ships findIf {alive _x && {(_x getVariable ["NIC_SERVICE_state", ""]) != ""}}) >= 0};
	if (_halt isNotEqualTo (_ship getVariable ["NIC_SERVICE_halt", false])) then {
		_ship setVariable ["NIC_SERVICE_halt", _halt];
		["TANKER", ["nobody needs service, back to its own patrol", "waits for a ship which needs service"] select _halt, true, _ship] call NIC_PATROL_fnc_log;
	};
	// never leaves its guards behind
	if ((NIC_FLEET_ships findIf {alive _x && {(_x getVariable ["NIC_FLEET_role", ""]) == "guard"} && {!(_x getVariable ["NIC_PATROL_contact", false])} && {_x distance2D _ship > 800}}) >= 0) then {
		_ship setVariable ["NIC_PATROL_limit", [1.5, time + 3]];
	};
};

if (_state == "") exitWith {
	if (isNil {_ship getVariable "NIC_SERVICE_full"}) exitWith {
		if (time - (_ship getVariable ["NIC_SERVICE_since", time]) > 15) then {[_ship] call NIC_SERVICE_fnc_full;};		// HAFM and the Fleet Patch load the ship first
	};
	if (time < (_ship getVariable ["NIC_SERVICE_nextCheck", 0])) exitWith {};
	_ship setVariable ["NIC_SERVICE_nextCheck", time + 10];
	private _tanker = [] call NIC_SERVICE_fnc_tanker;
	if (isNull _tanker || {_tanker isEqualTo _ship} || {(_tanker getVariable ["NIC_SERVICE_supplies", 10]) < 1}) exitWith {};
	private _reasons = [_ship] call NIC_SERVICE_fnc_reasons;
	if (_reasons isNotEqualTo []) then {[_ship, _reasons] spawn NIC_SERVICE_fnc_start;};
};

private _tanker = [] call NIC_SERVICE_fnc_tanker;
if (isNull _tanker) exitWith {[_ship, "the tanker is gone, back to the patrol"] call NIC_SERVICE_fnc_cancel;};
private _dist = _ship distance2D _tanker;
private _contact = _ship getVariable ["NIC_PATROL_contact", false];

if (_state == "travel") exitWith {
	if (_contact || {_ship getVariable ["NIC_PATROL_auto", false]} || {_ship getVariable ["NIC_PATROL_planning", false]}) then {
		_ship setVariable ["NIC_SERVICE_noWay", time];
	};
	if (_contact) exitWith {};
	if (time - (_ship getVariable ["NIC_SERVICE_noWay", time]) > 60) exitWith {[_ship, "can not get to the tanker, next try in 10 minutes"] call NIC_SERVICE_fnc_cancel;};
	private _client = _tanker getVariable ["NIC_SERVICE_client", objNull];
	private _free = !alive _client || {_client == _ship} || {(_client getVariable ["NIC_SERVICE_state", ""]) != "service"};
	if (_free && {_dist < 400}) exitWith {
		private _boat = _ship isKindOf "HAFM_CB90";
		private _left = ([7200, 900] select _boat) max (((damage _ship) - ([0.2, 0] select _boat)) * 10 * ([3600, 300] select _boat));
		if (_ship getVariable ["NIC_SERVICE_quick", false]) then {_left = 120 * timeMultiplier;};
		_tanker setVariable ["NIC_SERVICE_client", _ship];
		_ship setVariable ["NIC_SERVICE_left", _left];
		_ship setVariable ["NIC_SERVICE_state", "service"];
		["SERVICE", format ["%1 m from the tanker, engines off, the service takes %2 in-game hours", round _dist, (_left / 3600) toFixed 2], true, _ship] call NIC_PATROL_fnc_log;
	};
	// slows down in time: to 300 m, or to 1000 m while another ship is there
	private _speed = sqrt (0.6 * ((_dist - ([1000, 330] select _free)) max 0));
	if (_free) then {_speed = _speed max 3;} else {
		if (_dist < 1200) then {
			_ship setVariable ["NIC_PATROL_bestTime", time];
			_ship setVariable ["NIC_PATROL_still", [getPosWorld _ship select [0, 2], time]];
		};
	};
	_ship setVariable ["NIC_PATROL_limit", [_speed, time + 3]];
};

// service
if (_contact) exitWith {
	_tanker setVariable ["NIC_SERVICE_client", objNull];
	_ship setVariable ["NIC_SERVICE_state", "travel"];
	_ship setVariable ["NIC_SERVICE_noWay", time];
	["SERVICE", "interrupted, enemy warship", true, _ship] call NIC_PATROL_fnc_log;
};
{if (local _x && {!isPlayer driver _x}) then {_x engineOn false;};} forEach [_ship, _tanker];
private _left = (_ship getVariable ["NIC_SERVICE_left", 0]) - (time - _lastPass) * timeMultiplier;
_ship setVariable ["NIC_SERVICE_left", _left max 0];
if (_left > 0) exitWith {};
[_ship] call NIC_SERVICE_fnc_refill;
private _supplies = (_tanker getVariable ["NIC_SERVICE_supplies", 10]) - 1;
_tanker setVariable ["NIC_SERVICE_supplies", _supplies];
[_ship, format ["service done: health %1 %2, fuel %3 %2, %4 drones. The tanker has supplies for %5 more", round (100 * (1 - damage _ship)), "%", round (100 * fuel _ship), _ship getVariable ["NIC_DRONE_stock", 0], _supplies], 60] call NIC_SERVICE_fnc_cancel;
