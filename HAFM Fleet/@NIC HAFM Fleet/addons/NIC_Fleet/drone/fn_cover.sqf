/*
	Is this target hidden from the eyes of the drones? (rules of Chris, 26.12.2026)
	  camouflage net: seen from a quarter of the normal distance only. Useless while the target moves
	  industrial shed (Land_i_Shed_Ind_F, Land_SM_01_shed_F) and airport hangar (Land_Airport_01_hangar_F): a sixth, only with all doors closed
	Whoever fires is seen as always (checked by fn_eyes.sqf). Worked out again every 5 s per target.
	[object] call NIC_DRONE_fnc_cover
	Returns [factor for the distance, reason, net or building]
*/
params ["_obj"];
private _moves = vectorMagnitude velocity _obj > 0.5;
(_obj getVariable ["NIC_DRONE_cover", [-1, []]]) params ["_until", "_cover"];
if (time > _until) then {
	_cover = [1, "", objNull];
	private _pos = ASLToAGL getPosASL _obj;
	{
		private _house = _x;
		private _p = _house worldToModel _pos;
		(0 boundingBoxReal _house) params ["_min", "_max"];
		if (
			alive _house && {(_p select 0) > (_min select 0)} && {(_p select 0) < (_max select 0)}
			&& {(_p select 1) > (_min select 1)} && {(_p select 1) < (_max select 1)} && {(_p select 2) < (_max select 2)}
		) then {
			if (_house isKindOf "CamoNet_BLUFOR_F") then {
				if ((_cover select 0) > 0.25) then {_cover = [0.25, "camouflage net", _house]};
			} else {
				private _open = 0;
				for "_i" from 1 to getNumber (configOf _house >> "numberOfDoors") do {
					if ((_house animationSourcePhase format ["Door_%1_sound_source", _i]) > 0.1) then {_open = _open + 1};
				};
				if (_open == 0) then {_cover = [1 / 6, "closed building", _house]};
			};
		};
	} forEach nearestObjects [_pos, ["CamoNet_BLUFOR_F", "Land_SM_01_shed_F", "Land_i_Shed_Ind_F", "Land_Airport_01_hangar_F"], 40];
	_obj setVariable ["NIC_DRONE_cover", [time + 5, _cover]];
};
if (_moves && {(_cover select 0) > 0.2}) exitWith {[1, "", objNull]};
_cover
