/*
	How much water a ship needs.
	[ship or class name] call NIC_PATROL_fnc_draft
	Returns [least depth for planning, depth where the helmsman stops, room in front of the ship's centre] in m.
*/
params ["_ship"];
if (_ship isEqualType objNull) then {_ship = typeOf _ship;};
if (_ship isKindOf "HAFM_CB90") exitWith {[3, 2, 30]};
[10, 8, 90]
