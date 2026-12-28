/*
	NIC HAFM Fleet Patch - explosive charges close to the hull (called once per second by fn_airWatch.sqf).
	Arma's HandleDamage knows neither the place of the explosion nor how many charges went off at once. So every charge near the ship is
	watched each frame; when it is gone and has exploded, the damage is worked out here:
	  below the water line and within 1.5 m of the hull: demo charge 8 points, satchel 24 (at least 34 %: three sink every ship), others by their
	  power. Fades out to nothing at 10 m. At the stern the propulsion suffers as well. Above the water: like a direct hit in fn_shipDamage.sqf.
	Ship variable NIC_HAFM_charges: [charge, class, last position ASL, shot parents]
*/
params ["_ship"];
private _list = _ship getVariable ["NIC_HAFM_charges", []];
private _known = _list apply {_x select 0};
private _reach = (((0 boundingBoxReal _ship) select 1) select 1) + 25;
{
	if (!(_x in _known) && {_x isKindOf "TimeBombCore"} && {_x distance _ship < _reach}) then {
		_known pushBack _x;
		_list pushBack [_x, typeOf _x, getPosASL _x, getShotParents _x];
		[_ship, "CHARGE", format ["%1 at the hull, %2 m below the water", typeOf _x, (-((getPosASL _x) select 2)) toFixed 1]] call NIC_HAFM_fnc_gunLog;
	};
} forEach ((attachedObjects _ship) + allMines);
_ship setVariable ["NIC_HAFM_charges", _list];
if (_list isEqualTo [] || {_ship getVariable ["NIC_HAFM_chargesOn", false]}) exitWith {};
_ship setVariable ["NIC_HAFM_chargesOn", true];
[{
	params ["_ship", "_handle"];
	private _list = _ship getVariable ["NIC_HAFM_charges", []];
	private _keep = [];
	{
		_x params ["_charge", "_class", "_pos", "_parents"];
		if (alive _charge) then {
			_x set [2, getPosASL _charge];
			if (_charge distance _ship < 300) then {_keep pushBack _x};
		} else {
			// exploded, or only picked up / defused? Whoever does that is next to it and alive
			private _blast = time - (_ship getVariable ["NIC_HAFM_blast", -10]) < 0.5;
			if (_blast || {((ASLToAGL _pos nearEntities ["CAManBase", 4]) findIf {alive _x}) < 0}) then {
				[_ship, _class, _pos, _parents] call NIC_HAFM_fnc_chargeHit;
			};
		};
	} forEach _list;
	_ship setVariable ["NIC_HAFM_charges", _keep];
	if (_keep isEqualTo [] || {!alive _ship}) then {
		[_handle] call CBA_fnc_removePerFrameHandler;
		_ship setVariable ["NIC_HAFM_chargesOn", false];
	};
}, 0, _ship] call CBA_fnc_addPerFrameHandler;
