/*
	NIC HAFM Fleet Patch - text of the cruise missile warning for the place where the player is now.
	[position of the player, impact point, seconds left, safe distance] call NIC_HAFM_fnc_alertText
	Returns structured text as a string. Directions like in Chris' mod Impact Display.
*/
params ["_own", "_pos", "_left", "_safe"];
private _dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"] apply {localize format ["STR_NIC_HAFM_DIR_%1", _x]};
private _dist = _own distance2D _pos;
private _i = (round ((_own getDir _pos) / 45)) % 8;
private _away = _dirs select ((_i + 4) % 8);
private _where = if (_dist < 8) then {localize "STR_NIC_HAFM_ALERT_HERE"} else {
	format [localize "STR_NIC_HAFM_ALERT_POINT", (10 * round (_dist / 10)) max 10, _dirs select _i]
};
private _run = if (_dist >= _safe) then {
	format ["<t color='#7FFF7F' size='1.5'>%1</t>", localize "STR_NIC_HAFM_ALERT_SAFE"]
} else {
	format ["<t color='#FF3030' size='1.8'>%1</t>", format [localize "STR_NIC_HAFM_ALERT_RUN", _away]]
};
format ["<t color='#FF3030' size='1.6'>%1</t><br/><t size='1.1'>%2</t><br/><t size='1.1'>%3</t><br/><t size='1.4'>%4</t><br/><br/>%5",
	localize "STR_NIC_HAFM_ALERT_TITLE", localize "STR_NIC_HAFM_ALERT_HEAT", _where, format [localize "STR_NIC_HAFM_ALERT_ETA", ceil _left], _run]
