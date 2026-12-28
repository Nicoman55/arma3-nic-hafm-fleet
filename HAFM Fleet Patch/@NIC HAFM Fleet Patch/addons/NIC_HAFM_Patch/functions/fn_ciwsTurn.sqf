/*
	NIC HAFM Fleet Patch - moves the ship so that a gun CIWS can reach a target close by: turns it, and before that sails away from
	targets which are too close (the gun can not aim that far down). Called once per second by fn_ciwsInfantry.sqf while there is
	a target which only the position of the ship protects. Not in a fight against warships, not with a player at the wheel.
	Parameters: ship, CIWS index, targets (nearest first), middle of the gun's arc, closest distance the gun can hit, is each target outside of the arc
	Ship variable NIC_HAFM_ciwsTurn: [until, turn (1 = right, -1 = left, 0 = sails away), CIWS, target, since, not again before], read by fn_hold.sqf
	Ship variable NIC_HAFM_evade: [speed in m/s, until], read by the helmsman of the mod NIC HAFM Fleet
*/
params ["_ship", "_pos", "_targets", "_middle", "_closest", "_outside"];
if (!local _ship || {isPlayer driver _ship} || {!alive driver _ship} || {_ship getVariable ["NIC_PATROL_contact", false]}) exitWith {};
(_ship getVariable ["NIC_HAFM_ciwsTurn", [-1, 0, -1, objNull, 0, -1]]) params ["_until", "_turn", "_owner", "_old", "_since", "_rest"];
if (time < _rest || {time < _until && {_owner != _pos}}) exitWith {};

private _i = (_targets find _old) max 0;		// stay with the same target
private _target = _targets select _i;
if (_target != _old || {time > _until + 10}) then {
	_since = time;
	_turn = 2;
};
if (time - _since > 180) exitWith {
	_ship setVariable ["NIC_HAFM_ciwsTurn", [-1, 0, -1, objNull, 0, time + 120]];
	[_ship, "CIWSTURN", format ["CIWS %1 could not be brought to bear on %2 in 180 s", _pos, typeOf _target]] call NIC_HAFM_fnc_gunLog;
};

private _dist = _ship distance _target;		// a jumper high above the ship is not too close
private _rel = ((_ship getRelDir _target) + 540) % 360 - 180;		// 0 = ahead, right = positive
private _need = _closest;
if (_outside select _i) then {_need = _need + ((((0 boundingBoxReal _ship) select 1) select 1) min 100) + 20;};		// the bow swings towards the target
if (_turn == 0) then {_need = _need + 30;};
private _steer = _ship getVariable ["NIC_PATROL_steer", []];
private _canSail = _ship getVariable ["NIC_PATROL_auto", false] && {!(_ship getVariable ["NIC_HAFM_launching", false])} && {!(_steer param [7, false])};

private _new = 0;
if (_dist < _need && {_canSail}) then {
	if (abs _rel < 60) then {
		_ship setVariable ["NIC_PATROL_astern", time + 2.5];
	} else {
		_ship setVariable ["NIC_HAFM_evade", [5, time + 2.5]];
	};
} else {
	private _off = (_rel - _middle + 900) % 360 - 180;
	_new = [-1, 1] select (_off > 0);
	if (abs _off > 150 && {_turn in [-1, 1]}) then {_new = _turn;};		// straight behind the gun: do not swing to and fro
};
if (_new != _turn) then {
	[_ship, "CIWSTURN", format ["%1 for CIWS %2, target %3 at %4 m, %5 deg from the bow", ["turns left", ["sails away", "backs away"] select (abs _rel < 60), "turns right"] select (_new + 1),
		_pos, typeOf _target, round _dist, round _rel]] call NIC_HAFM_fnc_gunLog;
};
_ship setVariable ["NIC_HAFM_ciwsTurn", [time + 2.5, _new, _pos, _target, _since, -1]];

if (_ship getVariable ["NIC_HAFM_ciwsTurning", false]) exitWith {};
_ship setVariable ["NIC_HAFM_ciwsTurning", true];
[{
	params ["_ship", "_handle"];
	(_ship getVariable ["NIC_HAFM_ciwsTurn", [-1, 0]]) params ["_until", "_turn"];
	if (!alive _ship || {time > _until}) exitWith {
		[_handle] call CBA_fnc_removePerFrameHandler;
		_ship setVariable ["NIC_HAFM_ciwsTurning", false];
	};
	if (_turn != 0) then {[_ship, _turn] call NIC_HAFM_fnc_hold};
}, 0, _ship] call CBA_fnc_addPerFrameHandler;
