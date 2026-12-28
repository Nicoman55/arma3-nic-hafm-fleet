// The sea outside of the map gets the colour of the sea inside, so the far tanker group has room on the map (Chris, 28.12.2026).
// Measured in the game: Altis, Enhanced Map. One addon per mod which sets this colour itself, otherwise theirs wins
class CfgPatches {
	class NIC_OpenSea {
		name = "NIC Open Sea";
		author = "Chris / Claude";
		units[] = {};
		weapons[] = {};
		requiredVersion = 2.0;
		requiredAddons[] = {"A3_Ui_F", "A3_Data_F_Tacops_Loadorder"};
	};
};
class RscMapControl {
	colorOutside[] = {0.318, 0.388, 0.443, 1};
};
