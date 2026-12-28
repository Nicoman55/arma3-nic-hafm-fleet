/*
	NIC HAFM Fleet Patch - cruise missile ordered, but not launched yet: warns all players near the target (Chris, 28.12.2026).
	Once per second from fn_strike.sqf. After the launch fn_cruiseAlert.sqf goes on with the missile.
	[ship, target, seconds until the launch, players warned] call NIC_HAFM_fnc_cruiseOrder
	Seconds < 0: over, the warning of the ship is taken back.
*/
params ["_ship", "_target", "_wait", "_warned"];
if (_wait < 0) exitWith {
	if (_warned isNotEqualTo []) then {[_ship, [], -1] remoteExec ["NIC_HAFM_fnc_alert", _warned select {!isNull _x}]};
};
if (NIC_HAFM_alertRadius <= 0) exitWith {};
private _pos = getPosASL _target;
_pos = [_pos select 0, _pos select 1];
private _near = allPlayers select {alive _x && {_x distance2D _pos <= NIC_HAFM_alertRadius} && {(getPosATL _x) select 2 < 100}};
if (_near isEqualTo []) exitWith {};
private _eta = _wait + ([_ship, _pos, 0] call NIC_HAFM_fnc_cruiseEta);
[_ship, _pos, _eta] remoteExec ["NIC_HAFM_fnc_alert", _near];
private _new = _near - _warned;
if (_new isNotEqualTo []) then {
	_warned append _new;
	diag_log text format ["NIC_HAFM|ALERT|t=%1|%2 players warned before the launch, impact in %3 s|%4", time toFixed 1, count _new, round _eta, _new apply {[name _x, round (_x distance2D _pos)]}];
};
