/*
	NIC HAFM Fleet Patch - deck guns: a shell of our script leaves the barrel (Fired event of the ship).
	Arma always fires with the gun's first fire mode (weak charge), so the shell gets its speed and exact direction here.
*/
params ["_ship", "_weapon", "", "", "", "", "_shell"];
private _st = _ship getVariable ["NIC_HAFM_gunState", createHashMap];
private _shot = _st getOrDefault ["shot", []];
if (_shot isEqualTo [] || {_weapon != ((_ship getVariable "NIC_HAFM_gun") select 1)} || {!local _shell} || {time - (_shot select 1) > 1}) exitWith {};
_st set ["shot", []];
private _v = _shot select 0;
private _target = _st get "target";
private _adjust = _st get "adjust";
([_ship, _st] call NIC_HAFM_fnc_gunTarget) params ["_pos", "_vel"];
private _dist = _ship distance2D _pos;
private _aim = _pos vectorAdd (_st get "error") vectorAdd _adjust vectorAdd (_st get "noise");
private _sol = [getPosASL _shell, _aim, _vel, velocity _ship, _v, _st get "high"] call NIC_HAFM_fnc_gunSolve;
if (_sol isEqualTo []) exitWith {};
_sol params ["_dir", "_tof", "_el"];
private _own = (velocity _shell) vectorDiff (velocity _ship);
private _off = acos ((((vectorNormalized _own) vectorDotProduct _dir) min 1) max -1);
_shell setVelocity ((velocity _ship) vectorAdd (_dir vectorMultiply _v));

private _n = (_st get "shots") + 1;
_st set ["shots", _n];
if (!isNil "NIC_FLEET_stats") then {NIC_FLEET_stats set [0, (NIC_FLEET_stats select 0) + 1]};
if (count ((_ship getVariable ["NIC_HAFM_attackers", createHashMap]) getOrDefault [hashValue _target, []]) != 5) then {[_ship, _pos, true] call NIC_HAFM_fnc_place};
private _pause = (([14, 3] call NIC_HAFM_fnc_gunLevel) max getNumber (configFile >> "CfgWeapons" >> _weapon >> "reloadTime")) * (0.85 + random 0.3);
if (_n == 1 && {!(_st get "direct")}) then {_pause = _pause max (_tof + 3)};		// indirect fire: wait for the first impact
_st set ["nextShot", time + _pause];
private _s = _dist * ([0.01, 0.003] call NIC_HAFM_fnc_gunLevel);
_st set ["noise", [random [-2 * _s, 0, 2 * _s], random [-2 * _s, 0, 2 * _s], 0]];		// spread of the next shot
[_ship, "SHOT", format ["no. %1, %2, %3 m, %4 m/s, elevation %5, flight %6 s, barrel %7 deg off", _n, ["indirect", "direct"] select (_st get "direct"),
	round _dist, round _v, _el toFixed 1, _tof toFixed 1, _off toFixed 2]] call NIC_HAFM_fnc_gunLog;

_shell setVariable ["NIC_HAFM_shot", [_ship, _st, _target, _adjust, _n, _tof]];
_shell addEventHandler ["Explode", {[_this select 0, _this select 1] call NIC_HAFM_fnc_gunImpact}];
_shell addEventHandler ["Deleted", {[_this select 0, getPosASL (_this select 0)] call NIC_HAFM_fnc_gunImpact}];		// no explosion, e.g. in the water
