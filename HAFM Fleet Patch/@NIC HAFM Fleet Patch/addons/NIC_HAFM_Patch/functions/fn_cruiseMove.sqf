/*
    NIC HAFM Fleet Patch - cruise missile flight

    Custom handling:
    - Dive
    - Cruise
    - Attack
    - AttackFinal
    - AttackDive (HAFM capped the speed to its max speed here)

    Original HAFM handling:
    - FlyOut
    - Launch

    Features:
    - Configurable cruise altitude band
    - Smooth terrain-following
    - Look-ahead terrain detection
    - Smooth pitch control
    - Smooth velocity control across Cruise, Attack and AttackFinal
    - Moving target tracking
*/

// ------------------------------------------------------------
// SETTINGS
// ------------------------------------------------------------
private _CRUISE_MIN = missionNamespace getVariable ["NIC_HAFM_minCruiseAltitude", 80];
private _CRUISE_MAX = missionNamespace getVariable ["NIC_HAFM_maxCruiseAltitude", 100];

_CRUISE_MIN = _CRUISE_MIN min _CRUISE_MAX;

private _CRUISE_HOLD = (_CRUISE_MIN + _CRUISE_MAX) / 2;

// Desired missile speed multiplier
private _SPEED_MULTIPLYER = 2;

// HAFM max speed is in km/h. Convert it to m/s
private _SPEED_DIVISOR = 3.6;

// No cruise missile flies faster than this (km/h)
private _SPEED_LIMIT = 1000;

// Acceleration / deceleration limit (m/s²)
private _ACCELERATION = 3;

// Attack dive distance to target (m)
private _ATTACKDIVE_DISTANCE = 200 * _SPEED_MULTIPLYER;

// ------------------------------------------------------------
// PARAMETERS
// ------------------------------------------------------------
params ["_args", "_pfID"];
_args params [
    "_missile",
    "_wps",
    "_targetPos",
    "_phase",
    ["_vehicle", objNull],
    ["_set", [0]]
];

// ------------------------------------------------------------
// MOVING TARGET REGISTRATION
// ------------------------------------------------------------
if (
    _phase == "FlyOut" &&
    {!isNull _vehicle} &&
    {!isNull (_vehicle getVariable ["NIC_HAFM_cruiseTarget", objNull])}
) then {
    private _tObj = _vehicle getVariable "NIC_HAFM_cruiseTarget";
    _vehicle setVariable ["NIC_HAFM_cruiseTarget", nil, true];
    private _offset = [
        (_targetPos select 0) - ((getPosASL _tObj) select 0),
        (_targetPos select 1) - ((getPosASL _tObj) select 1)
    ];
    private _tracks = missionNamespace getVariable ["NIC_HAFM_cruiseTracks", []];
    _tracks = _tracks select {
        !isNull (_x select 1) &&
        {time - (_x select 3) < 600}
    };
    _tracks pushBack [_targetPos, _tObj, _offset, time, time, _vehicle getVariable ["NIC_HAFM_cruiseStrike", false]];
    _vehicle setVariable ["NIC_HAFM_cruiseStrike", nil, true];
    NIC_HAFM_cruiseTracks = _tracks;
};

// ------------------------------------------------------------
// MISSILE FIRED AT AN ATTACKER (fn_strike.sqf): own flight as soon as it is 60 m up
// ------------------------------------------------------------
if (alive _missile && {_phase != "FlyOut"}) then {[_missile] call NIC_HAFM_fnc_cruiseMark};

// tell the server once whose missile this is
if (alive _missile && {!(_missile getVariable ["NIC_HAFM_announced", false])}) then {
    private _from = _vehicle;
    if (isNull _from) then {_from = (_missile nearEntities [["Ship"], 1500]) param [0, objNull]};
    if (!isNull _from) then {
        _missile setVariable ["NIC_HAFM_announced", true];
        ["NIC_HAFM_cruiseFlying", [_missile, side group effectiveCommander _from]] call CBA_fnc_serverEvent;
    };
};
private _strikeAt = objNull;
{
    if ((_x select 0) isEqualRef _targetPos && {_x param [5, false]}) exitWith {_strikeAt = _x select 1};
} forEach (missionNamespace getVariable ["NIC_HAFM_cruiseTracks", []]);
if (!isNull _strikeAt && {alive _missile}) then {_strikeAt setVariable ["NIC_HAFM_strikeSeen", time]};
if (alive _missile && {_phase != "FlyOut"} && {(getPosASL _missile) select 2 > 50}) then {
	[_missile, _strikeAt, _targetPos] call NIC_HAFM_fnc_missileCam;
};

