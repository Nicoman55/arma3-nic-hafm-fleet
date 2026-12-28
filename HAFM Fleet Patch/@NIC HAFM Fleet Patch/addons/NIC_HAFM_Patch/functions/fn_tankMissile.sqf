/*
	NIC HAFM Fleet Patch - is this tank a job for the cruise missiles? Then the deck gun leaves it alone (Chris, 27.12.2026: shells hardly hurt tanks).
	Difficulty 5-7: tanks reported by drones and tanks which hit the ship, 3-4: only those which hit the ship.
	While the next missile at reported tanks is not ready yet, the gun fires (Chris, 27.12.2026).
	Not without a missile for it (reserve, 2 missiles per tank), closer than 1200 m, with own people within 200 m, or with a player in command.
	[ship, target] call NIC_HAFM_fnc_tankMissile
*/
params ["_ship", "_tank"];
private _level = round NIC_HAFM_gunDifficulty;
if (_level < 3 || {!(_tank isKindOf "Tank")}) exitWith {false};
private _silo = (_ship getVariable ["Silo Status", [0]]) select 0;
if (_silo < 1 || {_ship distance2D _tank <= (missionNamespace getVariable ["NIC_HAFM_strikeMin", 1200])} || {isPlayer effectiveCommander _ship} || {isPlayer driver _ship}) exitWith {false};
private _key = hashValue _tank;
private _entry = (_ship getVariable ["NIC_HAFM_attackers", createHashMap]) getOrDefault [_key, []];
private _fired = _entry param [3, 0];
if (_fired >= 2 && {time - (_entry param [4, -1]) > 40}) exitWith {false};		// two missiles were not enough
if (count _entry != 5 && {		// has not hit the ship
	_level < 5 || {_silo <= ([1, 0] select (_level >= 7))} || {time - (((_ship getVariable ["NIC_HAFM_reports", createHashMap]) getOrDefault [_key, [objNull, 0, -1000]]) select 2) > 60}
}) exitWith {false};
// reported only: the pause between two missiles is still running, and none is on its way to this tank
if (
	count _entry != 5
	&& {time - (_ship getVariable ["NIC_HAFM_lastReportStrike", -10000]) <= ([1800, 120] call NIC_HAFM_fnc_gunLevel)}
	&& {(_entry param [4, -1]) < 0 || {time - (_entry select 4) > 40}}
	&& {!(_ship getVariable ["NIC_HAFM_launching", false])}
) exitWith {false};
private _side = side group effectiveCommander _ship;
((_tank nearEntities [["CAManBase", "LandVehicle", "Ship", "Air"], 200]) findIf {
	private _men = (crew _x) select {alive _x};
	_men isNotEqualTo [] && {_side getFriend (side group (_men select 0)) >= 0.6}
}) < 0
