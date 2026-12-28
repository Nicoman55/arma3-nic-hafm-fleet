/*
	Flies the drones outside the map and around targets, runs every frame. Arma's AI plans its way only inside the map: with a goal outside
	the drone follows the edge of the map until it is level with the goal. So as long as the drone or its goal is outside,
	the script flies it straight to the goal. Inside the map the AI flies.
*/
params ["_ship"];
private _list = (_ship getVariable ["NIC_DRONE_list", []]);
if (_list isEqualTo []) exitWith {};
private _now = time;
{
	private _drone = _x;
	if (alive _drone && {local _drone}) then {
		private _pos = getPosASL _drone;
		private _goal = _drone getVariable ["NIC_DRONE_goal", _pos];
		private _outside = [_pos select 0, _pos select 1, _goal select 0, _goal select 1] findIf {_x < 0 || _x > worldSize} >= 0;
		private _state = _drone getVariable ["NIC_DRONE_script", []];

		// short hops around a target as well: the AI pilot takes a goal 150 m away as reached and only hovers
		private _circling = (_drone getVariable ["NIC_DRONE_state", ""]) in ["watch", "support"];

		if ((_outside || _circling) && {isEngineOn _drone} && {fuel _drone > 0}) then {
			private _vel = velocity _drone;
			if (_state isEqualTo []) then {
				// take over smoothly: [time, heading, speed, position ASL]
				_state = [_now, getDir _drone, (vectorMagnitude [_vel select 0, _vel select 1, 0]) min 20, _pos];
				_drone setVariable ["NIC_DRONE_script", _state];		// needed at once, the next frame measures the time from here
				(driver _drone) disableAI "MOVE";
				(driver _drone) disableAI "PATH";
			};
			_state params ["_last", "_dir", "_speed", "_own"];
			if (_own distance _pos < 50) then {_pos = _own;};		// farther away: somebody moved it, go on from there
			private _dt = (_now - _last) min 0.5;
			if (_dt > 0) then {
				private _dist = _pos distance2D _goal;
				private _course = ((_goal select 0) - (_pos select 0)) atan2 ((_goal select 1) - (_pos select 1));
				private _error = ((_course - _dir + 900) % 360) - 180;
				private _turn = ((_error * 0.8) max -30) min 30;		// degrees per second
				_dir = (_dir + _turn * _dt + 360) % 360;
				private _wanted = (16 min ((_dist / 10) max ([0, 8] select _circling))) * ([1, 0.5] select (abs _error > 60));
				_speed = _speed + (((_wanted - _speed) max (-3 * _dt)) min (3 * _dt));

				// height above the highest ground on the next 400 m, sea = 0
				private _ground = 0;
				{
					_ground = _ground max getTerrainHeightASL [(_pos select 0) + _x * sin _dir, (_pos select 1) + _x * cos _dir];
				} forEach [0, 200, 400];
				private _climb = (((_ground + (_drone getVariable ["NIC_DRONE_fly", 300]) - (_pos select 2)) * 0.3) max -5) min 5;

				// nose slightly down with speed, leaning into turns
				private _nose = _speed * 0.7;
				private _lean = _turn * 0.5;
				private _front = [sin _dir * cos _nose, cos _dir * cos _nose, -(sin _nose)];
				private _side = [cos _dir * cos _lean, -(sin _dir) * cos _lean, -(sin _lean)];
				private _up = vectorNormalized (_side vectorCrossProduct _front);
				private _move = [_speed * sin _dir, _speed * cos _dir, _climb];
				_pos = _pos vectorAdd (_move vectorMultiply _dt);
				// Position as well: setting only the attitude in every frame stops the drone in the air, whatever its velocity is
				_drone setVelocityTransformation [_pos, _pos, _move, _move, _front, _front, _up, _up, 1];
				_drone setVariable ["NIC_DRONE_script", [_now, _dir, _speed, _pos]];
			};
		} else {
			if (_state isNotEqualTo []) then {
				// back inside the map, or without power: the AI takes over again
				_drone setVariable ["NIC_DRONE_script", []];
				(driver _drone) enableAI "MOVE";
				(driver _drone) enableAI "PATH";
				[_drone, _goal, _drone getVariable ["NIC_DRONE_fly", 300]] call NIC_DRONE_fnc_flyTo;
			};
		};
	};
} forEach _list;
