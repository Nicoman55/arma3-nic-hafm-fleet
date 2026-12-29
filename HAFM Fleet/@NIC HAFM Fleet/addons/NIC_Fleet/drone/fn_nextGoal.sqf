/*
	Next patrol waypoint of a drone. It may be over land: chance by difficulty, 0 % ... 30 %.
	[ship, drone] call NIC_DRONE_fnc_nextGoal
*/
params ["_ship", "_drone"];
_drone setVariable ["NIC_DRONE_overLand", false];

// the ship is on its way to the tanker and has left the drone behind: anywhere over the island
if (_drone getVariable ["NIC_DRONE_roam", false]) exitWith {
	private _goal = [worldSize / 2, worldSize / 2, 0];
	for "_i" from 1 to 200 do {
		private _p = [random worldSize, random worldSize, 0];
		if (getTerrainHeightASL _p > 0) exitWith {_goal = _p;};
	};
	_goal
};

// sent to a sector: around it
private _search = _drone getVariable ["NIC_DRONE_search", []];
if (_search isNotEqualTo []) exitWith {(_search select 0) getPos [(_search select 1) * sqrt random 1, random 360]};

private _goal = [];
private _chance = NIC_DRONE_landChance;
if (_chance <= 0) then {_chance = 30 * NIC_HAFM_gunDifficulty / 7;};
if (random 100 < _chance) then {
	private _land = [_ship, _drone] call NIC_DRONE_fnc_landPos;
	private _id = _drone getVariable ["NIC_DRONE_id", 0];
	if (_land isEqualTo []) then {
		["LAND", format ["D%1: no land within reach", _id]] call NIC_DRONE_fnc_log;
	} else {
		_land params ["_pos", "_inland"];
		_goal = _pos;
		_drone setVariable ["NIC_DRONE_overLand", true];
		["LAND", format ["D%1 flies inland, %2 m from the coast, grid %3", _id, _inland, mapGridPosition _pos], true] call NIC_DRONE_fnc_log;
	};
};
if (_goal isNotEqualTo []) exitWith {_goal};
[_ship, NIC_DRONE_radius, _drone, _drone getVariable ["NIC_DRONE_ahead", false]] call NIC_DRONE_fnc_patrolPos
