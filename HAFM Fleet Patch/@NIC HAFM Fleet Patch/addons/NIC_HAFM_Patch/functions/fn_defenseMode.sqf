/*
	NIC HAFM Fleet Patch - self defence only, on or off (called by NIC HAFM Fleet: ship on its way to the tanker).
	Our own scripts read the ship variable. Arma's AI gunners at the cannons would still fire at everything they see, so they hold their fire;
	the CIWS against missiles and aircraft is fired by script and does not care. Turrets with missiles stay free for aircraft.
	[ship, on] call NIC_HAFM_fnc_defenseMode
*/
params ["_ship", "_on"];
_ship setVariable ["NIC_HAFM_selfDefense", _on, true];
{
	private _gunner = _ship turretUnit _x;
	private _weapons = _ship weaponsTurret _x;
	private _kinds = _weapons apply {
		private _mag = (getArray (configFile >> "CfgWeapons" >> _x >> "magazines")) param [0, ""];
		toLower getText (configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> _mag >> "ammo") >> "simulation")
	};
	if (!isNull _gunner && {local _gunner} && {!isPlayer _gunner} && {(_kinds arrayIntersect ["shotbullet", "shotshell"]) isNotEqualTo []} && {!("shotmissile" in _kinds)}) then {
		_gunner setUnitCombatMode (["YELLOW", "BLUE"] select _on);
		if (_on) then {_gunner doTarget objNull; _gunner doWatch objNull};
	};
} forEach allTurrets _ship;
