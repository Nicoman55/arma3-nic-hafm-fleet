/*
	NIC HAFM Fleet Patch - cruise missile against an armored attacker or attacking artillery.
	Runs once per second as long as there are attackers. First hit + reaction time (30 s at difficulty 0, 5 s at 7) without the attacker
	being destroyed: fire. Targets reported by drones come from fn_decide.sqf. One missile at a time, at most 2 per attacker. Conditions: spotted, 1200 m (closer they fly over the target, measured 28.12.2026) - 100 km (HAFM lets them fly 480 s, about 120 km), no friends or civilians
	within 200 m of the target. HAFM's launch needs a ship below 5 km/h and an open hatch.
*/
params ["_ship"];
private _list = _ship getVariable ["NIC_HAFM_attackers", createHashMap];
{
	_y params ["_veh", "", "_lastHit", "", "", ["_isReport", false]];
	if (!alive _veh || {((crew _veh) findIf {alive _x}) < 0} || {time - _lastHit > ([300, 60] select _isReport)}) then {_list deleteAt _x};
} forEach +_list;
private _cmd = effectiveCommander _ship;
private _silo = (_ship getVariable ["Silo Status", [0]]) select 0;
if (!alive _ship || {!local _ship} || {count _list == 0} || {_silo < 1} || {!alive _cmd}) exitWith {_ship setVariable ["NIC_HAFM_striking", false]};
[NIC_HAFM_fnc_strike, [_ship], 1] call CBA_fnc_waitAndExecute;
if (_ship getVariable ["NIC_HAFM_launching", false] || {time < (_ship getVariable ["NIC_HAFM_diverAlarm", -1])} || {isPlayer _cmd} || {isPlayer driver _ship}) exitWith {};

private _grp = group _cmd;
private _side = side _grp;
private _reaction = [30, 5] call NIC_HAFM_fnc_gunLevel;
private _reserve = [1, 0] select (round NIC_HAFM_gunDifficulty >= 7);		// kept for self defence
private _selfDefense = _ship getVariable ["NIC_HAFM_selfDefense", false];		// only those who hit the ship
private _reports = _ship getVariable ["NIC_HAFM_reports", createHashMap];
// at reported targets one missile per 30 min (difficulty 0) ... 2 min (7), whoever hits the ship gets the answer at once
private _rested = time - (_ship getVariable ["NIC_HAFM_lastReportStrike", -10000]) > ([1800, 120] call NIC_HAFM_fnc_gunLevel);
private _flying = false;
private _cands = [];
{
	_y params ["_veh", "_first", "", "_fired", "_launched", ["_isReport", false]];
	private _d = _ship distance2D _veh;
	if (_launched >= 0) then {
		private _seen = _veh getVariable ["NIC_HAFM_strikeSeen", -1];
		if (time - _launched < 12 || {_seen > _launched && {time - _seen < 4}} || {_seen < _launched && {time - _launched < 40 + _d / 100}}) then {_flying = true};
	};
	if (_fired < 2 && {!_isReport || {!_selfDefense && {_silo > _reserve} && {_rested} && {([_ship, getPosASL _veh] call NIC_HAFM_fnc_place) select 1} && {(_veh getVariable ["NIC_HAFM_strikeBy", [_ship, 0]]) params ["_by", "_until"]; _by == _ship || {time > _until}}}} && {time - _first >= _reaction} && {_d > (missionNamespace getVariable ["NIC_HAFM_strikeMin", 1200])} && {_d < 100000}) then {_cands pushBack [_d, _x, _veh]};
} forEach _list;
if (_flying || {_cands isEqualTo []}) exitWith {};
private _spotters = [_ship, _grp] call NIC_HAFM_fnc_spotters;
_cands = _cands select {
	private _t = _x select 2;
	private _report = _reports getOrDefault [_x select 1, []];
	((_report isNotEqualTo [] && {time - (_report select 2) < 15}) || {(_spotters findIf {_x knowsAbout _t >= 1.5}) >= 0})
	&& {((_t nearEntities [["CAManBase", "LandVehicle", "Ship", "Air"], 200]) findIf {
		private _men = (crew _x) select {alive _x};
		_men isNotEqualTo [] && {_side getFriend (side group (_men select 0)) >= 0.6}
	}) < 0}
};
if (_cands isEqualTo []) exitWith {};
_cands sort true;
(_cands select 0) params ["_d", "_key", "_target"];

