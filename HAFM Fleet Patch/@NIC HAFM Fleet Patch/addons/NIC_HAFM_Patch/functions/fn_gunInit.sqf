/*
	NIC HAFM Fleet Patch - deck guns, setup of one ship (called by the class init handler in XEH_preInit.sqf)

	HAFM's 76 / 100 / 127 / 130 mm guns are copies of an artillery gun with AI range 0, the AI never fires them by itself.
	fn_gunScan looks for a target every 2 s, fn_gunAim aims and fires (runs every frame, but only while there is a target),
	fn_gunPlan finds the way over hills for indirect fire, fn_gunFired sends the shell off, fn_gunImpact corrects the aim by the last miss.
	Aiming method from the mod NIC Vehicle Probe (method BALLISTIC). Runs on every machine, active only where the gunner is local.
	Debug (CBA setting NIC_HAFM_gunDebug): RPT lines NIC_HAFM|GUN|
*/
params ["_ship"];
if (_ship getVariable ["NIC_HAFM_gunInit", false]) exitWith {};
_ship setVariable ["NIC_HAFM_gunInit", true];

private _path = [];
private _weapon = "";
{
	private _t = _x;
	{
		if (_weapon == "" && {_x isKindOf ["mortar_155mm_AMOS", configFile >> "CfgWeapons"]}) then {
			_path = _t;
			_weapon = _x;
		};
	} forEach (_ship weaponsTurret _t);
} forEach allTurrets _ship;
if (_weapon == "") exitWith {		// no such gun: the tanker, or ships whose guns are fired by the AI
	if (_ship isKindOf "HAFM_GunBoat" || {_ship isKindOf "HAFM_Russen"}) then {[NIC_HAFM_fnc_gunOrders, [_ship], 3 + random 2] call CBA_fnc_waitAndExecute};
};

private _tcfg = [_ship, _path] call BIS_fnc_turretConfig;
private _muzzle = getText (_tcfg >> "gunBeg");
private _chamber = getText (_tcfg >> "gunEnd");
private _barrel = (_ship selectionPosition [_muzzle, "Memory"]) distance (_ship selectionPosition [_chamber, "Memory"]);
// strongest charge = flattest and fastest shot
private _wcfg = configFile >> "CfgWeapons" >> _weapon;
private _charge = 0;
{_charge = _charge max getNumber (_wcfg >> _x >> "artilleryCharge")} forEach getArray (_wcfg >> "modes");
if (_charge <= 0) then {_charge = 1};
private _charges = (getArray (_wcfg >> "modes")) apply {getNumber (_wcfg >> _x >> "artilleryCharge")};
_charges = (_charges arrayIntersect _charges) select {_x > 0};
if (_charges isEqualTo []) then {_charges = [_charge]};
_charges sort false;
private _v0 = 0;		// muzzle speed of the shells at full charge
{
	private _mcfg = configFile >> "CfgMagazines" >> _x;
	if (_v0 == 0 && {(getText (_mcfg >> "ammo")) isKindOf ["Sh_155mm_AMOS", configFile >> "CfgAmmo"]}) then {_v0 = getNumber (_mcfg >> "initSpeed")};
} forEach (_ship magazinesTurret _path);
if (_v0 <= 0) then {_v0 = 810};
// hit points of this turret: a gun that is shot up does not fire
private _hits = ("true" configClasses (_tcfg >> "HitPoints")) apply {getText (_x >> "name")};
_hits = _hits select {_x != ""};

_ship setVariable ["NIC_HAFM_gun", [_path, _weapon, _muzzle, _chamber, _barrel, _charge, (abs getNumber (_tcfg >> "maxTurn")) min 180, _hits, _charges, _v0, getNumber (_tcfg >> "maxElev")]];
_ship addEventHandler ["Fired", {_this call NIC_HAFM_fnc_gunFired}];
[_ship, "INIT", format ["%1, turret %2, barrel %3 m, charge %4, hit points %5", _weapon, _path, _barrel toFixed 1, _charge toFixed 2, _hits]] call NIC_HAFM_fnc_gunLog;
[NIC_HAFM_fnc_gunScan, [_ship], 3 + random 2] call CBA_fnc_waitAndExecute;
