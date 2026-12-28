/*
	NIC HAFM Fleet Patch - guns of the HSY-56A, "fired" event, runs on every machine (each one has its own copy of the shell).
	The model of HAFM lets the barrels rise only 5 degrees, although turret and sight go on up. Without this the shells follow the barrel,
	measured 26.12.2026: 3.7 degrees at any higher aim. Here the shell is turned up by the part which is missing.
*/
params ["_ship", "_weapon", "", "", "", "", "_shell"];
if (isNull _shell) exitWith {};
private _source = switch (toLower _weapon) do {
	case "hafm_cannon_76mm": {"mainGun"};
	case "cannon2_40mm_ctws": {"RearGun"};
	default {""};
};
if (_source == "") exitWith {};
private _missing = deg (_ship animationSourcePhase _source) - 5;
if (_missing <= 0) exitWith {};
private _own = velocity _ship;
private _v = (velocity _shell) vectorDiff _own;
private _side = vectorNormalized (_v vectorCrossProduct vectorUp _ship);
_v = (_v vectorMultiply cos _missing) vectorAdd ((_side vectorCrossProduct _v) vectorMultiply sin _missing);
_shell setVectorDirAndUp [vectorNormalized _v, vectorNormalized (_side vectorCrossProduct _v)];
_shell setVelocity (_v vectorAdd _own);
