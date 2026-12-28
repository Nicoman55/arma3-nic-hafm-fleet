/*
	Draws the route of a ship on the map (test), the old one is wiped.
	[ship] call NIC_PATROL_fnc_draw
*/
params ["_ship"];
{deleteMarkerLocal _x;} forEach (_ship getVariable ["NIC_PATROL_markers", []]);
private _route = _ship getVariable ["NIC_PATROL_route", []];
if (!hasInterface || {!NIC_FLEET_markers} || {_route isEqualTo []}) exitWith {};
private _id = _ship getVariable ["NIC_FLEET_id", 0];
private _color = ["ColorBlack", "ColorBrown", "ColorOrange", "ColorGreen", "ColorPink", "ColorGrey", "ColorKhaki"] select (_id % 7);
private _markers = [];
private _line = createMarkerLocal [format ["NIC_FLEET_route%1", _id], _route select 0];
_line setMarkerShapeLocal "POLYLINE";
_line setMarkerColorLocal _color;
private _path = [];
private _service = (_ship getVariable ["NIC_SERVICE_state", ""]) == "travel";		// course to the tanker: from the ship on
if (_service) then {_path = getPosWorld _ship select [0, 2];};
{_path append _x;} forEach _route;
_line setMarkerPolylineLocal _path;
_markers pushBack _line;
{
	private _m = createMarkerLocal [format ["NIC_FLEET_wp%1_%2", _id, _forEachIndex + 1], _x];
	_m setMarkerTypeLocal "mil_dot";
	_m setMarkerColorLocal _color;
	_m setMarkerTextLocal ([format ["%1-%2", _id, _forEachIndex + 1], format ["%1-Tanker", _id]] select (_service && {_forEachIndex == count _route - 1}));
	_markers pushBack _m;
} forEach _route;
_ship setVariable ["NIC_PATROL_markers", _markers];
