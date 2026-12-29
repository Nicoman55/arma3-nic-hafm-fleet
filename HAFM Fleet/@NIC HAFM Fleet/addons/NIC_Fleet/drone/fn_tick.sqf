/*
	Drone operation of a ship, once per second.
	[ship] call NIC_DRONE_fnc_tick
*/
params ["_ship"];
private _now = time;
if (_now - (_ship getVariable ["NIC_DRONE_lastTick", -1]) < 0.5) exitWith {};		// game paused
private _dt = (_now - (_ship getVariable ["NIC_DRONE_lastTick", _now])) min 5;
_ship setVariable ["NIC_DRONE_lastTick", _now];

// flight height of this ship, new every day at 3 AM
date params ["", "_month", "_dayOfMonth", "_hour"];
private _day = _month * 31 + _dayOfMonth - ([0, 1] select (_hour < 3));
if ((_ship getVariable ["NIC_DRONE_height", -1]) < 0 || {_day != (_ship getVariable ["NIC_DRONE_day", _day])}) then {
	private _min = NIC_DRONE_heightMin min NIC_DRONE_heightMax;
	private _height = _min + random (abs (NIC_DRONE_heightMax - NIC_DRONE_heightMin));
	_ship setVariable ["NIC_DRONE_height", _height];
	["HEIGHT", format ["the drones fly at %1 m", _height toFixed 0], true] call NIC_DRONE_fnc_log;
	{
		private _new = _height + 8 * ((_x getVariable ["NIC_DRONE_id", 0]) % 6);
		_x setVariable ["NIC_DRONE_height", _new];
		_x flyInHeight _new;
		_x setVariable ["NIC_DRONE_fly", _new];
	} forEach (_ship getVariable ["NIC_DRONE_list", []]);
};
_ship setVariable ["NIC_DRONE_day", _day];

private _recall = _ship getVariable ["NIC_DRONE_recall", false];
private _service = (_ship getVariable ["NIC_SERVICE_state", ""]) != "" || {_ship getVariable ["NIC_SERVICE_back", false]};		// to the tanker, there or on the long way back: no launches
private _waiting = _ship getVariable ["NIC_DRONE_waiting", []];
private _shipSpeed = vectorMagnitude velocity _ship;
private _slowFor = -1;		// drone which can not catch up
private _takeOver = _ship getVariable ["NIC_DRONE_takeOver", []];		// positions for the next launches

