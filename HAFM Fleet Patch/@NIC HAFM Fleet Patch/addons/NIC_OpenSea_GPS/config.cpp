// GPS: no satellite picture, the sea is colorBackground with 30 % colorSea on top. Aircraft: colorSea alone
class CfgPatches {
	class NIC_OpenSea_GPS {
		name = "NIC Open Sea";
		author = "Chris / Claude";
		units[] = {};
		weapons[] = {};
		requiredVersion = 2.0;
		requiredAddons[] = {"NIC_OpenSea", "DIS_Enhanced_Gps"};
		skipWhenMissingDependencies = 1;
	};
};
class RscMapControl;
class RscControlsGroup;
class RscControlsGroupNoScrollbars: RscControlsGroup {};
class RscCustomInfoMiniMap {
	class controls {
		class MiniMap: RscControlsGroupNoScrollbars {
			class Controls {
				class CA_MiniMap: RscMapControl {
					colorOutside[] = {0.644, 0.725, 0.78, 1};
				};
			};
		};
	};
};
class RscCustomInfoAirborneMinimap: RscCustomInfoMiniMap {
	class controls: controls {
		class MiniMap: MiniMap {
			class Controls: Controls {
				class CA_MiniMap: CA_MiniMap {
					colorOutside[] = {0, 0.27, 0.5, 1};
				};
			};
		};
	};
};