// own flight with the NIC_HAFM_fnc_strikeMove had too many issues: Too low attack angle, resulting in hitting all kinds of objects, 
// wobbly flight during cruise, like a bunny hopping. Loss of cruise mode flight height control with the CBA Opbions. Drawback: possible
// lacking of updates of moving targets. Further investigation needed.
// if (
    // !isNull _strikeAt &&
    // {alive _missile} &&
    // {_phase != "FlyOut"} &&
    // {_phase != "Launch" || {_missile getVariable ["NIC_HAFM_strikeOn", false]} || {((getPosASL _missile) select 2) - ((getTerrainHeightASL getPosASL _missile) max 0) > 60}}
// ) exitWith {
    // [_missile, _strikeAt, _pfID] call NIC_HAFM_fnc_strikeMove;
// };

// ------------------------------------------------------------
// DELEGATE UNHANDLED PHASES TO HAFM
// ------------------------------------------------------------
if !(_phase in ["Dive", "Cruise", "Attack", "AttackFinal", "AttackDive"]) exitWith {
    if (isNil "NIC_HAFM_cruiseMoveHAFM") then {
        NIC_HAFM_cruiseMoveHAFM =
            compile preprocessFileLineNumbers
            "\HAFM_Navy_Core\scripts\CruiseMissile_Move.sqf";
    };
    _this call NIC_HAFM_cruiseMoveHAFM;
};

// ------------------------------------------------------------
// MISSILE VALIDATION
// ------------------------------------------------------------
if (isNull _missile || {!alive _missile}) exitWith {
    [_pfID] call CBA_fnc_removePerFrameHandler;
    deleteVehicle _missile;
};

// ------------------------------------------------------------
// INITIALIZATION
// ------------------------------------------------------------
_wps = +_wps;
_set params ["_maxSpeed"];
private _wp = _wps select 0;
private _p = if (surfaceIsWater (getPos _missile)) then {
    getPosASL _missile
} else {
    getPosATL _missile
};
private _alt = _p select 2;

// ------------------------------------------------------------
// DIVE: LEVEL OFF INTO CRUISE
// ------------------------------------------------------------
if (_phase == "Dive") exitWith {
    if (_alt < _CRUISE_MAX) then {
        [_pfID] call CBA_fnc_removePerFrameHandler;
        [
            HAFM_fnc_CruiseMissile_Move,
            0,
            [_missile, _wps, _targetPos, "Cruise", nil, _set]
        ] call CBA_fnc_addPerFrameHandler;
    } else {
        [_missile, _wp] call HAFM_fnc_CruiseMissile_Direction;
    };
};

// ------------------------------------------------------------
// MOVING TARGET UPDATE
// ------------------------------------------------------------
private _every = missionNamespace getVariable ["NIC_HAFM_cruiseUpdate", 30];
if (_every > 0) then {
    private _tracks = missionNamespace getVariable ["NIC_HAFM_cruiseTracks", []];
    private _i = _tracks findIf {
        (_x select 0) isEqualRef _targetPos
    };
    if (_i >= 0) then {
        (_tracks select _i) params [
            "",
            "_tObj",
            "_offset",
            "",
            "_last"
        ];
        if (alive _tObj && {time - _last >= _every}) then {
            (_tracks select _i) set [4, time];
            private _p = getPosASL _tObj;
            private _new = [
                (_p select 0) + (_offset select 0),
                (_p select 1) + (_offset select 1)
            ];
            private _shift = _new distance2D _targetPos;
            _targetPos set [0, _new select 0];
            _targetPos set [1, _new select 1];
            _targetPos set [2, (getTerrainHeightASL _new) max 0];
            private _wpsLive = _args select 1;
            private _lastWp = _wpsLive select (count _wpsLive - 1);
            _lastWp set [0, _new select 0];
            _lastWp set [1, _new select 1];
            if (count _wps > 0) then {
                private _lw = _wps select (count _wps - 1);
                _lw set [0, _new select 0];
                _lw set [1, _new select 1];
            };
            _wp = _wps select 0;
            if (missionNamespace getVariable ["NIC_HAFM_ciwsDebug", false]) then {
                diag_log text format [
                    "NIC_HAFM|CRUISE|t=%1|%2 (%3)|target update: %4 m moved, missile %5 m from the target",
                    round time,
                    typeOf _tObj,
                    netId _tObj,
                    round _shift,
                    round (_missile distance2D _new)
                ];
            };
        };
    };
};

