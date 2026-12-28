/*
	Once per second and ship: marker, waypoint reached, enemy contact, stuck ship, log.
	[ship] call NIC_PATROL_fnc_monitor
*/
params ["_ship"];
private _id = _ship getVariable ["NIC_FLEET_id", 0];
private _route = _ship getVariable ["NIC_PATROL_route", []];
private _marks = hasInterface && {NIC_FLEET_markers};
private _service = _ship getVariable ["NIC_SERVICE_state", ""];		// "", planning, travel, service
private _role = _ship getVariable ["NIC_FLEET_role", ""];		// "", tanker, guard
private _halt = _ship getVariable ["NIC_SERVICE_halt", false];
private _shipMarker = format ["NIC_FLEET_ship%1", _id];
if (_marks) then {
	if (markerShape _shipMarker == "") then {
		createMarkerLocal [_shipMarker, getPosWorld _ship];
		_shipMarker setMarkerTypeLocal "mil_triangle";
		_shipMarker setMarkerColorLocal "ColorEAST";
	};
	_shipMarker setMarkerPosLocal getPosWorld _ship;
	_shipMarker setMarkerDirLocal getDir _ship;
	private _left = _ship getVariable ["NIC_PATROL_pause", 0];
	private _stop = _ship getVariable ["NIC_FLEET_stop", 0];
	_shipMarker setMarkerTextLocal format ["%5 %1, %2 of %4 km/h%3%6", getText (configOf _ship >> "displayName"), (speed _ship) toFixed 0,
		["", format [", pause %1 h", (_left / 3600) toFixed 1]] select (_left > 0), (_ship getVariable ["NIC_PATROL_order", 0]) toFixed 0, _id,
		switch (true) do {
			case (_service == "travel"): {", to the tanker"};
			case (_service == "service"): {format [", service, %1 h left", ((_ship getVariable ["NIC_SERVICE_left", 0]) / 3600) toFixed 2]};
			case (_halt): {", waits for a ship"};
			case (_role == "guard"): {", guards the tanker"};
			case (_stop > 0): {format [", ENGAGES, up to %1 h", (_stop / 3600) toFixed 1]};
			default {""};
		}];
};
if (_ship getVariable ["NIC_PATROL_busy", false] || {_route isEqualTo []} || {!(_ship getVariable ["NIC_PATROL_on", false])}) exitWith {};
// small boats still have the 12 litre tank of Arma: empty after 20 to 25 minutes, then the crew leaves the ship. The big ships have real
// tanks since Fleet Patch v0.21 and go to the tanker below a quarter, the last 5 % are never used up
if (local _ship && {alive _ship}) then {
	if (getNumber (configOf _ship >> "fuelCapacity") < 1000) then {
		if (fuel _ship < 0.9) then {_ship setFuel 1;};
	} else {
		if (fuel _ship < 0.05) then {_ship setFuel 0.05;};
	};
};

if (!alive _ship || {!alive driver _ship} || {!canMove _ship}) exitWith {
	["END", format ["the ship is destroyed, immobile or has no driver (alive %1, driver %2, can move %3, fuel %4, damage %5)", alive _ship, alive driver _ship, canMove _ship, (fuel _ship) toFixed 2, (damage _ship) toFixed 2], true, _ship] call NIC_PATROL_fnc_log;
	_ship setVariable ["NIC_PATROL_auto", false];
	_ship setVariable ["NIC_PATROL_on", false];
};

private _index = _ship getVariable ["NIC_PATROL_index", 0];
private _target = _route select _index;
private _way = _ship getVariable ["NIC_PATROL_way", []];	// turning points before the waypoint
private _onWay = _way isNotEqualTo [];
if (_onWay) then {_target = _way select 0;};
private _pos = getPosWorld _ship select [0, 2];
private _dist = _pos distance2D _target;

// trail on the map, one point per 100 m
private _trail = _ship getVariable ["NIC_PATROL_trail", []];
private _count = count _trail;
if (_marks && {_count < 2 || {_pos distance2D (_trail select [_count - 2, 2]) > 100}}) then {
	_trail append _pos;
	if (count _trail > 2000) then {_trail deleteRange [0, 2];};
	_ship setVariable ["NIC_PATROL_trail", _trail];
	if (count _trail >= 4) then {
		private _trailMarker = format ["NIC_FLEET_trail%1", _id];
		if (markerShape _trailMarker == "") then {
			createMarkerLocal [_trailMarker, _pos];
			_trailMarker setMarkerShapeLocal "POLYLINE";
			_trailMarker setMarkerColorLocal "ColorEAST";
		};
		_trailMarker setMarkerPolylineLocal _trail;
	};
};

