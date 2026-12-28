/*
	NIC_HAFM_fnc_loadout052D
	Type 052D, Admiral Grigorovich and Buyan after HAFM's ship setup (server): 4 anti-ship missiles instead of 8.
	HAFM keeps 2 x 4 anti-ship tubes in "Anti-Ship Tube Status" ([state, label, control id], state: -1 not available,
	0 empty, 1 reloading, 2 ready). The last two tubes on each side are marked not available (-1): HAFM's panel shows no
	tube there, its fire script only uses ready tubes and its rearm script only refills empty ones.
	HAFM's ship AI counts its anti-ship missiles separately ("AI Harpoon"), so that is set to 4 as well.
	Parameters: _ship (Object)
*/
params [["_ship", objNull]];
if (!isServer || {isNull _ship}) exitWith {};

private _tubes = _ship getVariable ["Anti-Ship Tube Status", []];
if (count _tubes == 2) then {
	{
		{
			if (_forEachIndex >= 2) then {_x set [0, -1]};
		} forEach _x;
	} forEach _tubes;
	_ship setVariable ["Anti-Ship Tube Status", _tubes, true];
};
_ship setVariable ["AI Harpoon", 4, true];
