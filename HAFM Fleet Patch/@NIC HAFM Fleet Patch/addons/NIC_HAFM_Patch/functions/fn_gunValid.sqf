/*
	NIC HAFM Fleet Patch - deck guns: may the gun fire at this target? (not checked here: who spotted it, line of fire)
	Enemy soldiers on foot (not in the water), crewed enemy vehicles, static weapons, boats and parked aircraft inside the range (unmanned ones too). No friends or civilians close to it.
*/
params ["_ship", "_t", "_side", "_range"];
if (!alive _t) exitWith {false};
private _man = _t isKindOf "CAManBase";
if (_man && {(velocity _t) select 2 < -10}) exitWith {false};		// free fall
if (_man && {!isNull objectParent _t || {captive _t} || {lifeState _t == "INCAPACITATED"}}) exitWith {false};
private _crew = (crew _t) select {alive _x};
if (_crew isEqualTo [] || {_t isKindOf "Air" && {!isTouchingGround _t}}) exitWith {false};		// parked aircraft are targets, flying ones are not
([_t] call NIC_HAFM_fnc_depth) params ["_depth", "_swims"];
if (_swims || {_depth > 1.5}) exitWith {false};		// swimmers are a job for the CIWS, dived boats are out of reach
private _cmd = _crew select 0;
if (captive _cmd || {_side getFriend (side group _cmd) >= 0.6}) exitWith {false};
private _d = _ship distance2D _t;
if (_d > _range || {_d < 150}) exitWith {false};
((_t nearEntities [["CAManBase", "LandVehicle", "Ship"], 40 + 0.02 * _d]) findIf {
	private _men = (crew _x) select {alive _x};
	_x != _t && {_men isNotEqualTo []} && {_side getFriend (side group (_men select 0)) >= 0.6}
}) < 0
