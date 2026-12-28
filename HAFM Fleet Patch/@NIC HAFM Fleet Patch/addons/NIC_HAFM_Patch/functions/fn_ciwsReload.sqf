/*
	NIC HAFM Fleet Patch - gun CIWS: load a spare magazine (called by fn_ciwsSearch.sqf when the gun is empty)

	HAFM gives every gun one magazine. The spares are only counted (ship variable NIC_HAFM_ciwsSpare_<gun>, public), the magazine
	in the gun is filled up again after 30-60 s. Until then the gun is silent, against missiles as well.
	Several real magazines would not work: HAFM's scripts read the ammo of one magazine only.
	Runs where the CIWS gunner is local.
*/
params ["_ship", "_pos", "_turret", "_magazine"];
private _busyKey = format ["NIC_HAFM_ciwsReload_%1", _pos];
if (_ship getVariable [_busyKey, false]) exitWith {};
private _spareKey = format ["NIC_HAFM_ciwsSpare_%1", _pos];
private _spare = _ship getVariable [_spareKey, NIC_HAFM_ciwsSpares];
if (_spare < 1) exitWith {};
_ship setVariable [_busyKey, true];
private _time = 30 + random 30;
diag_log text format ["NIC_HAFM|CIWS|t=%1|%2 (%3)|ciws %4|RELOAD|empty, %5 spare magazines, ready in %6 s", round time, typeOf _ship, netId _ship, _pos, _spare, round _time];
[{
	params ["_ship", "_pos", "_turret", "_magazine", "_busyKey", "_spareKey", "_spare"];
	if (!alive _ship) exitWith {};
	_ship setVariable [_busyKey, false];
	private _full = getNumber (configFile >> "CfgMagazines" >> _magazine >> "count");
	_ship setMagazineTurretAmmo [_magazine, _full, _turret];
	if ((_ship magazineTurretAmmo [_magazine, _turret]) < _full) then {		// Arma has removed the empty magazine
		_ship removeMagazinesTurret [_magazine, _turret];
		_ship addMagazineTurret [_magazine, _turret, _full];
	};
	_ship setVariable [_spareKey, _spare - 1, true];
	diag_log text format ["NIC_HAFM|CIWS|t=%1|%2 (%3)|ciws %4|RELOADED|%5 rounds, %6 spare magazines left", round time, typeOf _ship, netId _ship, _pos,
		_ship magazineTurretAmmo [_magazine, _turret], _spare - 1];
}, [_ship, _pos, _turret, _magazine, _busyKey, _spareKey, _spare], _time] call CBA_fnc_waitAndExecute;
