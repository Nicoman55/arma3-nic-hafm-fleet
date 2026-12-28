/*
	NIC HAFM Fleet Patch - how deep is somebody or something under water?
	[object] call NIC_HAFM_fnc_depth
	Returns [depth in m of the head or the middle of the boat (negative = above the water), is a man swimming or diving].
*/
params ["_obj"];
private _asl = getPosASL _obj;
if (getTerrainHeightASL _asl > -1.2) exitWith {[-10, false]};		// land or water to stand in
private _man = _obj isKindOf "CAManBase";
private _point = if (_man) then {eyePos _obj} else {aimPos _obj};
private _wave = (_asl select 2) - ((getPosASLW _obj) select 2);		// height of the waves here
private _depth = _wave - (_point select 2);
[_depth, _man && {isNull objectParent _obj} && {_depth > -0.8}]
