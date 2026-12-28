/*
	NIC HAFM Fleet Patch - reaction time of the CIWS in seconds, from the first sight of a target to the order to aim:
	3 s at difficulty 0, down to 0.3 s at 6 and 7 (Chris, 26.12.2026).
*/
3 * 0.1 ^ ((((round NIC_HAFM_gunDifficulty) max 0) min 6) / 6)
