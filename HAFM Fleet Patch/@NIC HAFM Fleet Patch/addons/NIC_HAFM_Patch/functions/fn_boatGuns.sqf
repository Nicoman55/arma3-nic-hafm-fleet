/*
	NIC HAFM Fleet Patch - AI gunners of the HSY-56A. fn_gunOrders.sqf picks the target (NIC_HAFM_gunOrder), this one aims and fires, 10 times
	per second as long as there is a target.
	The model of HAFM turns its turrets by wrong angles (measured 26.12.2026, clockwise, 0 = bow):
		front barrel = 130 / 90 * aim, rear barrel = 180 + 2 * aim
	Arma's AI waits until barrel and aim agree, so the rear gun never fired and the front gun only straight ahead. Here the turret is aimed at
	the angle at which the barrel points at the target. Above 5 degrees the barrel stops, fn_gunElev.sqf does the rest.
*/
params ["_ship"];
private _paths = [[0], [1]];
// give a turret back to Arma's AI or to a player
private _fnc_release = {
	params ["_path"];
	_ship lockCameraTo [objNull, _path, false];
	private _man = _ship turretUnit _path;
	private _mode = _man getVariable ["NIC_HAFM_oldMode", ""];
	if (_mode != "") then {
		_man setUnitCombatMode _mode;
		_man setVariable ["NIC_HAFM_oldMode", nil];
	};
};
private _target = _ship getVariable ["NIC_HAFM_gunOrder", objNull];
if (!alive _ship || {!alive _target}) exitWith {
	_ship setVariable ["NIC_HAFM_boatGunsOn", false];
	_ship setVariable ["NIC_HAFM_gunOrder", objNull];
	if (!isNull _ship) then {{[_x] call _fnc_release} forEach (_paths select {_ship turretLocal _x})};
};
[NIC_HAFM_fnc_boatGuns, [_ship], 0.1] call CBA_fnc_waitAndExecute;
{
	private _path = _x;
	private _gunner = _ship turretUnit _path;
	private _key = format ["NIC_HAFM_boatGun%1", _forEachIndex];
	// [locked, trigger pulls left in this burst, next one, error of the aim (deg): side, height, target, bursts at it]
	private _state = _ship getVariable [_key, [false, 0, 0, 0, 0, objNull, 0]];
	_state params ["_locked", "_shots", "_next", "_errSide", "_errUp", "_last", "_bursts"];
	if (_last != _target) then {
		// new target: the first burst is off, the next ones get closer
		_bursts = 0;
		_shots = 0;
		_state = [_locked, 0, _next, 0, 0, _target, 0];
		private _spread = [1.6, 0.25] call NIC_HAFM_fnc_gunLevel;
		_errSide = (selectRandom [-1, 1]) * (0.5 + random 0.5) * _spread;
		_errUp = (random [-1, 0, 1]) * _spread * 0.3;
		_state set [3, _errSide];
		_state set [4, _errUp];
	};
	if (!local _gunner || {!alive _gunner} || {isPlayer _gunner}) then {
		// a player takes the gun: give the turret back
		if (_locked) then {
			[_path] call _fnc_release;
			_ship setVariable [_key, nil];
		};
	} else {
		private _front = _forEachIndex == 0;
		private _weapon = (_ship weaponsTurret _path) select 0;
		private _hard = !_front && {_target isKindOf "Tank" || {_target isKindOf "Wheeled_APC_F"}} && {("40Rnd_40mm_APFSDS_shells" in (_ship magazinesTurret _path))};
		private _muzzle = ["HE", "AP"] select _hard;

		// where to point: lead, drop with air friction (exact for flat fire)
		private _magazine = getText (configFile >> "CfgMagazines" >> (["HAFM_80Rnd_76mm_shells", ["60Rnd_40mm_GPR_shells", "40Rnd_40mm_APFSDS_shells"] select _hard] select !_front) >> "ammo");
		private _k = 0.00001 max -(getNumber (configFile >> "CfgAmmo" >> _magazine >> "airFriction"));
		private _v0 = getNumber (configFile >> "CfgMagazines" >> (["HAFM_80Rnd_76mm_shells", ["60Rnd_40mm_GPR_shells", "40Rnd_40mm_APFSDS_shells"] select _hard] select !_front) >> "initSpeed");
		private _gun = _ship modelToWorldWorld ([[0.06, -14.4, -1.7], [0.1, 13.9, -1.5]] select _front);
		private _move = (velocity _target) vectorDiff (velocity _ship);
		private _to = aimPos _target;
		private _t = 0;
		private _u = 1;
		for "_i" from 1 to 2 do {
			_u = exp (_k * ((_gun vectorDistance (_to vectorAdd (_move vectorMultiply _t))) min 4400));
			_t = (_u - 1) / (_k * _v0);
		};
		private _a = _k * _v0;
		private _drop = 9.81 / (2 * _a * _a) * ((_u * _u - 1) / 2 - ln _u);
		private _line = vectorNormalized (((_to vectorAdd (_move vectorMultiply _t)) vectorAdd [0, 0, _drop]) vectorDiff _gun);

		private _in = _ship vectorWorldToModel _line;
		private _side = (_in select 0) atan2 (_in select 1);
		private _up = (asin (((_in select 2) max -1) min 1)) + _errUp;
		private _fromRest = [((_side + 360) % 360) - 180, _side] select _front;			// 0 = barrel straight ahead / astern
		if (abs _fromRest > 128 || {_up < -12}) then {
			if (_locked) then {
				[_path] call _fnc_release;
				_ship setVariable [_key, [false, 0, _next, 0, 0, objNull, 0]];
			};
		} else {
			private _aim = (_fromRest + _errSide) * ([0.5, 90 / 130] select _front);
			private _dir = [sin _aim * cos _up, cos _aim * cos _up, sin _up];
			_ship lockCameraTo [_gun vectorAdd ((_ship vectorModelToWorld _dir) vectorMultiply 5000), _path, false];
			_state set [0, true];
			// the gunner only aims: otherwise Arma's AI fires as well, as fast as it can on every level
			if ((_gunner getVariable ["NIC_HAFM_oldMode", ""]) == "") then {
				_gunner setVariable ["NIC_HAFM_oldMode", unitCombatMode _gunner];
				_gunner setUnitCombatMode "BLUE";
			};

			// fires when the barrel is there
			private _names = [["gunB_start", "gunB_end"], ["gunF_start", "gunF_end"]] select _front;
			private _barrel = (_ship selectionPosition [_names select 0, "Memory"]) vectorDiff (_ship selectionPosition [_names select 1, "Memory"]);
			private _off = (((_barrel select 0) atan2 (_barrel select 1)) - _side - _errSide + 900) % 360 - 180;
			private _offUp = deg (_ship animationSourcePhase (["RearGun", "mainGun"] select _front)) - _up;
			if (time >= _next && {abs _off < 0.4} && {abs _offUp < 0.3} && {!terrainIntersectASL [_gun, _to]}) then {
				if (_shots <= 0) then {_shots = [3, 2] select _front;};
				_gunner forceWeaponFire [_muzzle, "manual"];
				_shots = _shots - 1;
				_state set [1, _shots];
				_state set [2, time + 0.6];
				if (_shots <= 0) then {
					// pause and a new error for the next burst
					_bursts = _bursts + 1;
					_state set [6, _bursts];
					private _spread = ([1.6, 0.25] call NIC_HAFM_fnc_gunLevel) * (0.35 max (0.8 ^ _bursts));
					_state set [2, time + ([10, 2] call NIC_HAFM_fnc_gunLevel)];
					_state set [3, (random [-1, 0, 1]) * _spread];
					_state set [4, (random [-1, 0, 1]) * _spread * 0.3];
				};
			};
			_ship setVariable [_key, _state];
		};
	};
} forEach _paths;
