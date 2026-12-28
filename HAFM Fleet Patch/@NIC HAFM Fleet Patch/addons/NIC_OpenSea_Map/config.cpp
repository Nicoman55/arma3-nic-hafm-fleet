class CfgPatches {
	class NIC_OpenSea_Map {
		name = "NIC Open Sea";
		author = "Chris / Claude";
		units[] = {};
		weapons[] = {};
		requiredVersion = 2.0;
		requiredAddons[] = {"NIC_OpenSea", "DIS_enhanced_map_ace"};
		skipWhenMissingDependencies = 1;
	};
};
class RscMapControl {
	colorOutside[] = {0.318, 0.388, 0.443, 1};
};
class ctrlDefault;
class ctrlMap: ctrlDefault {		// editor
	colorOutside[] = {0.318, 0.388, 0.443, 1};
};
class ACE_gui_mapBase {
	colorOutside[] = {0.318, 0.388, 0.443, 1};
};
