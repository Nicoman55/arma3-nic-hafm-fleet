/*
	Test: brings a ship below one of its limits.
	[ship, "deplete fuel" / "deplete ammo" / "deplete health"] call NIC_SERVICE_fnc_deplete
*/
params ["_ship", "_kind"];
switch (_kind) do {
	case "deplete fuel": {_ship setFuel 0.2;};
	case "deplete health": {_ship setDamage [(damage _ship) max 0.55, false];};
	case "deplete ammo": {		// the main gun. CIWS and missiles stay, the way is long
		{
			while {_x in (_ship magazinesTurret [0])} do {_ship removeMagazineTurret [_x, [0]];};
		} forEach +(_ship magazinesTurret [0]);
	};
};
