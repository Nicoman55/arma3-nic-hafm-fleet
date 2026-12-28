/*
	NIC HAFM Fleet Patch - cruise missile on the map: yellow triangle and thin yellow line (called every frame by fn_cruiseMove.sqf).
	For tests, CBA setting NIC_HAFM_cruiseMarkers. Local markers on the machine which moves the missile. Stay 2 minutes after the impact.
*/
params ["_missile"];
// no cruise missile above 1000 km/h, also in the phases which HAFM flies (Chris, 28.12.2026)
private _speed = vectorMagnitude velocity _missile;
if (_speed > 277.8 && {local _missile}) then {_missile setVelocity ((velocity _missile) vectorMultiply (277.7 / _speed))};
if (!hasInterface || {!(missionNamespace getVariable ["NIC_HAFM_cruiseMarkers", false])}) exitWith {};
private _data = _missile getVariable ["NIC_HAFM_mark", []];
private _pos = getPosASL _missile;
if (_data isEqualTo []) then {
	NIC_HAFM_markNumber = (missionNamespace getVariable ["NIC_HAFM_markNumber", 0]) + 1;
	private _dot = format ["NIC_HAFM_cruiseDot%1", NIC_HAFM_markNumber];
	private _line = format ["NIC_HAFM_cruiseLine%1", NIC_HAFM_markNumber];
	createMarkerLocal [_dot, _pos];
	_dot setMarkerTypeLocal "mil_triangle";
	_dot setMarkerColorLocal "ColorYellow";
	_dot setMarkerSizeLocal [0.5, 0.7];
	_data = [_dot, _line, [_pos select 0, _pos select 1], 0];
	_missile setVariable ["NIC_HAFM_mark", _data];
	_missile addEventHandler ["Deleted", {
		((_this select 0) getVariable ["NIC_HAFM_mark", ["", ""]]) params ["_dot", "_line"];
		[{deleteMarkerLocal (_this select 0); deleteMarkerLocal (_this select 1)}, [_dot, _line], 120] call CBA_fnc_waitAndExecute;
	}];
};
_data params ["_dot", "_line", "_points", "_next"];
if (time < _next) exitWith {};
_data set [3, time + 0.1];
_dot setMarkerPosLocal _pos;
_dot setMarkerDirLocal getDir _missile;
private _n = count _points;
if ([_points select (_n - 2), _points select (_n - 1)] distance2D _pos < 30) exitWith {};
_points append [_pos select 0, _pos select 1];
if (markerShape _line == "") then {
	createMarkerLocal [_line, _pos];
	_line setMarkerShapeLocal "POLYLINE";
	_line setMarkerColorLocal "ColorYellow";
};
_line setMarkerPolylineLocal _points;
