/*
	Drones of a ship by its size (Chris, 26.12.2026): HSY-56A 20, CB90 10, both only 2 in the air. All others as set in the CBA settings.
	[ship] call NIC_DRONE_fnc_equip
	Returns [drones on board, in the air at the same time]
*/
params ["_ship"];
private _stock = round NIC_DRONE_stock;
private _air = round NIC_DRONE_maxAir;
if (_ship isKindOf "HAFM_GunBoat") exitWith {[_stock min 20, _air min 2]};
if (_ship isKindOf "HAFM_CB90") exitWith {[_stock min 10, _air min 2]};
[_stock, _air]
