/*
	NIC HAFM Fleet Patch - cruise missile in the air: warns all players near its impact point (idea of Chris, 28.12.2026).
	Starts 1 s after the launch, once per second until the impact, where the missile is local. Who comes close later is warned as well,
	and everybody gets the new point when the missile follows a moving target.
	[missile, time of the launch, last point sent, players warned] call NIC_HAFM_fnc_cruiseAlert
*/
params ["_missile", "_start", ["_sent", []], ["_warned", []]];
if (!alive _missile || {NIC_HAFM_alertRadius <= 0}) exitWith {};
// the live target of fn_cruiseMove (from 50 m height on), before that the one of the order
private _pos = _missile getVariable ["NIC_HAFM_targetPos", _missile getVariable ["NIC_HAFM_orderPos", []]];
if (_pos isNotEqualTo []) then {
	_pos = [_pos select 0, _pos select 1];
	if (_sent isNotEqualTo [] && {_sent distance2D _pos > 10}) then {_warned = []};
	private _new = (allPlayers select {alive _x && {!(_x in _warned)} && {_x distance2D _pos <= NIC_HAFM_alertRadius} && {(getPosATL _x) select 2 < 100}});
	if (_new isNotEqualTo []) then {
		private _eta = [_missile, _pos, time - _start] call NIC_HAFM_fnc_cruiseEta;
		[_missile, _pos, _eta, _missile getVariable ["NIC_HAFM_from", objNull]] remoteExec ["NIC_HAFM_fnc_alert", _new];
		_warned append _new;
		diag_log text format ["NIC_HAFM|ALERT|t=%1|%2 players warned, impact in %3 s|%4", time toFixed 1, count _new, round _eta, _new apply {[name _x, round (_x distance2D _pos)]}];
	};
	_sent = _pos;
};
[NIC_HAFM_fnc_cruiseAlert, [_missile, _start, _sent, _warned], 1] call CBA_fnc_waitAndExecute;
