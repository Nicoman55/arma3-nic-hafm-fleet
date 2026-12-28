/*
	NIC HAFM Fleet Patch - cruise missile warning on the screen of a player, with a countdown (remoteExec from fn_cruiseAlert.sqf).
	Distance and directions follow the player while he runs. Several missiles: the next one to hit is shown.
	An arrow above the text shows the escape direction as seen by the player: up = straight ahead.
	[missile, impact point, seconds left, firing ship] call NIC_HAFM_fnc_alert
	Before the launch (fn_cruiseOrder.sqf) the ship stands for its missile. The missile replaces it, negative seconds = order called off.
*/
params ["_missile", "_pos", "_eta", ["_ship", objNull]];
if (!hasInterface) exitWith {};
if (isNil "NIC_HAFM_alerts") then {NIC_HAFM_alerts = []};
if (_eta < 0) exitWith {NIC_HAFM_alerts = NIC_HAFM_alerts select {(_x select 0) isNotEqualTo _missile}};
if (!isNull _ship) then {
	private _order = NIC_HAFM_alerts findIf {(_x select 0) isEqualTo _ship};
	// same warning goes on, no second alarm
	if (_order >= 0) then {(NIC_HAFM_alerts select _order) set [0, _missile]};
};
private _i = NIC_HAFM_alerts findIf {(_x select 0) isEqualTo _missile};
if (_i >= 0) then {NIC_HAFM_alerts set [_i, [_missile, _pos, time + _eta]]} else {
	NIC_HAFM_alerts pushBack [_missile, _pos, time + _eta];
	playSound ["Alarm", true];
};
if (!isNil "NIC_HAFM_alertRunning") exitWith {};
NIC_HAFM_alertRunning = true;
[{
	params ["", "_handle"];
	// over: impact or shot down (the missile is gone), at the latest 8 s after the time
	NIC_HAFM_alerts = NIC_HAFM_alerts select {alive (_x select 0) && {time < (_x select 2) + 8}};
	if (NIC_HAFM_alerts isEqualTo [] || {!alive player}) exitWith {
		[_handle] call CBA_fnc_removePerFrameHandler;
		NIC_HAFM_alerts = [];
		NIC_HAFM_alertRunning = nil;
		"NIC_HAFM_alert" cutFadeOut 0;
	};
	private _next = NIC_HAFM_alerts select 0;
	{if ((_x select 2) < (_next select 2)) then {_next = _x}} forEach NIC_HAFM_alerts;
	_next params ["", "_pos", "_end"];
	private _text = [getPosASL vehicle player, _pos, (_end - time) max 0, NIC_HAFM_alertSafe] call NIC_HAFM_fnc_alertText;
	// one text box (RscTitles in config.cpp) which stays, only its content changes: cutText every time flickered (Chris, 28.12.2026)
	private _display = uiNamespace getVariable ["NIC_HAFM_alertDisplay", displayNull];
	private _new = isNull _display;
	if (_new) then {
		"NIC_HAFM_alert" cutRsc ["NIC_HAFM_alert", "PLAIN", 0, true];
		_display = uiNamespace getVariable ["NIC_HAFM_alertDisplay", displayNull];
	};
	if (!isNull _display && {_new || {_text isNotEqualTo (_display getVariable ["NIC_HAFM_text", ""])}}) then {
		_display setVariable ["NIC_HAFM_text", _text];
		(_display displayCtrl 1100) ctrlSetStructuredText parseText _text;
	};
	private _arrow = _display displayCtrl 1101;
	private _own = getPosASL vehicle player;
	private _run = _own distance2D _pos < NIC_HAFM_alertSafe;
	_arrow ctrlShow _run;
	if (_run) then {
		private _view = (positionCameraToWorld [0, 0, 0]) getDir (positionCameraToWorld [0, 0, 10]);
		_arrow ctrlSetAngle [((_pos getDir _own) - _view + 720) % 360, 0.5, 0.5, true];
	};
}, 0] call CBA_fnc_addPerFrameHandler;
