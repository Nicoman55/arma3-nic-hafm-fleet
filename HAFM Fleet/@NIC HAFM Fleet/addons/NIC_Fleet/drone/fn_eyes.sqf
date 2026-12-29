/*
	The drones look around, every 2 seconds. Every target has a meter from 0 to 100 %, at 100 % it is spotted.
	It rises while a drone sees the target: faster if it is close, large, moving or firing. It falls when nobody sees it.

	Ship variable NIC_DRONE_contacts: [0 object, 1 meter, 2 last seen (time), 3 last position, 4 spotted, 5 kind, 6 not again before (time), 7 number, 8 seen by]
	Every ship has its own contacts (ship variable), the list of possible targets is shared.
	[seconds since the last look, ship] call NIC_DRONE_fnc_eyes
*/
params ["_dt", "_ship"];
private _contacts = _ship getVariable ["NIC_DRONE_contacts", []];
private _now = time;
private _drones = (_ship getVariable ["NIC_DRONE_list", []]) select {alive _x};
private _memory = ([30, 1800] call NIC_DRONE_fnc_byDifficulty) + 30;
private _pace = [0.5, 2] call NIC_DRONE_fnc_byDifficulty;
private _info = [];

if (_now > (missionNamespace getVariable ["NIC_DRONE_targetsTime", -1])) then {
	NIC_DRONE_targetsTime = _now + 1.5;
	NIC_DRONE_targets = allUnits select {isNull objectParent _x && {[_x] call NIC_DRONE_fnc_isTarget}};
	NIC_DRONE_targets append (vehicles select {(_x isKindOf "AllVehicles") && {!(_x in NIC_FLEET_ships)}
		// unmanned vehicles are targets as well, but no flying ones and no small drones
		&& {!unitIsUAV _x || {(getPosATL _x) select 2 < 3 && {((boundingBoxReal _x) select 2) > 3.5}}} && {[_x] call NIC_DRONE_fnc_isTarget}});
};
if (_drones isEqualTo [] && {_contacts isEqualTo []}) exitWith {};

{
	private _obj = _x;
	private _posASL = getPosASL _obj;
	private _near = _drones apply {[_x distance _obj, _x getVariable ["NIC_DRONE_id", 0], _x]};
	_near = _near select {(_x select 0) < 7000};
	private _isPlayer = _obj == vehicle player;
	if (_near isNotEqualTo []) then {
		([_obj] call NIC_DRONE_fnc_signature) params ["_range", "_kind", "_why"];
		_range = _range * NIC_DRONE_eyesight / 100;
		private _isMan = _obj isKindOf "CAManBase";
		private _flies = _obj isKindOf "Air" && {!isTouchingGround _obj};		// the camera looks down: only up to 300 m above the drone (Chris, 28.12.2026)
		private _firing = "FIRING" in _why;
		private _cover = if (_firing) then {[1, "", objNull]} else {[_obj] call NIC_DRONE_fnc_cover};
		_cover params ["_coverFactor", "_coverName", "_coverObj"];
		if (_coverFactor < 1) then {
			_range = _range * _coverFactor;
			_why pushBack _coverName;
		};
		_near sort true;

		// trees around a man: under the leaves he is hard to see from above, unless he fires
		private _trees = -1;
		private _quality = 0;
		private _by = objNull;
		private _bestInfo = [];
		{
			_x params ["_dist", "", "_drone"];
			if (_dist < _range && {!_flies || {(_posASL select 2) - ((getPosASL _drone) select 2) <= 300}}) then {
				private _eye = getPosASL _drone vectorAdd [0, 0, -0.5];
				private _points = if (_isMan) then {[eyePos _obj, aimPos _obj]} else {
					private _box = boundingBoxReal _obj;
					[aimPos _obj, _posASL vectorAdd [0, 0, ((_box select 1) select 2) max 1]]
				};
				private _ignore = _obj;
				if (_coverFactor < 1) then {		// the net or the roof is in the shorter distance already: look from above through it
					private _top = _posASL vectorAdd [0, 0, (((0 boundingBoxReal _obj) select 1) select 2) + 0.5];
					_points = [_top, _top];
					_ignore = _coverObj;
				};
				private _see = _points apply {[_drone, "VIEW", _ignore] checkVisibility [_eye, _x]};
				private _visible = ((selectMax _see) + ((_see select 0) + (_see select 1)) / 2) / 2;
				if (_trees < 0) then {
					_trees = 0;
					if (!_firing) then {_trees = count nearestTerrainObjects [_obj, ["TREE", "SMALL TREE", "BUSH", "FOREST"], [15, 10] select _isMan, false];};
				};
				private _reach = _range * _visible / (1 + ([0.03, 0.1] select _isMan) * _trees);
				private _q = 0;
				if (_visible > 0.05 && {_dist < _reach}) then {_q = 1 - _dist / _reach;};
				if (_q > _quality) then {_quality = _q; _by = _drone;};
				if (_isPlayer && {_bestInfo isEqualTo [] || {_q > (_bestInfo select 0)}}) then {
					_bestInfo = [_q, _drone getVariable ["NIC_DRONE_id", 0], _dist, _visible, _trees, _reach];
				};
			};
		} forEach _near;

		private _i = _contacts findIf {(_x select 0) == _obj};
		if (_i < 0 && {_quality > 0}) then {
			NIC_DRONE_contactNumber = NIC_DRONE_contactNumber + 1;
			_i = _contacts pushBack [_obj, 0, _now, _posASL, false, _kind, -1, NIC_DRONE_contactNumber, objNull];
		};
		private _meter = 0;
		if (_i >= 0) then {
			private _contact = _contacts select _i;
			_meter = _contact select 1;
			// left alone for a while after an observation
			if (_now < (_contact select 6)) then {_quality = 0; _meter = 0;};
			if (_quality > 0) then {
				_meter = (_meter + _dt * _pace * (4 + 26 * _quality)) min 100;
				_contact set [2, _now];
				_contact set [3, _posASL];
				_contact set [8, _by];
				if (_meter >= 100 && {!(_contact select 4)}) then {
					_contact set [4, true];
					["SPOTTED", format ["%1 (%2) by D%3 at %4 m, %5", _kind, _contact select 7, _by getVariable ["NIC_DRONE_id", 0], (_by distance _obj) toFixed 0, _why joinString ", "]] call NIC_DRONE_fnc_log;
				};
			} else {
				if !(_contact select 4) then {_meter = (_meter - 4 * _dt) max 0;};
			};
			_contact set [1, _meter];
		};
		if (_isPlayer) then {_info = [_meter, _range, _why, _bestInfo, (_near select 0) select 0, (_near select 0) select 1, _i >= 0 && {(_contacts select _i) select 4}];};
	};
} forEach NIC_DRONE_targets;