_ship setVariable ["NIC_HAFM_launching", true];
_target setVariable ["NIC_HAFM_strikeBy", [_ship, time + 40 + _d / 100]];		// other ships take another target meanwhile (joint attack at level 7)
_ship animateDoor ["hatch1L", 1];
[_ship, "STRIKE", format ["cruise missile ordered at %1 %2 m, ship %3 km/h, %4 missiles left", typeOf _target, round _d, round speed _ship, _silo], true] call NIC_HAFM_fnc_gunLog;
[{
	params ["_args", "_handle"];
	_args params ["_ship", "_target", "_entry", "_start", "_silo", "_fired", "_lastAlert", "_warned"];
	private _end = "";
	if (!alive _ship) then {_end = "ship sunk"};
	if (_end == "") then {[_ship] call NIC_HAFM_fnc_hold};
	if (_end == "" && {_fired < 0}) then {
		if (!alive _target) then {_end = "target destroyed before the launch"};
		if (_end == "" && {time - _start > 60}) then {_end = format ["not ready in 60 s (%1 km/h, hatch %2)", round speed _ship, _ship doorPhase "hatch1L"]};
		// at least 4 s between order and launch, so players near the target are warned about 5 s earlier (Chris, 28.12.2026)
		if (_end == "" && {time - _lastAlert >= 1}) then {
			_args set [6, time];
			[_ship, _target, (4 - (time - _start)) max 1, _warned] call NIC_HAFM_fnc_cruiseOrder;
		};
		if (_end == "" && {time - _start >= 4} && {abs speed _ship < 4.9} && {_ship doorPhase "hatch1L" == 1}) then {
			// After the climb the missile glides down to its first waypoint without an engine. Straight at a target more than about 10 km away the
			// slope is so flat that it runs out of speed on the way (measured 27.12.2026), so it gets a waypoint 5 km ahead to come down first
			private _wps = [[ASLToAGL getPosASL _target, true]];
			if (_ship distance2D _target > 8000) then {
				private _p = _ship getPos [5000, _ship getDir _target];
				_wps = [[[_p select 0, _p select 1, 0], true]] + _wps;
			};
			_ship setVariable ["Cruise Waypoints", _wps, true];
			_ship setVariable ["NIC_HAFM_cruiseTarget", _target, true];
			_ship setVariable ["NIC_HAFM_orderPos", [getPosASL _target, time]];
			_ship setVariable ["NIC_HAFM_cruiseStrike", true, true];
			["HAFM_CruiseFire", [_ship]] call CBA_fnc_serverEvent;
			_args set [5, time];
			_entry set [3, (_entry select 3) + 1];
			_entry set [4, time];
			if (!isNil "NIC_FLEET_stats") then {NIC_FLEET_stats set [1, (NIC_FLEET_stats select 1) + 1]};
			if (count _entry > 5) then {_ship setVariable ["NIC_HAFM_lastReportStrike", time]};
		};
	};
	if (_end == "" && {_fired >= 0} && {time - _fired > 3}) then {		// steady until the missile is well clear
		private _left = (_ship getVariable ["Silo Status", [0]]) select 0;
		_end = [format ["missile away after %1 s, %2 left", round (_fired - _start), _left], "HAFM did not launch"] select (_left >= _silo);
	};
	if (_end == "") exitWith {};
	[_handle] call CBA_fnc_removePerFrameHandler;
	[_ship, _target, -1, _warned] call NIC_HAFM_fnc_cruiseOrder;
	_ship animateDoor ["hatch1L", 0];
	_ship setVariable ["NIC_HAFM_launching", false];
	[_ship, "STRIKE", _end] call NIC_HAFM_fnc_gunLog;
}, 0, [_ship, _target, _list get _key, time, _silo, -1, -10, []]] call CBA_fnc_addPerFrameHandler;
