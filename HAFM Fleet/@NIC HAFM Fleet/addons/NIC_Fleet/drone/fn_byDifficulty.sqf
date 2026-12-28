/*
	Value between two limits by difficulty. Every level changes it by the same factor, so all levels feel different.
	[value at difficulty 0, value at difficulty 7] call NIC_DRONE_fnc_byDifficulty
	1800 -> 30: 30 min, 17 min, 9 min, 5 min, 3 min, 97 s, 54 s, 30 s
*/
params ["_easy", "_hard"];
_easy * ((_hard / _easy) ^ (((NIC_HAFM_gunDifficulty max 0) min 7) / 7))
