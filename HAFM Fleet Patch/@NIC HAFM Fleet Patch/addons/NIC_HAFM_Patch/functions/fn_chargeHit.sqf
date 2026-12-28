/*
	NIC HAFM Fleet Patch - a charge has exploded close to the hull, see fn_charges.sqf.
	[ship, class of the charge, position ASL, shot parents] call NIC_HAFM_fnc_chargeHit
*/
params ["_ship", "_class", "_pos", ["_parents", []]];
if (!alive _ship) exitWith {};
private _cfg = configFile >> "CfgAmmo" >> _class;
private _hit = getNumber (_cfg >> "hit");
private _below = (_pos select 2) < -0.3;
private _points = (_hit / 500) ^ 1.27 + ((getNumber (_cfg >> "indirectHit") * getNumber (_cfg >> "indirectHitRange") max 0) / 6000) ^ 0.8;
if (_below && {_hit >= 400}) then {
	_points = switch (true) do {
		case (_class isKindOf ["DemoCharge_Remote_Ammo", configFile >> "CfgAmmo"]): {8};
		case (_class isKindOf ["SatchelCharge_Remote_Ammo", configFile >> "CfgAmmo"]): {24};
		case (_hit >= 2500): {24};
		case (_hit >= 1500): {16};
		default {8};
	};
};
// distance to the hull
(0 boundingBoxReal _ship) params ["_min", "_max"];
private _p = _ship worldToModel ASLToAGL _pos;
private _off = [0, 1, 2] apply {(((_min select _x) - (_p select _x)) max ((_p select _x) - (_max select _x))) max 0};
private _near = linearConversion [1.5, 10, vectorMagnitude _off, 1, 0, true];
private _strength = _ship getVariable ["NIC_HAFM_hull", -1];
if (_strength < 0) then {
	private _i = NIC_HAFM_hulls findIf {_ship isKindOf (_x select 0)};
	_strength = if (_i < 0) then {40} else {(NIC_HAFM_hulls select _i) select 1};
	_ship setVariable ["NIC_HAFM_hull", _strength];
};
private _loss = _points * _near / (_strength * (NIC_HAFM_toughness max 25) / 100);
if (_below && {_points >= 15} && {_near > 0.9}) then {_loss = _loss max 0.34};
if (_strength > 10 && {_points * _near < 0.3}) then {_loss = 0};
if (_loss <= 0) exitWith {};

private _new = (damage _ship + _loss) min 1;
private _stern = (_p select 1) < 0.7 * (_min select 1);
(getAllHitPointsDamage _ship) params [["_names", []], "", ["_values", []]];
_ship setDamage [_new, true, _parents param [0, objNull], _parents param [1, objNull]];
if (_new < 1) then {		// setDamage changes all parts, put them back
	{
		private _v = _x;
		if (_below && {_stern} && {"engine" in toLower (_names select _forEachIndex)}) then {_v = (_v + _points * _near / 20) min 1};
		_ship setHitIndex [_forEachIndex, _v, false];
	} forEach _values;
};
[_ship, "CHARGE", format ["%1 exploded %2 m from the hull, %3 the water line%4: -%5 %7, hull %6 %7", _class, (vectorMagnitude _off) toFixed 1, ["above", "below"] select _below,
	["", ", at the stern"] select _stern, round (100 * _loss), round (100 * (1 - _new)), "%"], true] call NIC_HAFM_fnc_gunLog;
if (_new < 1) then {[_ship, "explosion at the hull"] call NIC_HAFM_fnc_diverAlarm};
