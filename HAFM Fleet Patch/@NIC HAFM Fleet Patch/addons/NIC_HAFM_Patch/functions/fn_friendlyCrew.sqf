/*
	NIC HAFM Fleet Patch - may the player use the actions on the outside of this ship (get in, zodiacs, cranes, helipad, rearm)?
	Not as long as an enemy of the player lives and is conscious on board. Called by the conditions in config.cpp.
	ship call NIC_HAFM_fnc_friendlyCrew
*/
params ["_ship"];
private _side = side group player;
((crew _ship) findIf {alive _x && {lifeState _x != "INCAPACITATED"} && {(side group _x) getFriend _side < 0.6}}) < 0
