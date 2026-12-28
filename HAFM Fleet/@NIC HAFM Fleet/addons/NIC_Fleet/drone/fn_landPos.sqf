/*
	Waypoint over land: 1000 m from the nearest coast if possible, otherwise 900 m, 800 m ... 100 m.
	Always inside the leash around the place where the ship will be when the drone arrives.
	[ship, drone] call NIC_DRONE_fnc_landPos
	Returns [position, distance to the coast], [] = no land within reach.
*/
params ["_ship", "_drone"];
private _from = getPosWorld _drone;
private _center = getPosWorld _ship;
private _vel = velocity _ship;
private _radius = (NIC_DRONE_leash - 300) max 300;
_center = _center vectorAdd (_vel vectorMultiply (((_from distance2D _center) / 16) min 180));

private _best = [];
for "_t" from 1 to 100 do {
	private _dist = _radius * sqrt random 1;
	private _dir = random 360;
	private _p = [(_center select 0) + _dist * sin _dir, (_center select 1) + _dist * cos _dir, 0];
	if (_p select [0, 2] findIf {_x < 0 || _x > worldSize} < 0 && {getTerrainHeightASL _p > 0}) then {
		// rings around the point, the first one which touches water gives the distance to the coast
		private _inland = 1100;
		for "_r" from 100 to 1100 step 100 do {
			private _wet = false;
			for "_a" from 0 to 345 step 15 do {
				if (getTerrainHeightASL [(_p select 0) + _r * sin _a, (_p select 1) + _r * cos _a] <= 0) exitWith {_wet = true;};
			};
			if (_wet) exitWith {_inland = _r - 100;};
		};
		// 1000 is what we want, farther inland does not count, less only if there is nothing better
		if (_inland >= 100 && {_inland <= 1000} && {_best isEqualTo [] || {_inland > (_best select 1)}}) then {_best = [_p, _inland];};
	};
	if (_best isNotEqualTo [] && {(_best select 1) == 1000}) exitWith {};
};
_best
