/*
	NIC HAFM Fleet Patch - one beep of the drone warner, only on this machine.
	Volume NIC_HAFM_beepVolume (every player his own, window fn_volume), also follows the effects volume of the game and ear plugs.
	With the ears under water: 30 % of the volume and a lower, dull tone.
*/
if (!hasInterface || {isNull player}) exitWith {};
private _volume = NIC_HAFM_beepVolume / 100;
if (_volume <= 0) exitWith {};
private _wave = ((getPosASL player) select 2) - ((getPosASLW player) select 2);
private _wet = ((eyePos player) select 2) < _wave;
playSoundUI ["NIC_HAFM_beep", _volume * ([1, 0.3] select _wet), [1, 0.65] select _wet, true];
