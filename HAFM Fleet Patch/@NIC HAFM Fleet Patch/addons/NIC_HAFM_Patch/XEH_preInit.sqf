/*
	NIC HAFM Fleet Patch - boats carried on a ship cannot be damaged while attached.

	HAFM creates its zodiacs / RHIBs on the server and attaches them to the ship's deck. Attached boats can get damaged
	or explode (ship movement, hits on the ship), especially in multiplayer. A HandleDamage handler on every HAFM boat
	keeps the damage at 0 as long as the boat is attached to something; released boats take damage normally.
	HandleDamage only fires where the boat is local, so the handler is added on every machine (CBA class init, also for
	boats that already exist and for players joining later). When the ship is destroyed, HAFM detaches and destroys
	its boats with setDamage, which does not go through HandleDamage.
*/
// HSY-56A: the barrels stop at 5 degrees. Shells follow the aim instead, for players only with NIC_HAFM_gunElevOn = true until it is clear
// whether their sight follows the aim or the barrel
["HAFM_GunBoat", "fired", {if (!isPlayer (_this param [7, objNull]) || {missionNamespace getVariable ["NIC_HAFM_gunElevOn", false]}) then {_this call NIC_HAFM_fnc_gunElev}}] call CBA_fnc_addClassEventHandler;

// 76 mm of the HSY-56A and the Roussen: HAFM's sound ends at 1500 m, this one carries 2000 m = 80 % of a Slammer (Chris, 28.12.2026)
["Ship_F", "fired", {
	params ["", "_weapon", "", "", "", "", "_shell"];
	if (_weapon != "HAFM_cannon_76mm" || {!local _shell}) exitWith {};
	playSound3D ["A3\Sounds_F\arsenal\weapons_vehicles\cannon_155mm\CannonHeavy_distShot.wss", objNull, false, getPosASL _shell, 4, 1.1, 2000];
}] call CBA_fnc_addClassEventHandler;

["Boat_F", "init", {
	params ["_boat"];
	if ((typeOf _boat) find "HAFM_" != 0) exitWith {};
	if (_boat getVariable ["NIC_HAFM_boatEH", false]) exitWith {};
	_boat setVariable ["NIC_HAFM_boatEH", true];
	_boat addEventHandler ["HandleDamage", {
		params ["_unit"];
		if (!isNull attachedTo _unit) then {0}
	}];
}, true, [], true] call CBA_fnc_addClassEventHandler;

/*
	Settings: both mods share the page "NIC HAFM Fleet", the sections are sorted by their names (Chris, 28.12.2026).
	Debug mode is the main switch: off = every variable of the list gets its "off" value, whatever its own box says, and its row is grey
	(fn_debugApply.sqf, fn_optionsGui.sqf). NIC HAFM Fleet adds its own ones to the list.
*/
[
	"NIC_HAFM_debug", "CHECKBOX",
	["Debug mode", "Main switch for everything in this section. Off for real missions. The settings below keep their values while it is off."],
	["NIC HAFM Fleet", "6. Debug and tests"], false, 1
] call CBA_fnc_addSetting;
NIC_HAFM_debugList = [["NIC_HAFM_ciwsDebug", false], ["NIC_HAFM_gunDebug", false], ["NIC_HAFM_cruiseMarkers", false], ["NIC_HAFM_missileCam", false]];
["CBA_SettingChanged", {_this call NIC_HAFM_fnc_debugApply}] call CBA_fnc_addEventHandler;
["CBA_settingsInitialized", {["NIC_HAFM_debug"] call NIC_HAFM_fnc_debugApply}] call CBA_fnc_addEventHandler;

