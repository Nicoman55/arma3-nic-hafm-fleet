/*
	Test: one ship of the chosen class 800 to 1200 m from the player, it joins the fleet at once.
*/
private _class = NIC_PATROL_shipClass;
if (_class == "") exitWith {systemChat "Fleet: no HAFM ships found. Is HAFM loaded?";};
([_class] call NIC_PATROL_fnc_draft) params ["_least", "", "_room"];
private _clear = _room + 40;
private _pos = [];
{
	private _depth = _x;
	for "_t" from 1 to 300 do {
		private _p = (player getPos [800 + random 400, random 360]) select [0, 2];
		private _around = [_p];
		for "_a" from 0 to 315 step 45 do {_around pushBack [(_p select 0) + _clear * sin _a, (_p select 1) + _clear * cos _a];};
		if (
			_around findIf {getTerrainHeightASL _x > -_depth || {_x findIf {_x < 0 || _x > worldSize} >= 0}} < 0
			&& {((_p + [0]) nearEntities [["Ship"], 400]) isEqualTo []}
		) exitWith {_pos = _p;};
	};
	if (_pos isNotEqualTo []) exitWith {};
} forEach [NIC_PATROL_depth max _least, _least];
if (_pos isEqualTo []) exitWith {systemChat "Fleet: no water deep enough within 800 to 1200 m. Move closer to deep water.";};

// heading with the most free water ahead
private _dir = 0;
private _bestLen = -1;
private _turn = random 360;
for "_a" from 0 to 345 step 15 do {
	private _d = (_a + _turn) % 360;
	private _len = 0;
	while {_len < 3000 && {[_pos, _pos getPos [_len + 300, _d], 0, _least] call NIC_PATROL_fnc_lineClear}} do {_len = _len + 300;};
	if (_len > _bestLen) then {_bestLen = _len; _dir = _d;};
};
private _ship = [_class, _pos, _dir] call NIC_FLEET_fnc_createShip;
if (!isNull _ship) then {[_ship] call NIC_FLEET_fnc_addShip;};
