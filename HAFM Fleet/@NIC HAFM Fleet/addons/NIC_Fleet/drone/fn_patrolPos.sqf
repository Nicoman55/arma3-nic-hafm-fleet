/*
	Random position for a drone. The ship moves, so the area is where the ship will be when the drone arrives.
	Every second drone scouts ahead of the ship, the others all around it.
	[ship, radius, drone, scout ahead] call NIC_DRONE_fnc_patrolPos
*/
params ["_ship", "_radius", ["_drone", objNull], ["_ahead", false]];
private _from = [getPosWorld _drone, getPosWorld _ship] select (isNull _drone);
private _dist = _radius * sqrt random 1;
private _dir = random 360;
if (_ahead) then {
	_dist = _radius * (0.4 + random 0.6);
	_dir = getDir _ship - 50 + random 100;
};
private _vel = velocity _ship;
private _goal = [];
private _time = 0;
for "_i" from 1 to 3 do {
	private _pos = getPosWorld _ship vectorAdd (_vel vectorMultiply _time);
	_goal = [(_pos select 0) + _dist * sin _dir, (_pos select 1) + _dist * cos _dir, 0];
	_time = ((_from distance2D _goal) / 16) min 300;		// AR-2: about 60 km/h
};
_goal
