/*
	From how far away can a drone make out this target at best?
	[object] call NIC_DRONE_fnc_signature
	Returns [distance in m, kind, reasons]
*/
params ["_obj"];
private _speed = vectorMagnitude velocity _obj;
private _fired = time - (_obj getVariable ["NIC_DRONE_fired", -1000]);
private _dist = 0;
private _kind = "soldier";
private _why = [];

if (_obj isKindOf "CAManBase") then {
	_dist = 1100;
	switch (stance _obj) do {
		case "CROUCH": {_dist = _dist * 0.8; _why pushBack "crouching";};
		case "PRONE": {_dist = _dist * 0.55; _why pushBack "lying";};
		default {_why pushBack "standing";};
	};
	if (_speed > 3) then {_dist = _dist * 1.3; _why pushBack "running";} else {
		if (_speed > 0.4) then {_dist = _dist * 1.1; _why pushBack "moving";} else {_dist = _dist * 0.8; _why pushBack "still";};
	};
	_dist = _dist * ((_obj getUnitTrait "camouflageCoef") max 0.3 min 1.5);		// ghillie and the like
	if (_obj isFlashlightOn (currentWeapon _obj)) then {_dist = _dist * ([1.5, 1] select (sunOrMoon > 0.6)); _why pushBack "light";};
} else {
	call {
		if (_obj isKindOf "Tank" || {_obj isKindOf "Wheeled_APC_F"}) exitWith {_dist = 2500; _kind = ["APC", "tank"] select (_obj isKindOf "Tank");};
		if ((toLower typeOf _obj) find "radar" >= 0) exitWith {_dist = 2500; _kind = "radar";};		// large antenna, and it sends (29.12.2026)
		if (_obj isKindOf "StaticWeapon") exitWith {_dist = 1200; _kind = "static weapon";};
		if (_obj isKindOf "Air") exitWith {
			_dist = 3000;
			_kind = "aircraft";
			// stealth aircraft: a third (Chris, 28.12.2026)
			if ((toLower typeOf _obj) find "stealth" >= 0 || {abs (getNumber (configOf _obj >> "radarTargetSize") - 0.3) < 0.25} || {_obj isKindOf "UAV_05_Base_F"}) then {
				_dist = 1000;
				_why pushBack "stealth";
			};
		};
		if (_obj isKindOf "Ship") exitWith {_dist = 2000; _kind = "boat";};
		_dist = 1800;
		_kind = "vehicle";
	};
	if (_speed > 1) then {_dist = _dist * 1.3; _why pushBack "moving";};
	if (isEngineOn _obj) then {_dist = _dist * 1.1; _why pushBack "engine";};
	if (isLightOn _obj && {sunOrMoon < 0.6}) then {_dist = _dist * 1.5; _why pushBack "lights";};
};

// in the water: only the head of a swimmer is visible, and nothing at all of a deep diver or submarine
([_obj] call NIC_HAFM_fnc_depth) params ["_depth", "_swims"];
if (_swims) then {
	_dist = _dist * (linearConversion [0.3, 2, _depth, 0.5, 0, true]);
	_why pushBack (["swimming", "diving"] select (_depth > 0.5));
} else {
	if (_depth > 0.5 && {_obj isKindOf "Ship"}) then {
		_dist = _dist * (linearConversion [0.5, 3.5, _depth, 1, 0, true]);
		_why pushBack "under water";
	};
};

if (_fired < 15) then {_dist = _dist * 2; _why pushBack "FIRING";};
if (sunOrMoon < 0.6) then {_dist = _dist * 0.75; _why pushBack "night";};
_dist = _dist * (1 - 0.8 * fog) * (1 - 0.3 * rain);
[_dist, _kind, _why]
