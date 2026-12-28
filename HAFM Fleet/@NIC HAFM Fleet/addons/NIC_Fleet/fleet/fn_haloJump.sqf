/*
	Test action: HALO jump. Opens the map, one left click and the player falls from NIC_FLEET_jumpHeight (CBA setting) above that place,
	with everything he carries. Same idea as the jump of KP Liberation (do_halo.sqf), but exactly at the clicked place, and the backpack
	comes back in the water as well, so that divers have their charges.
	[] call NIC_FLEET_fnc_haloJump
*/
if (!hasInterface || {!alive player}) exitWith {};
if (!isNil "NIC_FLEET_jumpEH") then {removeMissionEventHandler ["MapSingleClick", NIC_FLEET_jumpEH]};
NIC_FLEET_jumpEH = addMissionEventHandler ["MapSingleClick", {
	params ["", "_pos"];
	removeMissionEventHandler ["MapSingleClick", _thisEventHandler];
	NIC_FLEET_jumpEH = nil;
	openMap false;
	if (!alive player) exitWith {};
	[_pos] spawn {
		params ["_pos"];
		private _unit = player;
		if (!isNull objectParent _unit) then {
			moveOut _unit;
			sleep 0.5;
		};
		// the parachute needs the place on the back: remember the backpack with everything in it
		private _pack = (getUnitLoadout _unit) param [5, []];
		if (_pack isNotEqualTo [] && {(_pack select 0) isKindOf "B_Parachute"}) then {_pack = []};
		removeBackpack _unit;
		_unit addBackpack "B_Parachute";
		_unit setUnitFreefallHeight 50;		// the parachute opens from 50 m on instead of 100 m, as in our KP Liberation
		_unit setVelocity [0, 0, 0];
		_unit setPosASL [_pos select 0, _pos select 1, ((getTerrainHeightASL _pos) max 0) + NIC_FLEET_jumpHeight];
		systemChat format ["HALO jump from %1 m. Good luck!", round NIC_FLEET_jumpHeight];
		if (_pack isEqualTo []) exitWith {};

		sleep 3;
		waitUntil {
			sleep 0.5;
			!alive _unit || {isNull objectParent _unit && {isTouchingGround _unit || {([_unit] call NIC_HAFM_fnc_depth) select 1} || {([_unit] call NIC_HAFM_fnc_depth) select 0 > 0}}}
		};
		if (!alive _unit) exitWith {};
		sleep 1;
		removeBackpack _unit;
		_unit addBackpack (_pack select 0);
		clearAllItemsFromBackpack _unit;
		private _box = backpackContainer _unit;
		{
			_x params ["_what", ["_count", 1], ["_ammo", -1]];
			call {
				if (_what isEqualType []) exitWith {_box addWeaponWithAttachmentsCargoGlobal [_what, _count]};
				if (_count isEqualType true) exitWith {_box addItemCargoGlobal [_what, 1]};		// vest or uniform in the backpack
				if (isClass (configFile >> "CfgMagazines" >> _what)) exitWith {_box addMagazineAmmoCargo [_what, _count, [_ammo, 1] select (_ammo < 0)]};
				_box addItemCargoGlobal [_what, _count];
			};
		} forEach (_pack param [1, []]);
		systemChat "Your backpack is back.";
	};
}];
openMap true;
hint "HALO jump: left click on the map.\n\nClose the map to cancel.";
[] spawn {
	private _limit = diag_tickTime + 3;
	waitUntil {sleep 0.1; visibleMap || {diag_tickTime > _limit}};
	if (!visibleMap) then {hint "The map did not open. Do you carry a map?"};
	waitUntil {sleep 0.1; !visibleMap};
	sleep 0.5;
	if (!isNil "NIC_FLEET_jumpEH") then {
		removeMissionEventHandler ["MapSingleClick", NIC_FLEET_jumpEH];
		NIC_FLEET_jumpEH = nil;
	};
	hintSilent "";
};
