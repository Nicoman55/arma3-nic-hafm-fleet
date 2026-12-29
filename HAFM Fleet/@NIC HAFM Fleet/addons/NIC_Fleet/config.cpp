class CfgPatches {
	class NIC_Fleet {
		name = "NIC HAFM Fleet";
		author = "Chris / Claude";
		units[] = {};
		weapons[] = {};
		requiredVersion = 2.0;
		requiredAddons[] = {"cba_main", "A3_Functions_F", "NIC_HAFM_Patch"};
		skipWhenMissingDependencies = 1;		// without the HAFM mods this addon stays asleep (Chris Liberation Pack)
	};
};

class CfgFunctions {
	class NIC_PATROL {
		tag = "NIC_PATROL";
		class patrol {
			file = "\NIC_Fleet\patrol";
			class approach {};
			class coastDist {};
			class contour {};
			class draft {};
			class draw {};
			class farContour {};
			class findWay {};
			class habits {};
			class hullDist {};
			class lineClear {};
			class log {};
			class monitor {};
			class newPatrol {};
			class route {};
			class sailTo {};
			class scan {};
			class steer {};
		};
	};
	class NIC_DRONE {
		tag = "NIC_DRONE";
		class drone {
			file = "\NIC_Fleet\drone";
			class assign {};
			class byDifficulty {};
			class draw {};
			class eyes {};
			class equip {};
			class cover {};
			class flyTo {};
			class isTarget {};
			class landPos {};
			class launch {};
			class log {};
			class nextGoal {};
			class patrolPos {};
			class remove {};
			class search {};
			class share {};
			class signature {};
			class steer {};
			class tick {};
			class watch {};
		};
	};
	class NIC_SERVICE {
		tag = "NIC_SERVICE";
		class service {
			file = "\NIC_Fleet\service";
			class cancel {};
			class course {};
			class deplete {};
			class drones {};
			class escort {};
			class free {};
			class full {};
			class guards {};
			class reasons {};
			class refill {};
			class send {};
			class start {};
			class tanker {};
			class tankerRoute {};
			class tick {};
		};
	};
	class NIC_FLEET {
		tag = "NIC_FLEET";
		class fleet {
			file = "\NIC_Fleet\fleet";
			class addFleet {};
			class addShip {};
			class avoid {};
			class contactStop {};
			class createShip {};
			class keepLocal {};
			class init {postInit = 1;};
			class plan {};
			class removeShip {};
			class victory {};
			class radio {};
			class haloJump {};
			class saveFleet {};
			class loadFleet {};
			class testShip {};
			class tick {};
		};
	};
};

class Extended_PreInit_EventHandlers {
	class NIC_Fleet {
		init = "call compile preprocessFileLineNumbers '\NIC_Fleet\XEH_preInit.sqf'";
	};
};
