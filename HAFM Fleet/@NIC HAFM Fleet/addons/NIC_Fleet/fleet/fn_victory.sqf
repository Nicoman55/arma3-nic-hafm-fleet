/*
	The whole enemy fleet is destroyed: big message with music for every player (remoteExec from fn_removeShip.sqf),
	and for 10 minutes the action to fall to the ground and cry with relief.
	[ships sunk] call NIC_FLEET_fnc_victory
*/
params ["_sunk"];
if (!hasInterface) exitWith {};
[side group player, "HQ"] sideChat localize "STR_NIC_FLEET_VICTORY_RADIO";
playMusic "LeadTrack01_F";
[format ["<t size='2.2' color='#ffa500' shadow='2'>%1</t><br/><br/><t size='1.1' shadow='2'>%2</t>", localize "STR_NIC_FLEET_VICTORY_TITLE",
	format [localize "STR_NIC_FLEET_VICTORY_TEXT", _sunk]], -1, 0.25, 15, 2, 0, 7431] spawn BIS_fnc_dynamicText;

private _cry = player addAction [format ["<t color='#7FBFFF'>%1</t>", localize "STR_NIC_FLEET_CRY"], {
	params ["_unit"];
	_unit setVariable ["NIC_FLEET_cries", true];
	private _moves = ["Acts_CivilHiding_2", "Acts_CivilHiding_1", "ApanPpneMstpSnonWnonDnon"] select {isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x)};
	[_unit, _moves param [0, "AmovPpneMstpSnonWnonDnon"]] remoteExec ["switchMove", 0];
}, nil, 6, false, true, "", "_this == _target && {isNull objectParent _this} && {!(_this getVariable ['NIC_FLEET_cries', false])}"];
private _stop = player addAction [format ["<t color='#7FBFFF'>%1</t>", localize "STR_NIC_FLEET_CRY_STOP"], {
	params ["_unit"];
	_unit setVariable ["NIC_FLEET_cries", false];
	[_unit, ""] remoteExec ["switchMove", 0];
}, nil, 6, true, true, "", "_this == _target && {_this getVariable ['NIC_FLEET_cries', false]}"];
[{
	params ["_unit", "_cry"];
	_unit removeAction _cry;		// standing up again stays possible
}, [player, _cry], 600] call CBA_fnc_waitAndExecute;
