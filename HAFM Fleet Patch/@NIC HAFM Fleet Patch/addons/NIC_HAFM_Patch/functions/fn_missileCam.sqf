/*
	NIC HAFM Fleet Patch - camera on a cruise missile, small picture top right (from the mod NIC Vehicle Probe, simplified).
	Called every frame by fn_cruiseMove.sqf, starts once per missile. For tests, CBA setting NIC_HAFM_missileCam.
	Only on the machine which moves the missile (editor, host). 40 m behind the missile along its flight path, 10 m above and right of it.
	Stays 4 s after the impact, ends when the player dies or the mission ends (fn_camEnd). One camera at a time, a second missile in the air is not shown. Needs picture-in-picture in the video options.
	Parameters: missile, target object (may be null), target position
*/
params ["_missile", "_target", "_targetPos"];
_missile setVariable ["NIC_HAFM_targetPos", _targetPos];		// the array itself, it follows the target (fn_cruiseAlert.sqf)
if (!hasInterface || {_missile getVariable ["NIC_HAFM_cam", false]}) exitWith {};
_missile setVariable ["NIC_HAFM_cam", true];
private _disp = findDisplay 46;
if (isNull _disp || {!alive player} || {!(missionNamespace getVariable ["NIC_HAFM_missileCam", false])} || {(missionNamespace getVariable ["NIC_HAFM_camState", []]) isNotEqualTo []}) exitWith {};

private _pos = getPosASL _missile;
private _cam = "camera" camCreate (ASLToAGL _pos);
_cam cameraEffect ["Internal", "Back", "nichafmcam"];
"nichafmcam" setPiPEffect [0];
_cam camSetFov 0.6;
_cam camCommit 0;

private _w = 0.36 * safeZoneW;
private _h = _w * 0.75 * (getResolution select 4) * safeZoneH / safeZoneW;		// 4:3 on the screen
private _x0 = safeZoneX + safeZoneW - _w - 0.01 * safeZoneW;
private _y0 = safeZoneY + 0.02 * safeZoneH;
private _frame = _disp ctrlCreate ["RscText", -1];
_frame ctrlSetPosition [_x0 - 0.003, _y0 - 0.004, _w + 0.006, _h + 0.09];
_frame ctrlSetBackgroundColor [0, 0, 0, 0.7];
_frame ctrlCommit 0;
private _pic = _disp ctrlCreate ["RscPicture", -1];
_pic ctrlSetPosition [_x0, _y0, _w, _h];
_pic ctrlSetText "#(argb,512,512,1)r2t(nichafmcam,1.333)";
_pic ctrlCommit 0;
private _txt = _disp ctrlCreate ["RscStructuredText", -1];
_txt ctrlSetPosition [_x0, _y0 + _h + 0.002, _w, 0.08];
_txt ctrlCommit 0;

private _type = getText (configOf _target >> "displayName");
if (isNull _target) then {_type = "target"};
// [missile, target, target position, name, camera, controls, last position, last distance, time of the impact]
NIC_HAFM_camState = [_missile, _target, +_targetPos, _type, _cam, [_frame, _pic, _txt], _pos, -1, -1];

uiNamespace setVariable ["NIC_HAFM_camControls", [_frame, _pic, _txt]];

NIC_HAFM_camEH = addMissionEventHandler ["EachFrame", {
	NIC_HAFM_camState params ["_missile", "_target", "_targetPos", "_type", "_cam", "_controls", "_last", "_dist", "_gone"];
	private _txt = _controls select 2;
	if (!alive player) exitWith {[] call NIC_HAFM_fnc_camEnd};
	if (_gone >= 0) exitWith {
		if (time - _gone >= 4) then {[] call NIC_HAFM_fnc_camEnd};
	};
	if (isNull _missile || {!alive _missile}) exitWith {
		NIC_HAFM_camState set [8, time];
		_txt ctrlSetStructuredText parseText format ["<t size='0.9' font='EtelkaMonospacePro'>Impact, last seen %1 m from %2</t>", round _dist, _type];
	};
	private _pos = getPosASL _missile;
	private _v = velocity _missile;
	private _dir = if (vectorMagnitude _v > 1) then {vectorNormalized _v} else {vectorDir _missile};
	private _heading = getDir _missile;
	private _camPos = _pos vectorAdd (_dir vectorMultiply -40) vectorAdd [10 * cos _heading, -10 * sin _heading, 10];
	_camPos set [2, (_camPos select 2) max (((getTerrainHeightASL _camPos) max 0) + 3)];
	_cam setPosASL _camPos;
	_cam camSetTarget (ASLToAGL (_pos vectorAdd (_dir vectorMultiply 10)));
	_cam camCommit 0;
	if (!isNull _target) then {_targetPos = getPosASL _target};
	_dist = _pos distance2D _targetPos;
	NIC_HAFM_camState set [6, _pos];
	NIC_HAFM_camState set [7, _dist];
	_txt ctrlSetStructuredText parseText format ["<t size='0.9' font='EtelkaMonospacePro'>%1 m to %2<br/>height %3 m, %4 km/h</t>", round _dist, _type,
		round ((_pos select 2) - ((getTerrainHeightASL _pos) max 0)), round (3.6 * vectorMagnitude _v)];
}];