// bow or side far out of the water
private _up = vectorUp _ship;
private _tilt = acos (((_up select 2) max -1) min 1);
if (_tilt > 10 && {time > (_ship getVariable ["NIC_PATROL_tiltLog", 0])}) then {
	_ship setVariable ["NIC_PATROL_tiltLog", time + 5];
	["TILT", format ["%1 degrees, pitch %2, height %3 m, depth %4 m, speed %5 km/h, fps %6", _tilt toFixed 0, (asin ((vectorDir _ship) select 2)) toFixed 0,
		((getPosASL _ship) select 2) toFixed 1, (-(getTerrainHeightASL _pos)) toFixed 0, (speed _ship) toFixed 0, diag_fps toFixed 0], false, _ship] call NIC_PATROL_fnc_log;
};

// log every 30 s
if (time >= (_ship getVariable ["NIC_PATROL_nextLog", 0])) then {
	_ship setVariable ["NIC_PATROL_nextLog", time + 30];
	private _from = _ship getVariable ["NIC_PATROL_legStart", _pos];
	private _len = _from distance2D _target;
	private _off = 0;
	if (_len > 1) then {
		_off = abs (((_target select 0) - (_from select 0)) * ((_from select 1) - (_pos select 1)) - ((_from select 0) - (_pos select 0)) * ((_target select 1) - (_from select 1))) / _len;
	};
	private _coast = "?";
	if (!isNil "NIC_PATROL_grid") then {_coast = ([_pos, 1000] call NIC_PATROL_fnc_coastDist) toFixed 0;};
	["SHIP", format ["W%1|dist=%2|speed=%3|dir=%4|bearing=%5|offLine=%6|coast=%7|depth=%8|pos=%9|tilt=%10|order=%11|player aboard=%12",
		_index + 1, _dist toFixed 0, (speed _ship) toFixed 0, (getDir _ship) toFixed 0, (_ship getDir _target) toFixed 0,
		_off toFixed 0, _coast, (-(getTerrainHeightASL _pos)) toFixed 0, _pos apply {round _x}, format ["%1, bow %2 deg", _tilt toFixed 1, (asin ((vectorDir _ship) select 2)) toFixed 1], (_ship getVariable ["NIC_PATROL_order", 0]) toFixed 0, player in crew _ship], false, _ship] call NIC_PATROL_fnc_log;
};

// enemy warships within 3 km: HAFM's own ship AI takes over. Not for small boats and submersibles, those are a job for the guns
private _side = side group _ship;
private _enemies = (_ship nearEntities [["Ship"], 3000]) select {
	alive _x && {!(_x isKindOf "Boat_F")} && {!(_x isKindOf "HAFM_Torpedo")} && {crew _x isNotEqualTo []} && {[_side, side group _x] call BIS_fnc_sideIsEnemy}
};
if (_role != "tanker" && {_enemies isNotEqualTo []}) exitWith {
	if !(_ship getVariable ["NIC_PATROL_contact", false]) then {
		_ship setVariable ["NIC_PATROL_contact", true];
		_ship setVariable ["NIC_PATROL_pause", 0];
		// hand the wheel over to the crew
		_ship setVariable ["NIC_PATROL_auto", false];
		{driver _ship enableAI _x;} forEach ["MOVE", "PATH"];
		["CONTACT", format ["%1 at %2 m, patrol interrupted", typeOf (_enemies select 0), (_ship distance2D (_enemies select 0)) toFixed 0], true, _ship] call NIC_PATROL_fnc_log;
	};
	_ship setVariable ["NIC_PATROL_contactTime", time];
};
if (_ship getVariable ["NIC_PATROL_contact", false]) exitWith {
	if (time - (_ship getVariable ["NIC_PATROL_contactTime", 0]) > 30) then {
		_ship setVariable ["NIC_PATROL_contact", false];
		["RESUME", "contact lost, back to the patrol", true, _ship] call NIC_PATROL_fnc_log;
		[_ship, _index] spawn NIC_PATROL_fnc_approach;
	};
};

if !(_ship getVariable ["NIC_PATROL_auto", false]) exitWith {};		// the way is still being planned
if (_role == "guard" && {_service == ""}) exitWith {[_ship] call NIC_SERVICE_fnc_escort;};

