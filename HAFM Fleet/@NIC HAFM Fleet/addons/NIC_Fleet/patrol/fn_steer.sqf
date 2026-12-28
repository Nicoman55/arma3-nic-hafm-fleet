/*
	Helmsman of a ship of the fleet, runs every frame.
	[ship] call NIC_PATROL_fnc_steer
	Aims at a point on the line of the current leg ahead of the ship, turns with a limited rate and changes
	the rate smoothly. Brakes in front of shallow water. Waves and buoyancy stay with the game, but a ship which tilts
	more than a few degrees is levelled: the forced speed can push the bow far out of the water.
*/
params ["_ship"];
if (isNull _ship) exitWith {};
if !(_ship getVariable ["NIC_PATROL_auto", false]) exitWith {
	// HAFM's ship AI has the wheel (fight against warships): only keep the ship upright
	if (alive _ship && {local _ship} && {!isPlayer driver _ship}) then {[_ship, missionNamespace getVariable ["NIC_PATROL_spin", 1]] call NIC_HAFM_fnc_level;};
};
if (!alive _ship || {!alive driver _ship} || {!local _ship}) exitWith {};

// [time of the last frame, turn rate (deg/s, right = positive), speed (m/s), next check of the turning side, side]
(_ship getVariable ["NIC_PATROL_steer", [time, 0, 0, 0]]) params ["_last", "_rate", "_speed", "_nextCheck", ["_side", 0], ["_lastDir", getDir _ship], ["_score", 0], ["_danger", false]];
private _dt = (time - _last) min 0.5;
if (_dt <= 0) exitWith {};

private _pos = getPosWorld _ship;
private _dir = getDir _ship;
private _aim = +_pos;

// Which sign turns to the right? Compare the last order with what the ship did, change the sign if it is the wrong way
if (isNil "NIC_PATROL_spin") then {NIC_PATROL_spin = 1;};
if (abs _rate > 0.2) then {
	private _turned = ((_dir - _lastDir + 900) % 360) - 180;
	_score = (_score + _turned * ([-1, 1] select (_rate > 0))) min 1;
	if (_score < -2) then {
		NIC_PATROL_spin = -NIC_PATROL_spin;
		_score = 0;
		["STEER", format ["turned the wrong way, sign is now %1", NIC_PATROL_spin], false, _ship] call NIC_PATROL_fnc_log;
	};
};
private _route = _ship getVariable ["NIC_PATROL_route", []];
private _slow = false;		// on the way to the patrol, often in narrow water
private _index = _ship getVariable ["NIC_PATROL_index", 0];
if (_index < count _route) then {
	private _way = _ship getVariable ["NIC_PATROL_way", []];
	private _to = _route select _index;
	if (_way isNotEqualTo []) then {
		_to = _way select 0;
		_slow = _ship getVariable ["NIC_PATROL_narrow", true];
	};
	private _from = _ship getVariable ["NIC_PATROL_legStart", _to];
	private _len = _from distance2D _to;
	_aim = +_to;
	if (_len > 1) then {
		private _ux = ((_to select 0) - (_from select 0)) / _len;
		private _uy = ((_to select 1) - (_from select 1)) / _len;
		private _along = ((_pos select 0) - (_from select 0)) * _ux + ((_pos select 1) - (_from select 1)) * _uy;
		_along = ((_along max 0) + 700) min _len;
		_aim = [(_from select 0) + _ux * _along, (_from select 1) + _uy * _along];
	};
};
private _course = (((_aim select 0) - (_pos select 0)) atan2 ((_aim select 1) - (_pos select 1)));
if (_index >= count _route) then {_course = _dir;};		// no route yet: straight on
private _error = (((_course + (_ship getVariable ["NIC_FLEET_avoid", 0])) - _dir + 900) % 360) - 180;

