/*
	NIC HAFM Fleet Patch - deck guns: where does the ship believe the target is?
	In sight of the ship: the real position. Otherwise what the drones reported last, so whoever breaks contact can get away.
	Parameters: ship, state of the gun. Returns [position ASL, velocity]
*/
params ["_ship", "_st"];
private _target = _st get "target";
private _report = (_ship getVariable ["NIC_HAFM_reports", createHashMap]) getOrDefault [hashValue _target, []];
if ((_st get "direct") || {_report isEqualTo []}) exitWith {[aimPos _target, velocity _target]};
_report params ["", "", "_seen", "_pos"];
[_pos vectorAdd [0, 0, 0.5], if (time - _seen < 4) then {velocity _target} else {[0, 0, 0]}]
