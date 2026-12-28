/*
	Creates a ship of the enemy side with full crew.
	[class, position [x, y], direction] call NIC_FLEET_fnc_createShip
	Returns the ship, objNull if it did not work.
*/
params ["_class", "_pos", ["_dir", random 360]];
([[_pos select 0, _pos select 1, 0], _dir, _class, east] call BIS_fnc_spawnVehicle) params ["_ship", "", "_group"];
if (isNull _ship) exitWith {
	["SPAWN", format ["%1 could not be created", _class], true] call NIC_PATROL_fnc_log;
	objNull
};
_ship setDir _dir;
// man what the game left empty
private _crewClass = getText (configOf _ship >> "crew");
{
	_x params ["_unit", "_role", "", "_path", "_person"];
	if (isNull _unit && {!_person} && {toLower _role != "cargo"}) then {
		private _new = _group createUnit [_crewClass, [_pos select 0, _pos select 1, 0], [], 0, "NONE"];
		[_new] joinSilent _group;
		switch (toLower _role) do {
			case "driver": {_new moveInDriver _ship;};
			default {
				_new moveInTurret [_ship, _path];
				if (isNull objectParent _new) then {
					if (toLower _role == "gunner") then {_new moveInGunner _ship;};
					if (toLower _role == "commander") then {_new moveInCommander _ship;};
				};
			};
		};
		if (isNull objectParent _new) then {deleteVehicle _new;};
	};
} forEach fullCrew [_ship, "", true];
{_x setUnitLoadout _crewClass;} forEach crew _ship;
_group deleteGroupWhenEmpty true;
[_ship, _group] call NIC_FLEET_fnc_keepLocal;
_ship