// forget: dead, or not seen for a long time
{
	_x params ["_obj", "_meter", "_seen", "", "_spotted", "", "_pause", "_number"];
	if (!alive _obj || {!_spotted && {_meter <= 0} && {_now > _pause}} || {_spotted && {_now - _seen > _memory} && {_now > _pause}}) then {
		deleteMarkerLocal format ["NIC_DRONE_contact%1", _number];
		_contacts set [_forEachIndex, -1];
	} else {
		if (_spotted) then {
			private _marker = format ["NIC_DRONE_contact%1", _number];
			if (!hasInterface || {!NIC_FLEET_markers}) exitWith {};
			if (markerShape _marker == "") then {
				createMarkerLocal [_marker, _x select 3];
				_marker setMarkerTypeLocal "mil_dot";
				_marker setMarkerColorLocal "ColorRed";
			};
			_marker setMarkerPosLocal (_x select 3);
			_marker setMarkerTextLocal format ["%1%2", _x select 5, ["", format [", seen %1 s ago", round (_now - _seen)]] select (_now - _seen > 5)];
		};
	};
} forEach _contacts;
_ship setVariable ["NIC_DRONE_contacts", _contacts - [-1]];
_contacts = (_ship getVariable ["NIC_DRONE_contacts", []]);

// hand over to the ship, the NIC HAFM Fleet Patch decides what to do: hashValue -> [object, first seen, last seen, position ASL, kind]
private _old = _ship getVariable ["NIC_DRONE_ownReports", createHashMap];
private _reports = createHashMap;
{
	_x params ["_obj", "", "_seen", "_posASL", "_spotted", "_kind"];
	if (_spotted) then {
		private _key = hashValue _obj;
		_reports set [_key, [_obj, (_old getOrDefault [_key, [objNull, _now]]) select 1, _seen, _posASL, _kind]];
	};
} forEach _contacts;
_ship setVariable ["NIC_HAFM_reports", _reports];
_ship setVariable ["NIC_DRONE_ownReports", _reports];		// level 7: fn_share adds those of the other ships
_ship setVariable ["NIC_DRONE_contacts", _contacts];

// what the drones see of the player, to tune the rules
// with several ships: only the nearest drone of all counts
if (NIC_DRONE_showInfo && {_info isNotEqualTo []}) then {
	(missionNamespace getVariable ["NIC_DRONE_infoFrom", [objNull, 1e6, -10]]) params ["_from", "_fromDist", "_fromTime"];
	if (_from != _ship && {time - _fromTime < 5} && {(_info select 4) > _fromDist}) exitWith {};
	NIC_DRONE_infoFrom = [_ship, _info select 4, time];
	_info params ["_meter", "_range", "_why", "_best", "_nearest", "_nearestId", "_spotted"];
	private _text = format ["%1%2\n\nSeen at best from: %3 m\n%4\n", ["Detected: ", "SPOTTED: "] select _spotted, (str round _meter) + " %", round _range, _why joinString ", "];
	if (_best isEqualTo []) then {
		_text = _text + format ["\nNearest: D%1, %2 m\nToo far away", _nearestId, round _nearest];
	} else {
		_best params ["_q", "_id", "_dist", "_visible", "_trees", "_reach"];
		_text = _text + format ["\nD%1 at %2 m\nLine of sight: %3 %7\nTrees and bushes: %4\nSees you up to: %5 m\nResult: %6", _id, round _dist, round (100 * _visible), _trees, round _reach,
			["does not see you", format ["sees you (%1 %2)", round (100 * _q), "%"]] select (_q > 0), "%"];
	};
	hintSilent _text;
};