// pause, counted in in-game time
private _lastPass = _ship getVariable ["NIC_PATROL_lastPass", time];
_ship setVariable ["NIC_PATROL_lastPass", time];
if (_service == "service" || {_halt}) exitWith {
	_ship setVariable ["NIC_PATROL_best", _dist];
	_ship setVariable ["NIC_PATROL_bestTime", time];
	_ship setVariable ["NIC_PATROL_still", [_pos, time]];
};
private _stop = _service != "travel" && {_role == ""} && {!(_ship getVariable ["NIC_SERVICE_back", false])} && {[_ship, (time - _lastPass) * timeMultiplier] call NIC_FLEET_fnc_contactStop};		// has found something
private _pause = _ship getVariable ["NIC_PATROL_pause", 0];
if (_stop) exitWith {
	_ship setVariable ["NIC_PATROL_best", _dist];
	_ship setVariable ["NIC_PATROL_bestTime", time];
	_ship setVariable ["NIC_PATROL_still", [_pos, time]];
};
if (_pause > 0) exitWith {
	_pause = (_pause - (time - _lastPass) * timeMultiplier) max 0;
	_ship setVariable ["NIC_PATROL_pause", _pause];
	_ship setVariable ["NIC_PATROL_best", _dist];
	_ship setVariable ["NIC_PATROL_bestTime", time];
	_ship setVariable ["NIC_PATROL_still", [_pos, time]];
	if (_pause == 0) then {["PAUSE", format ["over, on to W%1", _index + 1], true, _ship] call NIC_PATROL_fnc_log;};
};

// reached, or passed by because the ship could not turn tightly enough
private _best = _ship getVariable ["NIC_PATROL_best", _dist];
private _radius = [NIC_PATROL_wpRadius, 200] select _onWay;
private _toTanker = _service == "travel" && {!_onWay} && {_index == count _route - 1};		// fn_tick of the service stops the ship there
private _reached = !_toTanker && {_dist <= _radius};
private _passed = !_reached && {!_toTanker} && {_best < _radius * 3} && {_dist > _best + 200};
if (_onWay && {_reached || _passed}) exitWith {
	_ship setVariable ["NIC_PATROL_legStart", _target];
	_way deleteAt 0;
	private _new = [_way select 0, _route select _index] select (_way isEqualTo []);
	_ship setVariable ["NIC_PATROL_best", _pos distance2D _new];
	_ship setVariable ["NIC_PATROL_bestTime", time];
};
if (_reached || _passed) exitWith {
	[["PASSED", "REACHED"] select _reached, format ["W%1 after %2 s, closest %3 m", _index + 1, (time - (_ship getVariable ["NIC_PATROL_legTime", time])) toFixed 0, (_best min _dist) toFixed 0], false, _ship] call NIC_PATROL_fnc_log;
	if (_index + 1 < count _route) then {
		[_ship, _index + 1] call NIC_PATROL_fnc_sailTo;
		[_ship, true] call NIC_PATROL_fnc_habits;
	} else {
		["DONE", "round finished, planning the next one", true, _ship] call NIC_PATROL_fnc_log;
		[_ship] spawn NIC_PATROL_fnc_newPatrol;
	};
};

// A long turn is no progress either: only stuck if the ship does not move, or after 5 minutes
private _still = _ship getVariable ["NIC_PATROL_still", [_pos, time]];
if (_pos distance2D (_still select 0) > 60) then {_ship setVariable ["NIC_PATROL_still", [_pos, time]];};

// no progress for 90 s: go astern if there is land ahead, then look for a new way
if (_dist < _best - 20) exitWith {
	_ship setVariable ["NIC_PATROL_best", _dist];
	_ship setVariable ["NIC_PATROL_bestTime", time];
};
private _noProgress = time - (_ship getVariable ["NIC_PATROL_bestTime", time]);
if (_noProgress > 300 || {_noProgress > 90 && {time - (_still select 1) > 90}}) then {
	["STUCK", format ["no progress to W%1 for %4 s (%2 m, %3 km/h), looking for a new way", _index + 1, _dist toFixed 0, (speed _ship) toFixed 0, _noProgress toFixed 0], true, _ship] call NIC_PATROL_fnc_log;
	_ship setVariable ["NIC_PATROL_best", _dist];
	_ship setVariable ["NIC_PATROL_bestTime", time];
	[_ship, _index] spawn {
		params ["_ship", "_index"];
		private _dir = getDir _ship;
		([_ship] call NIC_PATROL_fnc_draft) params ["", "_stop", "_room"];
		if ([_room - 20, _room + 30, _room + 90] findIf {getTerrainHeightASL (_ship getPos [_x, _dir]) > -_stop} >= 0) then {
			_ship setVariable ["NIC_PATROL_astern", time + 45];
			sleep 45;
		};
		if (_ship in NIC_FLEET_ships && {_ship getVariable ["NIC_PATROL_auto", false]}) then {[_ship, _index] call NIC_PATROL_fnc_approach;};
	};
};