// Once per second: look around
if (time >= _nextCheck) then {
	_nextCheck = time + 1;
	([_ship, _course] call NIC_FLEET_fnc_avoid) params ["_avoid", "_avoidSpeed"];		// other ships
	_ship setVariable ["NIC_FLEET_avoid", _avoid];
	_ship setVariable ["NIC_FLEET_avoidSpeed", _avoidSpeed];

	// on the way to the patrol slow only near land and before a turning point
	if (!isNil "NIC_PATROL_grid") then {
		private _way = _ship getVariable ["NIC_PATROL_way", []];
		_ship setVariable ["NIC_PATROL_narrow", _way isNotEqualTo [] && {_pos distance2D (_way select 0) < 900 || {([_pos, 700] call NIC_PATROL_fnc_coastDist) < 700}}];
	};

	// Shallow water ahead, along the curve the ship is on: braking distance plus the bow
	([_ship] call NIC_PATROL_fnc_draft) params ["", "_stop", "_room"];
	_danger = false;
	private _reach = _room + 60 + _speed * _speed / 2;
	for "_d" from _room to _reach step 40 do {
		private _a = _dir + (((_rate * _d / (_speed max 3)) max -60) min 60);
		if (getTerrainHeightASL [(_pos select 0) + _d * sin _a, (_pos select 1) + _d * cos _a] > -_stop) exitWith {_danger = true;};
	};

	// Big turn: the short way round, or the other one if there is no room for the turning circle. The choice stays until
	// the turn is almost done, otherwise the ship swings between both sides
	if (abs _error <= 60) then {_side = 0;} else {
		if (_side == 0) then {
			private _order = _ship getVariable ["NIC_PATROL_cruise", NIC_PATROL_speed];
			if (_slow) then {_order = _order min 25;};
			private _circle = 2 * (_order / 3.6 * 0.6) / rad NIC_PATROL_turnRate;		// diameter
			private _fnc_free = {
				private _s = _this;
				([30, 60, 90, 120] findIf {
					private _dist = _circle * sin _x + _room;
					private _a = _dir + _s * _x;
					getTerrainHeightASL [(_pos select 0) + _dist * sin _a, (_pos select 1) + _dist * cos _a] > -_stop - 2
				}) < 0
			};
			private _short = [-1, 1] select (_error > 0);
			_side = [_short, -_short] select (!(_short call _fnc_free) && {(-_short) call _fnc_free});
		};
	};
};
if (_side != 0 && {_side * _error < 0}) then {_error = 180 * _side;};
private _paused = (_ship getVariable ["NIC_PATROL_pause", 0]) > 0 || {(_ship getVariable ["NIC_SERVICE_state", ""]) == "service"} || {_ship getVariable ["NIC_SERVICE_halt", false]} || {(_ship getVariable ["NIC_FLEET_stop", 0]) > 0};
if (_paused) then {_error = 0;};
// sails straight away from targets which are too close for the CIWS (NIC HAFM Fleet Patch): [m/s, until]
(_ship getVariable ["NIC_HAFM_evade", [0, -1]]) params ["_evade", "_evadeUntil"];
if (time < _evadeUntil) then {_error = 0;} else {_evade = -1;};
// the ship fires its deck gun or launches a missile (NIC HAFM Fleet Patch): [turn rate, until]
(_ship getVariable ["NIC_HAFM_hold", [0, -1]]) params ["_holdRate", "_holdUntil"];
private _hold = time < _holdUntil;
// divers near the hull (NIC HAFM Fleet Patch): keep moving on the route, at least 20 km/h, also while the guns fire
private _alarm = time < (_ship getVariable ["NIC_HAFM_diverAlarm", -1]);
if (_alarm && {_holdRate == 0}) then {_hold = false;};

private _max = NIC_PATROL_turnRate;
private _wanted = ((_error * 0.08) max -_max) min _max;
if (_hold) then {_wanted = (_holdRate max -_max) min _max;};
private _change = _max * ([0.2, 0.6] select _hold) * _dt;
_rate = _rate + (((_wanted - _rate) max -_change) min _change);

// Down to 60 % of the speed in tight turns, 0.4 m/s2
private _top = getNumber (configOf _ship >> "maxSpeed");
private _cruise = ((_ship getVariable ["NIC_PATROL_cruise", NIC_PATROL_speed]) min ([_top, 60] select (_top <= 0))) / 3.6;
private _wantedSpeed = _cruise * (1 - 0.4 * ((abs _error / 90) min 1));
if (_slow) then {_wantedSpeed = _wantedSpeed min 7;};
if (_ship getVariable ["NIC_PATROL_busy", false]) then {_wantedSpeed = _cruise * 0.6;};
if (_paused) then {_wantedSpeed = 0;};
_wantedSpeed = _wantedSpeed min (_ship getVariable ["NIC_FLEET_avoidSpeed", 1e6]);
// somebody asked the ship to slow down, e.g. for a drone which can not catch up: [m/s, until]
(_ship getVariable ["NIC_PATROL_limit", [0, -1]]) params ["_limit", "_limitUntil"];
if (time < _limitUntil) then {_wantedSpeed = _wantedSpeed min _limit;};
if (_evade >= 0) then {_wantedSpeed = _evade min (_ship getVariable ["NIC_FLEET_avoidSpeed", 1e6]);};
if (_alarm) then {_wantedSpeed = _wantedSpeed max (5.6 min (_ship getVariable ["NIC_FLEET_avoidSpeed", 1e6]));};
private _real = velocityModelSpace _ship select 1;
if (_real < _speed - 3) then {_speed = _real max 0;};		// something holds the ship
private _brake = [0.4, 1] select _hold;
if (_danger) then {_wantedSpeed = 0; _brake = 1;};		// stops and turns on the spot until the water ahead is free
if (time < (_ship getVariable ["NIC_PATROL_astern", 0])) then {
	([_ship] call NIC_PATROL_fnc_draft) params ["", "_stop", "_room"];
	private _behind = [(_pos select 0) - (_room + 60) * sin _dir, (_pos select 1) - (_room + 60) * cos _dir];
	_wantedSpeed = [-3, 0] select (getTerrainHeightASL _behind > -_stop);
	_rate = 0;
};
_ship setVariable ["NIC_PATROL_order", _wantedSpeed * 3.6];
_speed = _speed + (((_wantedSpeed - _speed) max (-_brake * _dt)) min (0.4 * _dt));

private _vel = velocity _ship;
_ship setVelocity [_speed * sin _dir, _speed * cos _dir, (_vel select 2) * (1 - 0.3 * _dt)];

// Pitch and roll: kept upright
[_ship, NIC_PATROL_spin, NIC_PATROL_spin * rad _rate] call NIC_HAFM_fnc_level;
_ship setVariable ["NIC_PATROL_steer", [time, _rate, _speed, _nextCheck, _side, _dir, _score, _danger]];
