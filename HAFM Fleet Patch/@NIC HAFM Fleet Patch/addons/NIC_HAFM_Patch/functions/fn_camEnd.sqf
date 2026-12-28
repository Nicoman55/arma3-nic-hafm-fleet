/*
	NIC HAFM Fleet Patch - removes the picture of the cruise missile camera, also one left over from before a restart.
	The controls are kept in uiNamespace, which survives the restart of a mission like the picture itself does.
*/
if (!hasInterface) exitWith {};
if (!isNil "NIC_HAFM_camEH") then {
	removeMissionEventHandler ["EachFrame", NIC_HAFM_camEH];
	NIC_HAFM_camEH = nil;
};
{ctrlDelete _x} forEach ((uiNamespace getVariable ["NIC_HAFM_camControls", []]) select {!isNull _x});
uiNamespace setVariable ["NIC_HAFM_camControls", []];
private _cam = (missionNamespace getVariable ["NIC_HAFM_camState", []]) param [4, objNull];
if (!isNull _cam) then {
	_cam cameraEffect ["Terminate", "Back", "nichafmcam"];
	camDestroy _cam;
};
NIC_HAFM_camState = [];
