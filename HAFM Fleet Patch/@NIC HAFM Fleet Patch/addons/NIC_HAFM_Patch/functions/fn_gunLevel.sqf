// NIC HAFM Fleet Patch - deck guns: value for the current difficulty 0..7, same factor per level (value at 0, value at 7)
params ["_easy", "_hard"];
_easy * ((_hard / _easy) ^ (((NIC_HAFM_gunDifficulty max 0) min 7) / 7))
