/*
	Marker and trail of a drone.
	[drone] call NIC_DRONE_fnc_draw
*/
params ["_drone"];
if (!hasInterface || {!NIC_FLEET_markers}) exitWith {};
private _id = _drone getVariable ["NIC_DRONE_id", 0];
private _pos = getPosWorld _drone select [0, 2];

private _dot = format ["NIC_DRONE_dot%1", _id];
if (markerShape _dot == "") then {
	createMarkerLocal [_dot, _pos];
	_dot setMarkerTypeLocal "mil_triangle";
	_dot setMarkerSizeLocal [0.5, 0.7];
	_dot setMarkerColorLocal "ColorBlue";
};
_dot setMarkerPosLocal _pos;
_dot setMarkerDirLocal getDir _drone;
_dot setMarkerTextLocal format ["D%1%5%2, %3 %4", _id, (createHashMapFromArray [["return", " returns"], ["watch", " WATCHES"], ["support", " helps"]]) getOrDefault [_drone getVariable ["NIC_DRONE_state", ""], ""], round (100 * fuel _drone), "%", (["", " ahead"] select (_drone getVariable ["NIC_DRONE_ahead", false])) + (["", " inland"] select (_drone getVariable ["NIC_DRONE_overLand", false]))];

private _trail = _drone getVariable ["NIC_DRONE_trail", []];
private _count = count _trail;
if (_count > 1 && {_pos distance2D (_trail select [_count - 2, 2]) < 50}) exitWith {};
_trail append _pos;
private _max = 2 * ceil (NIC_DRONE_trail * 1000 / 50);
if (count _trail > _max) then {_trail deleteRange [0, count _trail - _max];};
private _line = format ["NIC_DRONE_line%1", _id];
if (count _trail >= 4) then {
	if (markerShape _line == "") then {
		createMarkerLocal [_line, _pos];
		_line setMarkerShapeLocal "POLYLINE";
		_line setMarkerColorLocal "ColorBlue";
	};
	_line setMarkerPolylineLocal _trail;
} else {
	deleteMarkerLocal _line;
};