// gun CIWS against infantry (NIC_HAFM_fnc_ciwsInfantry); the server's value applies to everyone
[
	"NIC_HAFM_ciwsInfantryRange", "SLIDER",
	["CIWS vs infantry: range (m)", "Gun CIWS of HAFM ships fire at enemy soldiers on foot and light vehicles (cars, MRAPs, wheeled APCs, boats, static weapons) within this range, with a free line of fire and only while no missile is within reach. 0 = off."],
	["NIC HAFM Fleet", "2. Guns"], [0, 4000, 2500, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_ciwsSpares", "SLIDER",
	["CIWS guns: spare magazines", "Spare magazines of every CIWS gun. Changing an empty magazine takes 30-60 s, the gun is silent meanwhile, against missiles as well."],
	["NIC HAFM Fleet", "2. Guns"], [0, 20, 4, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_cruiseUpdate", "SLIDER",
	["Cruise missiles: target update (s)", "A cruise missile launched at a moving object (ship variable NIC_HAFM_cruiseTarget) gets the object's current position every this many seconds during the cruise. 0 = never (fixed coordinate)."],
	["NIC HAFM Fleet", "3. Cruise missiles"], [0, 120, 30, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_ciwsDebug", "CHECKBOX",
	["CIWS vs infantry: debug log", "Writes the CIWS decisions to the RPT (lines start with NIC_HAFM|CIWS): target, line of fire, bursts, and a scan summary every 10 s."],
	["NIC HAFM Fleet", "6. Debug and tests"], false, 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_cruiseMarkers", "CHECKBOX",
	["Cruise missiles: show on the map", "Yellow triangle and line for every cruise missile, until 2 minutes after the impact."],
	["NIC HAFM Fleet", "6. Debug and tests"], true, 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_alertRadius", "SLIDER",
	["Cruise missiles: warning radius (m)", "Players within this distance to the impact point get a warning of the HQ with countdown and escape route. 0 = no warning."],
	["NIC HAFM Fleet", "3. Cruise missiles"], [0, 500, 200, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_missileCam", "CHECKBOX",
	["Cruise missiles: camera", "Small picture top right which follows a cruise missile until the impact, one at a time. Needs picture-in-picture in the video options."],
	["NIC HAFM Fleet", "6. Debug and tests"], true, 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_minCruiseAltitude", "SLIDER",
	["Cruise missiles minimum cruise altitude (m)", "The minimum value of a height band a cruise missile will stay in whlie in cruise phase."],
	["NIC HAFM Fleet", "3. Cruise missiles"], [30, 200, 80, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_maxCruiseAltitude", "SLIDER",
	["Cruise missiles maximum cruise altitude (m)", "The maximum value of a height band a cruise missile will stay in whlie in cruise phase."],
	["NIC HAFM Fleet", "3. Cruise missiles"], [50, 300, 100, 0], 1
] call CBA_fnc_addSetting;

/*
	Leave a HAFM ship under way. HAFM switches ejecting off (driverCanEject / cargoCanEject = 0), so there is no exit while the
	ship moves. This action puts the player into the water beside the ship, clear of the hull.
*/
["Ship_F", "init", {
	params ["_ship"];
	if (!hasInterface || {(typeOf _ship) find "HAFM_" != 0}) exitWith {};
	if (_ship getVariable ["NIC_HAFM_leaveAction", false]) exitWith {};
	_ship setVariable ["NIC_HAFM_leaveAction", true];
	_ship addAction ["<t color='#2fcc00'>Jump overboard</t>", {
		params ["_ship", "_unit"];
		(0 boundingBoxReal _ship) params ["_min", "_max"];
		private _beam = ((((_max select 0) - (_min select 0)) / 2) min 20) + 5;
		private _pos = _ship modelToWorldWorld [_beam, 0, 0];
		_pos set [2, ((getTerrainHeightASL _pos) max 0) + 0.3];
		moveOut _unit;
		[{isNull objectParent (_this select 0)}, {
			params ["_unit", "_pos"];
			_unit setPosASL _pos;
			_unit setVelocity [0, 0, 0];
		}, [_unit, _pos], 3] call CBA_fnc_waitUntilAndExecute;
	}, nil, 0.5, false, true, "", "objectParent _this == _target && {alive _target}"];
}, true, [], true] call CBA_fnc_addClassEventHandler;

/*
	Own damage model for the ships (NIC_HAFM_fnc_shipDamage). Hull strength in hits of a 120 mm AP round.
	HandleDamage only fires where the ship is local, so the handler is added on every machine.
*/
NIC_HAFM_ammoPoints = createHashMap;
// [ammo class with its children, points, full effect without a direct hit]
NIC_HAFM_ammoFixed = [
	["HAFM_3M54T", 40, false],			// supersonic anti-ship missile: 2 sink every ship
	["HAFM_UGM84D", 24, false],			// Harpoon, Exocet, YJ-83 and the like: 3 sink every ship
	["Tomahawk", 30, false],			// cruise missiles of HAFM: 2
	["HAFM_TorpAmmo_MK46", 24, true], ["HAFM_TorpAmmo_MK50", 24, true], ["HAFM_TorpAmmo_YU7", 24, true],	// light torpedoes: 3
	["HAFM_TorpAmmo_DM2A4", 60, true],	// heavy torpedoes: 2
	["B_100mm_HE", 0.6, false]			// HAFM's 100 mm gun has the values of a big bomb
];
NIC_HAFM_hulls = [
	["HAFM_CB90", 2.5], ["HAFM_GunBoat", 15], ["HAFM_Russen", 15], ["HAFM_BUYAN", 25], ["HAFM_MEKO_TN", 60], ["HAFM_Admiral", 60],
	["HAFM_FREMM", 70], ["HAFM_Replenishment", 70], ["HAFM_052C", 80], ["HAFM_ABurke", 90]
];
[
	"NIC_HAFM_toughness", "SLIDER",
	["Ships: toughness (%)", "How much the HAFM ships can take. 100 = a destroyer sinks after about 80 rounds of 120 mm AP, 25 of 188 mm AP, 60 of 155 mm HE, 16 SDB. 3 GBU-12 or 2 cruise missiles always sink every ship."],
	["NIC HAFM Fleet", "1. Difficulty"], [25, 400, 100, 0], 1
] call CBA_fnc_addSetting;
["Ship_F", "init", {
	params ["_ship"];
	if ((typeOf _ship) find "HAFM_" != 0 || {_ship getVariable ["NIC_HAFM_damageEH", false]}) exitWith {};
	_ship setVariable ["NIC_HAFM_damageEH", true];
	_ship addEventHandler ["HandleDamage", {_this call NIC_HAFM_fnc_shipDamage}];
}, true, [], true] call CBA_fnc_addClassEventHandler;

/*
	Deck guns: fire by script at spotted enemy vehicles and boats in direct line (NIC_HAFM_fnc_gunInit and the other gun functions).
*/
[
	"NIC_HAFM_gunRange", "SLIDER",
	["Deck guns: range (m)", "The big guns of HAFM ships (100 mm and the like) fire at spotted enemy infantry, vehicles, static weapons and boats within this range, with a free line of fire. 0 = off."],
	["NIC HAFM Fleet", "2. Guns"], [0, 5000, 4000, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_gunRangeIndirect", "SLIDER",
	["Deck guns: range for drone reports (m)", "Targets reported by the ship's drones are shelled up to this distance, over hills as well. Every gun ends at its own reach: 130 mm 23 km, 100 mm about 15 km."],
	["NIC HAFM Fleet", "2. Guns"], [0, 24000, 24000, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_gunDifficulty", "SLIDER",
	["Ships: difficulty (0-7)", "From 3 on ships fire cruise missiles at tanks, APCs and artillery which hit them, from 5 on at tanks and artillery reported by drones, from 6 on at wheeled APCs as well. Deck guns: 0 = slow and sloppy: a shot about every 14 s, the first one about 5 % of the distance off. 7 = fast and nasty: every 3 s, 1.5 % off, and the aim is corrected much faster."],
	["NIC HAFM Fleet", "1. Difficulty"], [0, 7, 3, 0], 1
] call CBA_fnc_addSetting;
[
	"NIC_HAFM_gunDebug", "CHECKBOX",
	["Deck guns: debug log", "Writes targets, shots and impacts of the deck guns to the RPT (lines start with NIC_HAFM|GUN)."],
	["NIC HAFM Fleet", "6. Debug and tests"], true, 1
] call CBA_fnc_addSetting;
["Ship_F", "init", {
	params ["_ship"];
	if ((typeOf _ship) find "HAFM_" != 0) exitWith {};
	[_ship] call NIC_HAFM_fnc_gunInit;
	if !(_ship getVariable ["NIC_HAFM_airWatchOn", false]) then {
		_ship setVariable ["NIC_HAFM_airWatchOn", true];
		[NIC_HAFM_fnc_airWatch, [_ship], 3 + random 1] call CBA_fnc_waitAndExecute;
		[NIC_HAFM_fnc_samWatch, [_ship], 5 + random 2] call CBA_fnc_waitAndExecute;
	};
	if (!(_ship isKindOf "HAFM_CB90") && {!(_ship getVariable ["NIC_HAFM_groundOn", false])}) then {
		_ship setVariable ["NIC_HAFM_groundOn", true];
		[NIC_HAFM_fnc_ground, [_ship], 5] call CBA_fnc_waitAndExecute;
	};
}, true, [], true] call CBA_fnc_addClassEventHandler;

NIC_HAFM_alertSafe = 200;		// m from the impact point, from there on the warning says take cover
// cruise missiles in the air, for everybody who wants to shoot them down (Mammoth, later the radar dome): [missile, side of the ship]. Server only
if (isServer) then {
	NIC_HAFM_cruiseFlying = [];
	["NIC_HAFM_cruiseFlying", {
		params ["_missile", "_side"];
		NIC_HAFM_cruiseFlying = (NIC_HAFM_cruiseFlying select {alive (_x select 0)}) + [[_missile, _side]];
		if (local _missile) then {
			private _near = (_missile nearEntities [["Ship"], 1500]) select {(typeOf _x) find "HAFM_" == 0 && {side group effectiveCommander _x == _side}};
			private _ship = _near param [0, objNull];
			_missile setVariable ["NIC_HAFM_from", _ship];
			_missile setVariable ["NIC_HAFM_launchPos", getPosASL _missile];
			(_ship getVariable ["NIC_HAFM_orderPos", [[], -100]]) params ["_orderPos", "_orderTime"];
			if (time - _orderTime < 15) then {_missile setVariable ["NIC_HAFM_orderPos", _orderPos]};
			[NIC_HAFM_fnc_cruiseAlert, [_missile, time], 1] call CBA_fnc_waitAndExecute;
			_missile addEventHandler ["Explode", {
				params ["_shell", "_pos"];
				private _near = ((ASLToAGL _pos) nearEntities [["LandVehicle"], 300]) apply {[round ((getPosASL _x) distance _pos), typeOf _x]};
				_near sort true;
				diag_log text format ["NIC_HAFM|CRUISEHIT|t=%1|%2 m above the ground|vehicles nearby %3", time toFixed 1, round ((ASLToATL _pos) select 2), _near select [0, 3]];
				// Arma's own splash first
				[NIC_HAFM_fnc_cruiseBlast, [_pos, _shell getVariable ["NIC_HAFM_from", objNull]], 0.2] call CBA_fnc_waitAndExecute;
			}];
		};
	}] call CBA_fnc_addEventHandler;
};

// drone warner (item), every machine with a player
if (hasInterface) then {
	[] call NIC_HAFM_fnc_camEnd;		// picture left over from before a restart
	{addMissionEventHandler [_x, {[] call NIC_HAFM_fnc_camEnd}]} forEach ["Loaded", "Ended"];
	// volume of the beep, kept in the player's profile
	NIC_HAFM_beepVolume = profileNamespace getVariable ["NIC_HAFM_beepVolume", 40];
	if !(NIC_HAFM_beepVolume isEqualType 0) then {NIC_HAFM_beepVolume = 40};
	[{!isNull player}, {
		[] call NIC_HAFM_fnc_droneWarner;
		// double click on the item in the inventory: "Volume Control"
		["NIC_HAFM_DroneWarner", "CONTAINER", ["STR_NIC_HAFM_WARNER_MENU", "STR_NIC_HAFM_WARNER_MENU_TIP"], nil, "", {true}, {
			[{
				private _parent = findDisplay 602;
				if (isNull _parent) then {_parent = findDisplay 46};
				_parent createDisplay "NIC_HAFM_VolumeDialog";
			}] call CBA_fnc_execNextFrame;
			false
		}, false, [], "NIC_HAFM_beepVolumeMenu"] call CBA_fnc_addItemContextMenuOption;
	}] call CBA_fnc_waitUntilAndExecute;
};
