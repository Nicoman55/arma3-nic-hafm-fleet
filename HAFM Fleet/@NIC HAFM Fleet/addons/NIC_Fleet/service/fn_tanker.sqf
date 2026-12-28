/*
	The ship which supplies the fleet: the one with the name Tanker on the map (test), otherwise the tanker of the fleet.
	[] call NIC_SERVICE_fnc_tanker
	Returns objNull if there is none or if it is sunk.
*/
private _tanker = missionNamespace getVariable ["Tanker", objNull];
if (!(_tanker isEqualType objNull) || {!alive _tanker}) then {_tanker = missionNamespace getVariable ["NIC_FLEET_tanker", objNull];};
if (!alive _tanker) exitWith {objNull};
_tanker