{
	private _drone = _x;
	private _id = _drone getVariable ["NIC_DRONE_id", 0];
	private _pos = getPosWorld _drone;
	private _air = _now - (_drone getVariable ["NIC_DRONE_start", _now]);
	private _search = _drone getVariable ["NIC_DRONE_search", []];		// sent to a sector (fn_search): no leash, no replacement
	private _searching = _search isNotEqualTo [];

	if (!alive _drone) then {
		// shot down or crashed
		private _wait = [1800, 30] call NIC_DRONE_fnc_byDifficulty;
		NIC_FLEET_stats set [2, (NIC_FLEET_stats select 2) + 1];
		if (!_searching) then {_waiting pushBack [_now + _wait, _pos];};
		_ship setVariable ["NIC_DRONE_list", (_ship getVariable ["NIC_DRONE_list", []]) - [_drone]];
		{deleteMarkerLocal format [_x, _id];} forEach ["NIC_DRONE_dot%1", "NIC_DRONE_line%1"];
		["LOST", format ["D%1 after %2 min, %3", _id, (_air / 60) toFixed 1, [format ["replacement in %1 s", _wait toFixed 0], "it was searching, no replacement"] select _searching], true] call NIC_DRONE_fnc_log;
		[{deleteVehicle _this;}, _drone, 120] call CBA_fnc_waitAndExecute;
	} else {
		// battery
		// players do not notice: bigger than normal, Arma's own battery lasts 32 minutes
		private _life = NIC_DRONE_battery;
		if (_life <= 0) then {_life = 32 * ([1.5, 5] call NIC_DRONE_fnc_byDifficulty);};
		_drone setFuel ((1 - _air / (_life * 60)) max 0);
		private _fuel = fuel _drone;
		private _use = (1 - _fuel) / (_air max 1);		// average per second
		private _dist = _pos distance2D _ship;
		private _state = _drone getVariable ["NIC_DRONE_state", "patrol"];
		private _roam = _drone getVariable ["NIC_DRONE_roam", false];
		if (_searching && {_pos distance2D (_search select 0) < (_search select 1) + 500}) then {_search set [2, (_search select 2) - _dt * timeMultiplier];};
		if (_roam && {_fuel < 0.03 || {damage _drone > 0.6}}) exitWith {
			[_drone, false] call NIC_DRONE_fnc_remove;
			["GONE", format ["D%1: battery empty, its ship is at the tanker", _id], true] call NIC_DRONE_fnc_log;
		};

		if (_now >= (_drone getVariable ["NIC_DRONE_nextLog", 0])) then {
			_drone setVariable ["NIC_DRONE_nextLog", _now + 60];
			["FLY", format ["D%1|%2|%11|air=%3 min|battery=%4 %5|lasts=%6 min|height=%7|speed=%8|ship=%9 m|goal=%10 m", _id, _state, (_air / 60) toFixed 1,
				(_fuel * 100) toFixed 1, "%", [((1 / (_use * 60)) min 9999) toFixed 0, "?"] select (_use <= 0 || {_air < 30}),
				((getPosATL _drone select 2) min (getPosASL _drone select 2)) toFixed 0, (speed _drone) toFixed 0, _dist toFixed 0,
				(_pos distance2D (_drone getVariable ["NIC_DRONE_goal", _pos])) toFixed 0,
				["script", "AI"] select ((_drone getVariable ["NIC_DRONE_script", []]) isEqualTo [])]] call NIC_DRONE_fnc_log;
		};

		// does it move?
		(_drone getVariable ["NIC_DRONE_moved", [_pos, _now]]) params ["_oldPos", "_oldTime"];
		if (_pos distance _oldPos > 30) then {
			_oldTime = _now;
			_drone setVariable ["NIC_DRONE_moved", [_pos, _now]];
		};

		if (_state != "return" && {!_roam}) then {
			// way home: the drone flies 60 km/h, the ship slows down to 10 km/h for it. 3 minutes and 5 % in reserve
			private _need = _use * (_dist / 12 + 180) + 0.05;
			private _why = "";
			if (_searching && {_state == "patrol"} && {(_search select 2) <= 0}) then {_why = "search is over";};
			if (_recall) then {_why = "recall";};
			if (_air > 60 && {_fuel < _need}) then {_why = "battery low";};
			if (damage _drone > 0.2 || {((getAllHitPointsDamage _drone) param [2, []]) findIf {_x > 0.3} >= 0}) then {_why = "damaged";};
			if (_why != "") then {
				if (_state == "watch") then {
					// the supporter takes over the target
					private _s = (_ship getVariable ["NIC_DRONE_list", []]) findIf {alive _x && {(_x getVariable ["NIC_DRONE_state", ""]) == "support"} && {(_x getVariable ["NIC_DRONE_lead", objNull]) == _drone}};
					if (_s >= 0) then {
						private _heir = (_ship getVariable ["NIC_DRONE_list", []]) select _s;
						{_heir setVariable [_x, _drone getVariable _x];} forEach ["NIC_DRONE_target", "NIC_DRONE_spot", "NIC_DRONE_targetSeen", "NIC_DRONE_watchTime", "NIC_DRONE_watchLast", "NIC_DRONE_searching", "NIC_DRONE_lastReport", "NIC_DRONE_nextReport"];
						_heir setVariable ["NIC_DRONE_state", "watch"];
						["WATCH", format ["D%1 takes over the target from D%2", _heir getVariable ["NIC_DRONE_id", 0], _id], true] call NIC_DRONE_fnc_log;
					};
				};
				_drone setVariable ["NIC_DRONE_state", "return"];
				_drone setVariable ["NIC_DRONE_overLand", false];
				if (!_recall && {!_searching}) then {_takeOver pushBack _pos;};
				_drone setVariable ["NIC_DRONE_goalTime", -100];
				_state = "return";
				["RETURN", format ["D%1: %2 (%3 %4 after %5 min, %6 m to the ship)", _id, _why, (_fuel * 100) toFixed 0, "%", (_air / 60) toFixed 1, _dist toFixed 0], true] call NIC_DRONE_fnc_log;
			};
		};

		private _height = _drone getVariable ["NIC_DRONE_height", 300];
		private _goal = _drone getVariable ["NIC_DRONE_goal", _pos];
		private _goalAge = _now - (_drone getVariable ["NIC_DRONE_goalTime", _now]);
		private _gone = false;

		if (_state == "return") then {
			if (_dist < 150) then {
				[_drone, true] call NIC_DRONE_fnc_remove;
				_gone = true;
				["BACK", format ["D%1 is back on board, %2 in stock", _id, _ship getVariable ["NIC_DRONE_stock", 0]], true] call NIC_DRONE_fnc_log;
			} else {
				// would the battery last for the way at this speed of the ship?
				private _seconds = _dist / ((16 - _shipSpeed) max 0.5);
				if (_shipSpeed > 3 && {_dist > 400} && {_seconds > (_fuel / (_use max 0.00001)) - 90 || {_seconds > 600}}) then {_slowFor = _id;};
				// the ship moves, so aim at it again and again, a little ahead
				if (_goalAge > 5) then {
					private _ahead = getPosWorld _ship vectorAdd ((velocity _ship) vectorMultiply ((_dist / 25) min 60));
					[_drone, _ahead, [_height, 100] select (_dist < 800), "FULL"] call NIC_DRONE_fnc_flyTo;
				};
			};
		} else {
			if (_state != "patrol") exitWith {[_ship, _drone] call NIC_DRONE_fnc_watch;};
			// measured to where the ship will be soon, so scouts ahead are fine and stragglers are called early
			private _soon = getPosWorld _ship vectorAdd ((velocity _ship) vectorMultiply ((_dist / 16) min 180));
			if (!_roam && {!_searching} && {_pos distance2D _soon > NIC_DRONE_leash}) then {
				if (_now - (_drone getVariable ["NIC_DRONE_leashTime", -100]) > 90) then {
					_drone setVariable ["NIC_DRONE_leashTime", _now];
					_drone setVariable ["NIC_DRONE_overLand", false];
					[_drone, [_ship, 1000, _drone] call NIC_DRONE_fnc_patrolPos, _height, "FULL"] call NIC_DRONE_fnc_flyTo;
					["LEASH", format ["D%1 is %2 m away, back to the ship", _id, _dist toFixed 0]] call NIC_DRONE_fnc_log;
				};
			} else {
				if (_pos distance2D _goal < 200 || {_goalAge > 600}) then {
					[_drone, [_ship, _drone] call NIC_DRONE_fnc_nextGoal, _height] call NIC_DRONE_fnc_flyTo;
				};
			};
		};

		if (!_gone && {_now - _oldTime > 60}) then {
			[_drone, !_roam] call NIC_DRONE_fnc_remove;
			_gone = true;
			["STUCK", format ["D%1 did not move for 60 s (%2, height %3 m), back into the stock", _id, _state, (_pos select 2) toFixed 0], true] call NIC_DRONE_fnc_log;
		};
		if (!_gone) then {[_drone] call NIC_DRONE_fnc_draw;};
	};
} forEach +(_ship getVariable ["NIC_DRONE_list", []]);

