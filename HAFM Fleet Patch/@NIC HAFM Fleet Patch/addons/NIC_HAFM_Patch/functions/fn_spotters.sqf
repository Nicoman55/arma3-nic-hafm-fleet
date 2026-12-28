/*
	NIC HAFM Fleet Patch - groups which may report targets to a ship: its crew, friendly groups within 3 km, friendly drones within 8 km.
	Parameters: ship, group of the crew
*/
params ["_ship", "_grp"];
private _side = side _grp;
[_grp] + (allGroups select {
	_x != _grp && {_side getFriend (side _x) >= 0.6}
	&& {((units _x) findIf {alive _x && {_x distance _ship < ([3000, 8000] select (unitIsUAV vehicle _x))}}) >= 0}
})
