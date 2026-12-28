/*
	Remembers what the ship carries when it is full: the measure for "empty" and the list for the service.
	[ship] call NIC_SERVICE_fnc_full
	Ship variable NIC_SERVICE_full: [[[magazine, turret, rounds]], [[ship variable, value]]]
*/
params ["_ship"];
private _vars = [];
{
	private _value = _ship getVariable _x;
	if (!isNil "_value") then {_vars pushBack [_x, if (_value isEqualType []) then {+_value} else {_value}];};
} forEach ["Silo Status", "Anti-Ship Tube Status", "Torpedo Tube Status", "AI Harpoon", "AI Torpedo", "AI Decoy"];
_ship setVariable ["NIC_SERVICE_full", [(magazinesAllTurrets _ship) apply {_x select [0, 3]}, _vars]];
