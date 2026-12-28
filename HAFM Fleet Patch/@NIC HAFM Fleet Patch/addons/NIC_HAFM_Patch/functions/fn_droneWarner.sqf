/*
	NIC HAFM Fleet Patch - drone warner (item NIC_HAFM_DroneWarner), runs on every machine with a player.
	Beeps while an enemy drone in the air is closer than 1500 m: every 5 s at 1500 m, faster and faster down to 0.4 s at 300 m.
	No direction, only the one who carries it can hear it. Volume: double click on the item (fn_volume), under water dull and quiet (fn_beep).
*/
private _next = 2;
if (alive player && {"NIC_HAFM_DroneWarner" in items player}) then {
	private _side = side group player;
	private _hunted = missionNamespace getVariable ["NIC_DRONE_playerIsEnemy", false];		// test mod: the drones hunt the player on any side
	private _near = 1e6;
	{
		if (
			_x isKindOf "Air" && {alive _x} && {unitIsUAV _x} && {_x distance player < _near} && {(getPosATL _x) select 2 > 5}
			&& {(side _x) getFriend _side < 0.6 || {_hunted && {!isNil {_x getVariable "NIC_DRONE_id"}}}}
		) then {_near = _x distance player};
	} forEach vehicles;
	if (_near < 1500) then {
		[] call NIC_HAFM_fnc_beep;
		_next = linearConversion [300, 1500, _near, 0.4, 5, true];
	};
};
[NIC_HAFM_fnc_droneWarner, [], _next] call CBA_fnc_waitAndExecute;
