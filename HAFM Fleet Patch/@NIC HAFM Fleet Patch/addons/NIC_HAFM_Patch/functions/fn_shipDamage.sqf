/*
	Own damage model for HAFM ships (HandleDamage, fires where the ship is local).

	Arma's own model does not fit: armor piercing rounds below the armor value do no hull damage at all (60 hits of a
	120 mm AP round on a 600 armor ship: 0), while the splash of HE rounds hits all parts at once and sinks a frigate with
	8 shells of 155 mm. Measured with the mod NIC HAFM Range Test, 25.12.2026.

	Every ship has a hull strength, one 120 mm AP round takes 1 point:
		(hit / 500) ^ 1.27 + (splash damage * splash radius / 6000) ^ 0.8
	Direct hits: 2 cruise missiles or 3 bombs of the GBU-12 class sink every ship.
	Autocannons do not hurt the hull of big ships, only turrets and other parts.
	Missiles and torpedoes of HAFM have fixed points (NIC_HAFM_ammoFixed), their config values are made for HAFM's armor values.
*/
params ["_ship", "", "_damage", "_source", "_projectile", "_index", "", "_hitPoint", ["_direct", true]];
// who hits the ship with a vehicle or boat, whatever the weapon is (fn_hitBy.sqf)
if (_projectile != "" && {!isNull _source}) then {
	private _veh = vehicle _source;
	if (_veh != _ship && {!(_veh isKindOf "CAManBase")}) then {
		private _list = _ship getVariable "NIC_HAFM_hitList";
		if (isNil "_list") then {_list = createHashMap; _ship setVariable ["NIC_HAFM_hitList", _list]};
		_list set [hashValue _veh, time];
	};
};
private _isHull = _index < 0 || {_hitPoint == ""};
private _old = if (_isHull) then {damage _ship} else {_ship getHitIndex _index};
if (_projectile == "") exitWith {_old};		// bumps into quays, waves, other ships
// charges near the hull are worked out in fn_charges.sqf, which knows their place
if ((_ship getVariable ["NIC_HAFM_charges", []]) isNotEqualTo [] && {_projectile isKindOf ["TimeBombCore", configFile >> "CfgAmmo"]}) exitWith {
	_ship setVariable ["NIC_HAFM_blast", time];
	_old
};

// strength of the ship
private _strength = _ship getVariable "NIC_HAFM_hull";
if (isNil "_strength") then {
	private _type = typeOf _ship;
	private _i = NIC_HAFM_hulls findIf {_type isKindOf (_x select 0)};
	_strength = if (_i < 0) then {40} else {(NIC_HAFM_hulls select _i) select 1};
	_ship setVariable ["NIC_HAFM_hull", _strength];
};
private _big = _strength > 10;

// points of the projectile, worked out once per class
(NIC_HAFM_ammoPoints getOrDefault [_projectile, [-1, false]]) params ["_points", "_always"];
if (_points < 0) then {
	private _cfg = configFile >> "CfgAmmo" >> _projectile;
	private _i = NIC_HAFM_ammoFixed findIf {_projectile isKindOf [_x select 0, configFile >> "CfgAmmo"]};
	if (_i >= 0) then {
		_points = (NIC_HAFM_ammoFixed select _i) select 1;
		_always = (NIC_HAFM_ammoFixed select _i) select 2;
	} else {
		private _splash = getNumber (_cfg >> "indirectHit") * getNumber (_cfg >> "indirectHitRange");
		_points = ((getNumber (_cfg >> "hit") max 0) / 500) ^ 1.27 + ((_splash max 0) / 6000) ^ 0.8;
	};
	NIC_HAFM_ammoPoints set [_projectile, [_points, _always]];
};
if (_isHull && {_points >= 0.03} && {!isNull _source}) then {[_ship, _source] call NIC_HAFM_fnc_attacked};
if (!_direct && {!_always}) then {_points = _points * 0.35;};		// near miss. Torpedoes always explode below the ship
private _loss = _points / (_strength * (NIC_HAFM_toughness max 25) / 100);
if (_big && {_points < 0.3}) then {_loss = 0;};
// no ship survives 2 cruise missiles or 3 bombs of the GBU-12 class, whatever its strength and the toughness setting are
if (_points >= 25) then {_loss = _loss max 0.51;} else {
	if (_points >= 15) then {_loss = _loss max 0.34;};
};

if (_isHull) exitWith {
	// Arma calls this several times per hit: the strongest call of a projectile in one frame counts
	(_ship getVariable ["NIC_HAFM_lastHit", [-1, "", 0, 0]]) params ["_frame", "_class", "_base", "_done"];
	if (_frame != diag_frameNo || {_class != _projectile}) then {_base = _old; _done = 0;};
	if (_points > 1.7 && {_loss > _done}) then {
		diag_log text format ["NIC_HAFM|DAMAGE|t=%1|%2|%3|%4|-%5 %6|hull %7 %6", time toFixed 1, typeOf _ship, _projectile, ["splash", "direct"] select _direct,
			(100 * _loss) toFixed 1, "%", (100 * (1 - ((_base + _loss) min 1))) toFixed 0];
	};
	_done = _done max _loss;
	_ship setVariable ["NIC_HAFM_lastHit", [diag_frameNo, _projectile, _base, _done]];
	(_base + _done) min 1
};

// the look of the hull follows its real state
if (_hitPoint == "HitBody" || {_hitPoint == "HitHull"}) exitWith {_old max ((damage _ship) min 0.95)};

// rifles and machine guns only scratch the paint of a big ship
if (_big && {_points < 0.03}) exitWith {_old};

// engine, turrets, guns: fail earlier than the hull, but not all at once from a single splash
_old max (_damage min (_old + ((_loss * 4) max ([0.25, 0.03] select _big))))
