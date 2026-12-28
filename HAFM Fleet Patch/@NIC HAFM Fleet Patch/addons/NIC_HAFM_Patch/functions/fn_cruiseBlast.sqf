/*
	NIC HAFM Fleet Patch - 450 kg warhead next to a vehicle. Arma's splash often leaves tanks alive a few metres away (Chris, 27.12.2026: two hits
	below 10 m, tank still fighting. Own test: 2 of 3). Here everything on the ground within 10 m of the hull is destroyed, up to 20 m it loses half
	of its health. Mammoths lose half within 10 m, a third up to 20 m. Called by an Explode handler where the missile is local.
	[position ASL, firing ship or objNull] call NIC_HAFM_fnc_cruiseBlast
*/
params ["_pos", ["_ship", objNull]];
private _agl = ASLToAGL _pos;
{
	private _veh = _x;
	if (alive _veh && {!(_veh isKindOf "Air") || {isTouchingGround _veh}}) then {
		// distance to the hull, not to its centre
		private _p = _veh worldToModel _agl;
		(0 boundingBoxReal _veh) params ["_min", "_max"];
		private _sum = 0;
		{_sum = _sum + (((_min select _forEachIndex) - _x) max (_x - (_max select _forEachIndex)) max 0) ^ 2} forEach _p;
		private _dist = sqrt _sum;
		if (_dist < 20) then {
			private _loss = [0.5, 1] select (_dist < 10);
			if (_veh isKindOf "HTNK") then {_loss = [0.34, 0.5] select (_dist < 10)};
			private _before = damage _veh;
			_veh setDamage [(_before + _loss) min 1, true, _ship, effectiveCommander _ship];
			diag_log text format ["NIC_HAFM|BLAST|t=%1|%2|%3 m from the hull|damage %4 -> %5", time toFixed 1, typeOf _veh, _dist toFixed 1, _before toFixed 2, ((_before + _loss) min 1) toFixed 2];
		};
	};
} forEach (_agl nearEntities [["LandVehicle", "Air"], 35]);
