/*
	NIC HAFM Fleet Patch - flight of a cruise missile fired at a vehicle (called every frame by fn_cruiseMove.sqf after the launch).
	HAFM's attack needs a long run-up and looks only 3 s ahead for hills. This one checks the terrain on the whole way (up to 4 km):
	  - straight line to the target free and closer than 2500 m: dive
	  - otherwise it flies at cruise height above the ground and climbs early enough for every hill on the way
	  - close to a target behind a steep hill it climbs above it and comes down from there
	Turns are limited to 50 deg/s. Speed 230 m/s on the way, 130 m/s for the dive.
	Parameters: missile, target, handle of the per frame handler
*/
params ["_missile", "_target", "_pfID"];
private _pos = getPosASL _missile;
private _aim = _missile getVariable ["NIC_HAFM_strikeAim", [0, 0, 0]];
if (!isNull _target) then {
	_aim = aimPos _target;
	_missile setVariable ["NIC_HAFM_strikeAim", _aim];
};
private _d = _pos distance _aim;
_missile setVariable ["NIC_HAFM_strikeDist", _d];
if !(_missile getVariable ["NIC_HAFM_strikeOn", false]) then {
	_missile setVariable ["NIC_HAFM_strikeOn", true];
	_missile setVariable ["NIC_HAFM_strikeType", typeOf _target];
	_missile addEventHandler ["Deleted", {
		params ["_m"];
		private _where = getPosASL _m;
		diag_log text format ["NIC_HAFM|GUN|t=%1|STRIKE|missile down, %2 m from %3, %4 m above the ground", time toFixed 1, round (_m getVariable ["NIC_HAFM_strikeDist", -1]),
			_m getVariable ["NIC_HAFM_strikeType", "?"], round ((_where select 2) - ((getTerrainHeightASL _where) max 0))];
	}];
};
if (_d < 7) exitWith {
	[_pfID] call CBA_fnc_removePerFrameHandler;
	triggerAmmo _missile;
};
private _dt = diag_deltaTime min 0.1;
private _flat = (_pos distance2D _aim) max 1;
private _az = _pos getDir _aim;
private _slope = ((_aim select 2) - (_pos select 2)) / _flat;
private _height = 60 max (((missionNamespace getVariable ["NIC_HAFM_minCruiseAltitude", 80]) + (missionNamespace getVariable ["NIC_HAFM_maxCruiseAltitude", 100])) / 2);

// terrain on the way
private _free = true;
private _climb = -90;		// pitch needed to pass all hills with 50 m of air
private _step = 40 max (_flat / 60);
private _reach = (_flat - 40) min 4000;
for "_s" from _step to _reach step _step do {
	private _g = (getTerrainHeightASL [(_pos select 0) + _s * sin _az, (_pos select 1) + _s * cos _az]) max 0;
	if ((_pos select 2) + _slope * _s < _g + 6) then {_free = false};
	if (_s < _flat - 200) then {_climb = _climb max ((_g + 50 - (_pos select 2)) atan2 _s)};
};

private _want = [];
private _goal = 230;
if (_free && {_d < 2500}) then {
	_goal = 130;
	private _to = _aim vectorAdd ((velocity _target) vectorMultiply (_d / 130));
	_want = _pos vectorFromTo _to;
} else {
	private _pitch = 0;
	if (_flat < 900) then {		// close, but a hill in between: up to 350 m above the target
		_goal = 130;
		_pitch = ((_aim select 2) + 350 - (_pos select 2)) atan2 (_flat max 150);
	} else {
		private _ground = (getTerrainHeightASL _pos) max 0;
		_pitch = ((_ground + _height - (_pos select 2)) * 0.15) max -12 min 25;
		if (_d < 2500) then {_goal = 160};
	};
	_pitch = ((_pitch max _climb) min 75) max -60;
	_want = [(sin _az) * cos _pitch, (cos _az) * cos _pitch, sin _pitch];
};

private _speed = _missile getVariable ["NIC_HAFM_strikeSpeed", (vectorMagnitude velocity _missile) max 60];
_speed = _speed + (((_goal - _speed) max (-40 * _dt)) min (40 * _dt));
_missile setVariable ["NIC_HAFM_strikeSpeed", _speed];
private _dir = vectorNormalized vectorDir _missile;
private _angle = acos (((_dir vectorDotProduct _want) min 1) max -1);
private _turn = 50 * _dt;		// degrees
if (_angle > _turn) then {
	if (_angle > 175) then {_want = vectorNormalized (_want vectorAdd [0.1, 0.1, 0.1])};
	private _side = vectorNormalized (_want vectorDiff (_dir vectorMultiply (_dir vectorDotProduct _want)));
	_want = (_dir vectorMultiply cos _turn) vectorAdd (_side vectorMultiply sin _turn);
};
private _right = vectorNormalized (_want vectorCrossProduct [0, 0, 1]);
if (vectorMagnitude _right < 0.5) then {_right = [1, 0, 0]};
_missile setVectorDirAndUp [_want, _right vectorCrossProduct _want];
_missile setVelocity (_want vectorMultiply _speed);
