/*
	Do the drones look for this unit or vehicle?
	[object] call NIC_DRONE_fnc_isTarget
*/
params ["_obj"];
private _side = side group _obj;
if (_obj isKindOf "CAManBase") exitWith {
	alive _obj && {!captive _obj} && {
		([east, _side] call BIS_fnc_sideIsEnemy) || {NIC_DRONE_playerIsEnemy && {group _obj == group player}}
	}
};
alive _obj && {(crew _obj) findIf {alive _x && {[_x] call NIC_DRONE_fnc_isTarget}} >= 0}