// ------------------------------------------------------------
// ATTACKFINAL: TRANSITION TO ATTACKDIVE
// ------------------------------------------------------------
if (_phase == "AttackFinal" && {_p distance _wp < _ATTACKDIVE_DISTANCE}) exitWith {
    [_pfID] call CBA_fnc_removePerFrameHandler;
    _targetPos set [2, 0];  // HAFM's steering measures the missile's height above the ground right below the missile. In the final dive, the target height is set to 0. For a tank standing 80 m higher up a hill, this turns out fatal: The missile thinks it is 80 m lower. A bug in the original code. Correction below.
    [
        HAFM_fnc_CruiseMissile_Move,
        0,
        [_missile, [_targetPos], _targetPos, "AttackDive", nil, _set]
    ] call CBA_fnc_addPerFrameHandler;
};

// ------------------------------------------------------------
// STEERING
// Cruise: horizontal steering only.
// Attack / AttackFinal: original HAFM waypoint steering.
// ------------------------------------------------------------
private _steerPos = if (_phase == "Cruise") then {
    [_wp select 0, _wp select 1, _alt]
} else {
    _wp
};

// Correction of the position of the target. Get the heights of the terrains above both missile and target. Then set the difference of the ground heights as current target height. 
if (_phase == "AttackDive") then {
	private _groundMissile = (getTerrainHeightASL getPosASL _missile) max 0;
	private _groundTarget = (getTerrainHeightASL _wp) max 0;
	_steerPos = [_wp select 0, _wp select 1, _groundTarget - _groundMissile];
};

[_missile, _steerPos] call HAFM_fnc_CruiseMissile_Direction;

// ------------------------------------------------------------
// SHARED SPEED CONTROLLER
// Cruise + Attack + AttackFinal + AttackDive
// ------------------------------------------------------------
private _vel = velocity _missile;
private _currentSpeed = vectorMagnitude _vel;

// Target speed in m/s
private _targetSpeed = (_maxSpeed / _SPEED_DIVISOR * _SPEED_MULTIPLYER) min (_SPEED_LIMIT / _SPEED_DIVISOR);

// Frame-independent acceleration limit
private _speedStep = _ACCELERATION * diag_deltaTime;

// The controller keeps its own commanded speed on the missile. It starts
// from the real speed once, then ramps toward the target speed and is
// applied in full every frame. Speed the engine takes away between frames
// (air friction after the motor burns out, gravity while climbing, turns)
// is therefore replaced at once and does not eat into the 3 m/s² ramp.
private _cmdSpeed = _missile getVariable ["NIC_HAFM_cmdSpeed", _currentSpeed];
private _newSpeed = _cmdSpeed +
    (((_targetSpeed - _cmdSpeed) max (-_speedStep)) min _speedStep);
_missile setVariable ["NIC_HAFM_cmdSpeed", _newSpeed];

// Fly along the nose
private _nose = vectorDir _missile;
private _newVelocity = if (vectorMagnitude _nose > 0.01) then {
    (vectorNormalized _nose) vectorMultiply _newSpeed
} else {
    private _heading = direction _missile;
    [
        sin _heading * _newSpeed,
        cos _heading * _newSpeed,
        0
    ]
};
_missile setVelocity _newVelocity;

// Debug: one line per second (CBA setting NIC_HAFM_ciwsDebug)
if (
    missionNamespace getVariable ["NIC_HAFM_ciwsDebug", false] &&
    {time >= (_missile getVariable ["NIC_HAFM_logNext", 0])}
) then {
    _missile setVariable ["NIC_HAFM_logNext", time + 1];
    diag_log text format [
        "NIC_HAFM|CRUISE|t=%1|%2|speed before %3 m/s, commanded %4, target %5|alt %6 m|pitch %7|%8 m to target",
        round time,
        _phase,
        round _currentSpeed,
        round _newSpeed,
        round _targetSpeed,
        round _alt,
        round ((_missile call BIS_fnc_getPitchBank) select 0),
        round (_missile distance2D _targetPos)
    ];
};