// eyes, every 2 seconds
private _look = _now - (_ship getVariable ["NIC_DRONE_lastLook", _now - 2]);
if (_look >= 1.9) then {
	_ship setVariable ["NIC_DRONE_lastLook", _now];
	[_look min 5, _ship] call NIC_DRONE_fnc_eyes;
	if (round NIC_HAFM_gunDifficulty >= 7) then {[_ship] call NIC_DRONE_fnc_share;};
	if (!_recall) then {[_ship] call NIC_DRONE_fnc_assign;};
};

// slow down for a drone which would not make it (the patrol mod reads this)
if (_slowFor >= 0 && {!_service}) then {
	if (_now > ((_ship getVariable ["NIC_PATROL_limit", [0, -1]]) select 1)) then {
		["WAIT", format ["the ship slows down for D%1", _slowFor], true] call NIC_DRONE_fnc_log;
	};
	_ship setVariable ["NIC_PATROL_limit", [2.8, _now + 20]];
};

if (_recall) exitWith {_ship setVariable ["NIC_DRONE_waiting", []];};
if (_service) exitWith {};

// replacements which are ready now: search where the last one died
{
	_x params ["_ready", "_where"];
	if (_now >= _ready) then {
		_takeOver pushBack _where;
		_waiting set [_forEachIndex, -1];
	};
} forEach _waiting;
_waiting = _waiting - [-1];
_ship setVariable ["NIC_DRONE_waiting", _waiting];

// ordered to search a sector: extra drones, they do not count as patrol
private _orders = _ship getVariable ["NIC_DRONE_searchOrders", []];
if (_orders isNotEqualTo []) then {
	if ((_ship getVariable ["NIC_DRONE_stock", 0]) < 1) exitWith {_ship setVariable ["NIC_DRONE_searchOrders", []];};
	if (_now < (_ship getVariable ["NIC_DRONE_nextLaunch", 0])) exitWith {};
	_ship setVariable ["NIC_DRONE_nextLaunch", _now + 10];
	private _order = _orders deleteAt 0;
	private _searcher = [_ship, (_order select 0) getPos [(_order select 1) * sqrt random 1, random 360]] call NIC_DRONE_fnc_launch;
	_searcher setVariable ["NIC_DRONE_search", _order];
};

// launch, one every 10 seconds
private _onPatrol = {(_x getVariable ["NIC_DRONE_state", ""]) != "return" && {(_x getVariable ["NIC_DRONE_search", []]) isEqualTo []}} count (_ship getVariable ["NIC_DRONE_list", []]);
if (_onPatrol + count _waiting < (_ship getVariable ["NIC_DRONE_air", round NIC_DRONE_maxAir]) && {_now >= (_ship getVariable ["NIC_DRONE_nextLaunch", 0])}) then {
	if ((_ship getVariable ["NIC_DRONE_stock", 0]) > 0) then {
		_ship setVariable ["NIC_DRONE_nextLaunch", _now + 10];
		private _goal = [];
		if (_takeOver isNotEqualTo []) then {_goal = _takeOver deleteAt 0;};
		if (_goal isEqualTo [] || {_goal distance2D _ship > NIC_DRONE_leash}) then {_goal = [];};
		[_ship, _goal] call NIC_DRONE_fnc_launch;
	} else {
		if !(_ship getVariable ["NIC_DRONE_emptyTold", false]) then {
			_ship setVariable ["NIC_DRONE_emptyTold", true];
			["EMPTY", "no drones left on board", true] call NIC_DRONE_fnc_log;
		};
	};
};
_ship setVariable ["NIC_DRONE_takeOver", _takeOver];
