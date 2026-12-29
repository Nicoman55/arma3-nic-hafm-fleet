/*
	Which drone takes care of which target: the one which saw it, and the nearest other one as support.
	[ship] call NIC_DRONE_fnc_assign
*/
params ["_ship"];
private _now = time;
private _fnc_searches = {(_this getVariable ["NIC_DRONE_search", []]) isNotEqualTo []};		// drones sent to a sector and drones of the patrol do not help each other
private _free = (_ship getVariable ["NIC_DRONE_list", []]) select {alive _x && {(_x getVariable ["NIC_DRONE_state", ""]) == "patrol"}};
private _watching = (_ship getVariable ["NIC_DRONE_list", []]) select {alive _x && {(_x getVariable ["NIC_DRONE_state", ""]) == "watch"}};

{
	_x params ["_obj", "", "_seen", "_spot", "_spotted", "_kind", "_pause", "", "_by"];
	if (
		_spotted && {_now > _pause} && {_now - _seen < 10} && {_spot distance2D _ship < 7000 || {!isNull _by && {_by call _fnc_searches}} || {(_ship getVariable ["NIC_SERVICE_state", ""]) != ""} || {_ship getVariable ["NIC_SERVICE_back", false]}} && {_by in _free || {(_free findIf {(_x call _fnc_searches) isEqualTo (!isNull _by && {_by call _fnc_searches})}) >= 0}}
		&& {_watching findIf {(_x getVariable ["NIC_DRONE_spot", [0, 0, 0]]) distance2D _spot < 500} < 0}
	) then {
		private _drone = _by;
		if !(_drone in _free) then {
			private _far = !isNull _by && {_by call _fnc_searches};
			private _list = (_free select {(_x call _fnc_searches) isEqualTo _far}) apply {[_x distance2D _spot, _x getVariable ["NIC_DRONE_id", 0], _x]};
			_list sort true;
			_drone = (_list select 0) select 2;
		};
		_free = _free - [_drone];
		_watching pushBack _drone;
		{_drone setVariable _x;} forEach [
			["NIC_DRONE_state", "watch"], ["NIC_DRONE_overLand", false], ["NIC_DRONE_target", _obj], ["NIC_DRONE_spot", _spot], ["NIC_DRONE_targetSeen", _now],
			["NIC_DRONE_watchTime", 0], ["NIC_DRONE_watchLast", _now], ["NIC_DRONE_searching", false], ["NIC_DRONE_lastReport", ""], ["NIC_DRONE_nextReport", _now + 4]
		];
		["WATCH", format ["D%1 has spotted something (%2) and stays with it", _drone getVariable ["NIC_DRONE_id", 0], _kind], true] call NIC_DRONE_fnc_log;
	};
} forEach (_ship getVariable ["NIC_DRONE_contacts", []]);

// one supporter for each
{
	private _lead = _x;
	private _has = (_ship getVariable ["NIC_DRONE_list", []]) findIf {alive _x && {(_x getVariable ["NIC_DRONE_state", ""]) == "support"} && {(_x getVariable ["NIC_DRONE_lead", objNull]) == _lead}};
	private _far = _lead call _fnc_searches;
	private _helpers = _free select {(_x call _fnc_searches) isEqualTo _far};
	if (_has < 0 && {_helpers isNotEqualTo []}) then {
		private _spot = _lead getVariable ["NIC_DRONE_spot", getPosWorld _lead];
		private _list = _helpers apply {[_x distance2D _spot, _x getVariable ["NIC_DRONE_id", 0], _x]};
		_list sort true;
		private _drone = (_list select 0) select 2;
		_free = _free - [_drone];
		_drone setVariable ["NIC_DRONE_state", "support"];
		_drone setVariable ["NIC_DRONE_overLand", false];
		_drone setVariable ["NIC_DRONE_lead", _lead];
		["WATCH", format ["D%1 comes to help D%2", _drone getVariable ["NIC_DRONE_id", 0], _lead getVariable ["NIC_DRONE_id", 0]], true] call NIC_DRONE_fnc_log;
	};
} forEach _watching;
