/*
	NIC HAFM Fleet Patch - deck guns: free line of fire? Starts in front of the muzzle, so the own superstructure blocks as well.
	Returns 0 = free, 1 = the own ship is in the way or the target is outside the gun's arc (the ship has to turn), 2 = something else.
	Something in the way closer than 15 m to the target does not matter, the shell explodes there.
*/
params ["_ship", "_t"];
(_ship getVariable "NIC_HAFM_gun") params ["", "", "", "_chamber", "_barrel", "", "_arc"];
private _rel = _ship getRelDir _t;
if (_rel > 180) then {_rel = _rel - 360};
if (abs _rel > _arc) exitWith {1};
private _a = _ship modelToWorldVisualWorld (_ship selectionPosition [_chamber, "Memory"]);
private _b = aimPos _t;
_a = _a vectorAdd ((_a vectorFromTo _b) vectorMultiply (_barrel + 1.5));
private _hit = lineIntersectsSurfaces [_a, _b, _t, objNull, true, 1, "FIRE", "GEOM"];
if (_hit isEqualTo [] || {(((_hit select 0) select 0) distance _b) < 15}) exitWith {0};
private _obj = (_hit select 0) select 2;
[2, 1] select (_obj == _ship || {!isNull attachedTo _obj && {attachedTo _obj == _ship}})