// ------------------------------------------------------------
// ATTACK: TRANSITION TO ATTACKFINAL
// ------------------------------------------------------------
if (
    _phase == "Attack" &&
    // {_p distance2D _wp < 300} &&
	// {_p distance2D _wp < (_ATTACKDIVE_DISTANCE / 2)} &&
	{_p distance2D _wp < (_ATTACKDIVE_DISTANCE)} &&
    {count _wps > 1}
) exitWith {
    [_pfID] call CBA_fnc_removePerFrameHandler;
    _targetPos set [2, _alt];
    [
        HAFM_fnc_CruiseMissile_Move,
        0,
        [_missile, [_targetPos], _targetPos, "AttackFinal", nil, _set]
    ] call CBA_fnc_addPerFrameHandler;
};

// Attack, AttackFinal and AttackDive do not use cruise waypoint handling
// or cruise terrain-following. AttackDive steers at the target until impact.
if (_phase in ["Attack", "AttackFinal", "AttackDive"]) exitWith {};

// ------------------------------------------------------------
// CRUISE: WAYPOINT HANDLING
// ------------------------------------------------------------
private _toWp = _missile getRelDir _wp;
if (
    (_p distance2D _wp < 100 && {count _wps > 1}) ||
    (_p distance2D _wp < 600 && {count _wps == 1}) ||
	//(_p distance2D _wp < (_ATTACKDIVE_DISTANCE * 3) && {count _wps == 1}) ||
    (_toWp > 110 && {_toWp < 250})
) exitWith {
    [_pfID] call CBA_fnc_removePerFrameHandler;
    if (count _wps > 1) then {
        _wps deleteAt 0;
        [
            HAFM_fnc_CruiseMissile_Move,
            0,
            [_missile, _wps, _targetPos, "Cruise", nil, _set]
        ] call CBA_fnc_addPerFrameHandler;
    } else {
        private _dir = _missile getRelDir _targetPos;
        private _popUp = _missile getRelPos [
            (_p distance2D _targetPos) - (200 / tan 35),
            _dir
        ];
        _popUp set [
            2,
            ((_popUp select 2) + 400) max ((_targetPos select 2) + 400)
        ];
        [
            HAFM_fnc_CruiseMissile_Move,
            0,
            [_missile, [_popUp, _targetPos], _targetPos, "Attack", nil, _set]
        ] call CBA_fnc_addPerFrameHandler;
    };
};

// ------------------------------------------------------------
// TERRAIN LOOK-AHEAD
// ------------------------------------------------------------
private _heading = getDir _missile;
private _speedMs = (vectorMagnitude (velocity _missile)) max 50;
private _here = getPosASL _missile;
private _ground = 0;
{
    private _pt = _here getPos [_speedMs * _x, _heading];
    private _g = if (surfaceIsWater _pt) then {
        0
    } else {
        getTerrainHeightASL _pt
    };
    _ground = _ground max _g;
} forEach [0, 1, 2, 3];
private _height = (_here select 2) - _ground;

// ------------------------------------------------------------
// SMOOTH PITCH CONTROL
// ------------------------------------------------------------
private _wantPitch = ((_CRUISE_HOLD - _height) * 0.15) max -12 min 20;
private _pitch = _missile getVariable [
    "NIC_HAFM_pitch",
    ((_missile call BIS_fnc_getPitchBank) select 0)
];

private _pitchStep = 8 * diag_deltaTime;
_pitch = _pitch +
    (((_wantPitch - _pitch) max (-_pitchStep)) min _pitchStep);
_missile setVariable ["NIC_HAFM_pitch", _pitch];
private _dirNow = vectorDir _missile;
private _h = vectorNormalized [
    _dirNow select 0,
    _dirNow select 1,
    0
];

private _dir = [
    (_h select 0) * cos _pitch,
    (_h select 1) * cos _pitch,
    sin _pitch
];

private _l = cos _pitch;

_missile setVectorDirAndUp [
    _dir,
    [
        -(_dir select 0) * (_dir select 2) / _l,
        -(_dir select 1) * (_dir select 2) / _l,
        _l
    ]
];

// Commanded speed along the new pitch direction
_missile setVelocity (
    _dir vectorMultiply _newSpeed
);