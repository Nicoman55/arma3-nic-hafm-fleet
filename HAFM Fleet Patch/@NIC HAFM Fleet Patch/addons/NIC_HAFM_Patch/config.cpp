/*
	NIC HAFM Fleet Patch v0.51
	Config patch for the original HAFM NAVY mods (Aplion & Devastator_cm). Contains no HAFM files,
	only our own config entries that are merged on top of theirs at game start.

	1. (removed in v0.15) Naval guns had an extra fire mode "NIC_Direct" with AI ranges 50-4500 m. The AI never fired it, and with it
   selected the gunner refused artillery orders beyond 4.5 km. The guns are back to HAFM's own fire modes.
	   The HAFM guns are copies of the Sochor's artillery gun: all their modes have AI range 0, so the AI never fires them by itself.
	   The original artillery modes stay unchanged (artillery computer, HAFM fire control).
	2. Front guns of 052D, Arleigh Burke, MEKO TN and MEKO HN: maxElev 65 -> 85 like the other HAFM ships.
	   With 65 degrees each charge only covers 77-100 % of its max range, leaving range gaps (e.g. 4.5 - 9 km for the 052D).
	3. Boats carried on a ship (HAFM zodiacs / RHIBs) cannot be damaged while attached (see XEH_preInit.sqf).
	4. Type 052D loadout after the real ship's 64 universal launch cells (HHQ-9 / YJ-18 / CJ-10):
	   32 HHQ-9 air defence missiles, 4 YJ-18 anti-ship missiles (HAFM's 3M-54T Kalibr anti-ship missile,
	   the YJ-18 is a Klub family development with supersonic final sprint), 28 CJ-10 land attack cruise missiles.
5. Type 052D front gun turns 360 degrees (was +-170). HAFM's model allows full rotation (animation +-360 deg).
   Without the 20 deg blind sector astern the gun no longer gets stuck at the limit when the shorter way crosses it.
6. Anti-missile radar (HAFM_fnc_ShipAntiMissileRadar) replaced by our own version (functions\fn_shipRadar.sqf).
   HAFM's radar tracks every missile, own ones included, so the CIWS shot down the ship's own cruise missiles at launch.
   Ours ignores missiles launched by the ship itself or by its own or a friendly side; otherwise it works like HAFM's.
7. 30 mm CIWS (Type 730 of the 052C/052D, Kashtan): high-explosive incendiary rounds (NIC_B_30mm_HEI_Tracer_Red, based on the
   vanilla 30 mm HE: 30 on impact + 8 blast damage within 3 m) instead of HAFM's solid round (28 on impact, 2 within 0.5 m, no explosive).
   Impact fuze by the engine, no scripts. Arma has no fire damage, so "incendiary" is the explosion only.
   HAFM's Phalanx variants keep their solid round (the real Phalanx fires tungsten penetrators).
8. Gun CIWS engage enemy infantry and light vehicles up to 2.5 km (CBA setting) with a free line of fire, while no missile is within reach.
   HAFM_fnc_CIWS_Search points to our own version (functions\fn_ciwsSearch.sqf, missile handling like HAFM's) which calls
   NIC_HAFM_fnc_ciwsInfantry. Missiles always come first.
9. Cruise missiles fly 150-200 m above ground / sea (HAFM: 60-80 m). HAFM_fnc_CruiseMissile_Move points to our own version
   (functions\fn_cruiseMove.sqf) for the cruise part; launch and attack run HAFM's own script, read from HAFM's PBO.
10. Fuel tanks. HAFM sets no fuelCapacity for its ships, so they inherit the 12 litres of Arma's small boats and are empty after
    about 25 minutes. At the inherited consumption (about 0.01 l/s) the new tanks practically never run dry in a mission.
11. Admiral Grigorovich: "Get Into Right Zodiac" had a typo in HAFM's config ("select select 1") and only threw errors.
12. Action "Jump overboard" for players on board of a HAFM ship (XEH_preInit.sqf), HAFM allows no exit while the ship moves.
13. CB90 attack boat for CSAT (HAFM_CB90_OPF), HAFM has it for NATO and AAF only. Own class, uses HAFM's model and our own CSAT hex paint
    (data\nic_cb90_csat_co.paa, painted from scratch, contains nothing of HAFM's texture).
14. Own damage model (functions\fn_shipDamage.sqf): hull strength per ship, damage by penetration and blast of the ammo.
15. threat[]: HAFM leaves it at 0 for its big ships ("harmless"), AI tanks and APCs ignored them.
16. armor 100 for all big ships (HAFM: 200 - 600): above 150 the AI of an APC thinks its cannon is useless and does not fire. The real
    strength comes from the own damage model (14). Measured with the mod NIC HAFM Range Test.
17. Deck guns (76 - 130 mm artillery type) fire by script at spotted enemy vehicles and boats in direct line (functions\fn_gun*.sqf).
18. Own CSAT sailor (NIC_HAFM_NAVYMAN_CSAT: hex uniform, helmet, unarmed) as crew of all CSAT ships instead of HAFM's man with cap and sunglasses.
19. Gun CIWS have 4 spare magazines (setting), changing takes 30-60 s (functions\fn_ciwsReload.sqf).
20. Admiral Grigorovich and Buyan: 4 anti-ship missiles (HAFM: 8) next to their 4 cruise missiles, the real ships have 8 launch cells for both.
21. All deck guns need 30 s to change the magazine (HAFM: 1 - 15 s).
22. Steady ship for firing: below 5 km/h and no turns while the deck gun fires or a cruise missile is launched (functions\fn_hold.sqf).
23. From difficulty 3 on the ship fires cruise missiles at tanks, APCs and artillery which hit it (functions\fn_attacked.sqf, fn_strike.sqf, fn_strikeMove.sqf).
24. The ship acts on the reports of its drones (ship variable NIC_HAFM_reports): deck gun with indirect fire over hills (fn_gunPlan.sqf), cruise
    missiles from difficulty 5 on (fn_decide.sqf). Deck guns fire at infantry and static weapons as well.
25. Running aground damages the ship by its speed (functions\fn_ground.sqf), not the CB90.
26. Cruise missiles: impact audible up to 8 km (HAFM: 2 km, almost nothing left at 1.7 km), flight eight times as loud and up to 3000 m (400 m).
27. Players can react: radio call of the HQ when shells come down near them, item "Drone Warner", limits per place and for cruise missiles
    (functions\fn_warn.sqf, fn_droneWarner.sqf, fn_place.sqf).
*/

class CfgPatches {
	class NIC_HAFM_Patch {
		name = "NIC HAFM Fleet Patch";
		author = "Chris / Claude";
		units[] = {"HAFM_CB90_OPF", "HAFM_GunBoat_OPF", "NIC_HAFM_NAVYMAN_CSAT"};
		weapons[] = {"NIC_HAFM_DroneWarner"};
		requiredVersion = 2.0;
		requiredAddons[] = {"HAFM_Navy_Config", "HAFM_Navy_Core", "A3_Weapons_F", "A3_Ui_F", "cba_main", "cba_common", "cba_ui"};
		skipWhenMissingDependencies = 1;		// without the HAFM mods this addon stays asleep (Chris Liberation Pack)
	};
};

class CfgFunctions {
	class NIC_HAFM {
		tag = "NIC_HAFM";
		class patch {
			file = "\NIC_HAFM_Patch\functions";
			class loadout052D {};
			class ciwsInfantry {};
			class ciwsReload {};
			class shipDamage {};
			class gunInit {};
			class gunLog {};
			class gunLevel {};
			class gunSolve {};
			class gunValid {};
			class gunLos {};
			class gunScan {};
			class gunAim {};
			class gunFired {};
			class gunImpact {};
			class spotters {};
			class hold {};
			class attacked {};
			class strike {};
			class strikeMove {};
			class gunPlan {};
			class gunTarget {};
			class decide {};
			class ground {};
			class cruiseMark {};
			class cruiseBlast {};
			class cruiseOrder {};
			class debugApply {};
			class optionsGui {};
			class cruiseAlert {};
			class cruiseEta {};
			class alert {};
			class alertText {};
		class defenseMode {};
			class hitBy {};
			class missileCam {};
			class place {};
			class warn {};
			class droneWarner {};
			class beep {};
			class volume {};
			class friendlyCrew {};
			class boatGuns {};
			class tankMissile {};
			class samWatch {};
			class samFired {};
			class gunElev {};
			class camEnd {};
			class ciwsTurn {};
			class airWatch {};
			class diverAlarm {};
			class charges {};
			class chargeHit {};
			class ciwsReact {};
			class gunOrders {};
			class waterBurst {};
			class depth {};
			class level {};
		};
	};
	// HAFM's function name, pointed at our own file (HAFM's file stays untouched)
	class HAFM_Navy_Core_Fnc {
		class functions {
			class ShipAntiMissileRadar {
				file = "\NIC_HAFM_Patch\functions\fn_shipRadar.sqf";
				description = "Ship's anti missile radar (NIC HAFM Fleet Patch: ignores own and friendly missiles)";
			};
			class CruiseMissile_Move {
				file = "\NIC_HAFM_Patch\functions\fn_cruiseMove.sqf";
				description = "Cruise missile flight (NIC HAFM Fleet Patch: cruise band 150-200 m)";
			};
			class CIWS_Search {
				file = "\NIC_HAFM_Patch\functions\fn_ciwsSearch.sqf";
				description = "CIWS target search (NIC HAFM Fleet Patch: also engages infantry while no missile is within reach)";
			};
		};
	};
};

// impact of the cruise missiles: HAFM's explosion close by, Arma's distant heavy bomb farther away
class CfgSounds {
	class NIC_HAFM_beep {
		name = "";
		sound[] = {"\NIC_HAFM_Patch\sound\beep.ogg", 0.8, 1};
		titles[] = {};
	};
};

class CfgSoundShaders {
	class NIC_HAFM_cruiseExp_SoundShader {
		samples[] = {{"\HAFM_Navy_Core\sound\tomahawk_explosion.ogg", 1}};
		volume = "15db";
		range = 4000;
	};
	class NIC_HAFM_cruiseExpDist_SoundShader {
		samples[] = {{"A3\Sounds_F\arsenal\explosives\shells\ShellHeavyB_distExp", 1}};
		volume = "9db";
		range = 8000;
	};
	// deck guns: HAFM's shot sound was cut off at 1500 m. Measure of Chris (28.12.2026): Slammer 120 mm = 2500 m,
	// 76 mm 80 % = 2000 m, 100 mm 90 % = 2250 m, 127 and 130 mm 120 % = 3000 m
	class NIC_HAFM_gun130_SoundShader {
		samples[] = {{"A3\Sounds_F\arsenal\weapons_vehicles\cannon_155mm\CannonHeavy_distShot", 1}};
		volume = "9db";
		range = 3000;
		rangeCurve[] = {{0, 0}, {100, 0.3}, {400, 1}, {3000, 1}};
	};
	class NIC_HAFM_gun100_SoundShader: NIC_HAFM_gun130_SoundShader {
		volume = "6db";
		range = 2250;
		rangeCurve[] = {{0, 0}, {100, 0.3}, {400, 1}, {2250, 1}};
	};
	class NIC_HAFM_gun76_SoundShader: NIC_HAFM_gun130_SoundShader {
		volume = "4db";
		range = 2000;
		rangeCurve[] = {{0, 0}, {100, 0.3}, {400, 1}, {2000, 1}};
	};
};
class CfgSoundSets {
	class NIC_HAFM_gun130_SoundSet {
		soundShaders[] = {"Cannon155mm_closeShot_SoundShader", "Cannon155mm_midShot_SoundShader", "NIC_HAFM_gun130_SoundShader"};
		volumeFactor = 1.2;
		volumeCurve[] = {{0, 1}, {450, 0.8}, {1350, 0.5}, {2250, 0.25}, {3000, 0}};
		sound3DProcessingType = "ExplosionHeavy3DProcessingType";
		distanceFilter = "explosionDistanceFreqAttenuationFilter";
		spatial = 1;
		doppler = 0;
		speedOfSound = 1;
		loop = 0;
	};
	class NIC_HAFM_gun100_SoundSet: NIC_HAFM_gun130_SoundSet {
		soundShaders[] = {"Cannon155mm_closeShot_SoundShader", "Cannon155mm_midShot_SoundShader", "NIC_HAFM_gun100_SoundShader"};
		volumeCurve[] = {{0, 1}, {337, 0.8}, {1012, 0.5}, {1687, 0.25}, {2250, 0}};
	};
	class NIC_HAFM_gun76_SoundSet: NIC_HAFM_gun130_SoundSet {
		soundShaders[] = {"Cannon155mm_closeShot_SoundShader", "Cannon155mm_midShot_SoundShader", "NIC_HAFM_gun76_SoundShader"};
		volumeCurve[] = {{0, 1}, {300, 0.8}, {900, 0.5}, {1500, 0.25}, {2000, 0}};
	};

	class NIC_HAFM_cruiseExp_SoundSet {
		soundShaders[] = {"NIC_HAFM_cruiseExp_SoundShader"};
		volumeFactor = 1;
		volumeCurve[] = {{0, 1}, {300, 0.8}, {1000, 0.5}, {2000, 0.25}, {4000, 0}};
		sound3DProcessingType = "ExplosionHeavy3DProcessingType";
		distanceFilter = "explosionDistanceFreqAttenuationFilter";
		spatial = 1;
		doppler = 0;
		speedOfSound = 1;
		loop = 0;
	};
	class NIC_HAFM_cruiseExpDist_SoundSet: NIC_HAFM_cruiseExp_SoundSet {
		soundShaders[] = {"NIC_HAFM_cruiseExpDist_SoundShader"};
		volumeCurve[] = {{0, 0}, {300, 0.3}, {1000, 1}, {2500, 0.8}, {5000, 0.4}, {8000, 0}};
	};
};

class CfgAmmo {
	class B_30mm_HE;
	class HAFM_B_76mm: B_30mm_HE {
		timeToLive = 60;																	// was 6 s = gone after 2.6 km. 45 degrees: 41 s, 4 km
	};
	class M_Titan_AT;
	class Tomahawk: M_Titan_AT {																// all cruise missiles of HAFM inherit this
		soundFly[] = {"\HAFM_Navy_Core\sound\harpoon_fly.wav", 800, 1.5, 3000};
		SoundSetExplosion[] = {"NIC_HAFM_cruiseExp_SoundSet", "NIC_HAFM_cruiseExpDist_SoundSet", "BombsHeavy_Tail_SoundSet"};
	};
	// burst of a 30 mm CIWS round on the water next to a swimmer (fn_waterBurst.sqf): same power as the round itself
	class GrenadeHand;
	class NIC_HAFM_waterBlast: GrenadeHand {
		hit = 8;
		indirectHit = 8;
		indirectHitRange = 3;
		explosive = 1;
		explosionTime = 0.01;
		timeToLive = 1;
		deflecting = 0;
		whistleDist = 0;
		dangerRadiusHit = 60;
		suppressionRadiusHit = 24;
		model = "\A3\Weapons_f\empty";
		soundHit1[] = {"A3\Sounds_F\arsenal\explosives\shells\30mm40mm_shell_explosion_01", 1.7782794, 1, 1600};
		soundHit2[] = {"A3\Sounds_F\arsenal\explosives\shells\30mm40mm_shell_explosion_02", 1.7782794, 1, 1600};
		soundHit3[] = {"A3\Sounds_F\arsenal\explosives\shells\30mm40mm_shell_explosion_03", 1.7782794, 1, 1600};
		soundHit4[] = {"A3\Sounds_F\arsenal\explosives\shells\30mm40mm_shell_explosion_04", 1.7782794, 1, 1600};
		multiSoundHit[] = {"soundHit1", 0.25, "soundHit2", 0.25, "soundHit3", 0.25, "soundHit4", 0.25};
		CraterEffects = "";
		ace_frag_enabled = 0;
		ace_frag_skip = 1;
		ace_frag_force = 0;
	};
	class B_30mm_HE_Tracer_Red;
	class NIC_B_30mm_HEI_Tracer_Red: B_30mm_HE_Tracer_Red {
		typicalSpeed = 1036;																// muzzle speed of HAFM's 30 mm magazines
		timeToLive = 6;																		// like HAFM's round: about 4 km
		tracerScale = 1.6;
		tracerStartTime = 0.05;
		tracerEndTime = 6;
		aiAmmoUsageFlags = "64 + 128 + 256";												// infantry, vehicles, air
	};
};

class CfgMagazines {
	class HAFM_4000Rnd_25mm_shells;
	class HAFM_1200Rnd_30mm_shells: HAFM_4000Rnd_25mm_shells {							// Type 730
		ammo = "NIC_B_30mm_HEI_Tracer_Red";
		displayName = "1200Rnd 30mm HEI-T";
	};
	class HAFM_3500Rnd_25mm_shells: HAFM_4000Rnd_25mm_shells {							// Kashtan
		ammo = "NIC_B_30mm_HEI_Tracer_Red";
		displayName = "3500Rnd 30mm HEI-T";
	};
	class HAFM_HHQ9_Mag;
	class NIC_HHQ9_32rnd_Mag: HAFM_HHQ9_Mag {
		count = 32;
	};
};

class Mode_SemiAuto;
class CfgWeapons {
	class mortar_155mm_AMOS;
	class cannon_40mm_base;
	class CBA_MiscItem;
	class CBA_MiscItem_ItemInfo;
	class NIC_HAFM_DroneWarner: CBA_MiscItem {
		author = "Chris / Claude";
		scope = 2;
		scopeArsenal = 2;
		displayName = "$STR_NIC_HAFM_WARNER";
		descriptionShort = "$STR_NIC_HAFM_WARNER_TEXT";
		picture = "\A3\Weapons_F\Data\UI\gear_item_radio_ca.paa";
		model = "\A3\Weapons_F\Ammo\mag_radio.p3d";
		class ItemInfo: CBA_MiscItem_ItemInfo {
			mass = 6;
		};
	};
	class HAFM_RIM162_ESSM_Launcher;

	class HAFM_HHQ9_Launcher: HAFM_RIM162_ESSM_Launcher {
		magazines[] = {"HAFM_HHQ9_Mag", "HAFM_HHQ9_10rnd_Mag", "NIC_HHQ9_32rnd_Mag"};
	};

	// 130 mm of the Type 052D (real name H/PJ-45, derived from the AK-130): 20 rounds per minute, 23 km maximum range.
	// Shell 810 m/s, no air friction, so max range = (810 x charge)^2 / 9.81. With 85 deg elevation each charge reaches 17-100 % of its max:
	//   Short  0.26   -> 211 m/s ->   785 -  4,521 m
	//   Medium 0.42   -> 340 m/s -> 2,049 - 11,798 m
	//   Long   0.5864 -> 475 m/s -> 3,994 - 23,000 m   (was 0.47 = 14,779 m)
	// Changing to the next 40 round magazine takes 30 s (was 1 s).
	class HAFM_Cannon_H_PJ38_130mm_weap: mortar_155mm_AMOS {
		reloadTime = 3;
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			reloadTime = 3;
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun130_SoundSet"};
			};
		};
		class Single3: Single1 {
			artilleryCharge = 0.5864;
		};
	};

	// deck guns: 30 s for the next magazine
	class HAFM_Cannon_A190_100mm_weap: mortar_155mm_AMOS {
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun100_SoundSet"};
			};
		};
	};
	class HAFM_Cannon_Type210_100mm_weap: mortar_155mm_AMOS {
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun100_SoundSet"};
			};
		};
	};
	class HAFM_Cannon_OTO_76mm_SR_weap: mortar_155mm_AMOS {
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun76_SoundSet"};
			};
		};
	};
	class HAFM_Cannon_Mk45_127mm_weap: mortar_155mm_AMOS {
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun130_SoundSet"};
			};
		};
	};
	class HAFM_Cannon_Mk45_mod4_127mm_weap: HAFM_Cannon_Mk45_127mm_weap {
		magazineReloadTime = 30;
		class Single1: Mode_SemiAuto {
			class StandardSound {
				soundSetShot[] = {"NIC_HAFM_gun130_SoundSet"};
			};
		};
	};
	// guns of the HSY-56A (76 mm also on the Roussen): HAFM gave them no ballistics computer, so T only measured the distance.
	// Same fire control as the vanilla tanks: T measures and sets the gun, page up / down by hand
	class HAFM_cannon_76mm: cannon_40mm_base {
		ballisticsComputer = "2 + 16";
		FCSMaxLeadSpeed = 25;
		FCSZeroingDelay = 1;
		class HE: cannon_40mm_base {
			magazineReloadTime = 30;
			ballisticsComputer = "2 + 16";
			FCSMaxLeadSpeed = 25;
			FCSZeroingDelay = 1;
		};
	};
	class cannon2_40mm_base;
	class cannon2_40mm_CTWS: cannon2_40mm_base {
		ballisticsComputer = "2 + 16";
		FCSMaxLeadSpeed = 30;
		FCSZeroingDelay = 1;
		class HE: cannon2_40mm_base {
			ballisticsComputer = "2 + 16";
			FCSMaxLeadSpeed = 30;
			FCSZeroingDelay = 1;
		};
		class AP: cannon2_40mm_base {
			ballisticsComputer = "2 + 16";
			FCSMaxLeadSpeed = 30;
			FCSZeroingDelay = 1;
		};
	};
};

class CBA_Extended_EventHandlers_base;
class CfgVehicles {
	class O_Soldier_unarmed_F;
	class NIC_HAFM_NAVYMAN_CSAT: O_Soldier_unarmed_F {
		author = "Chris / Claude";
		displayName = "Naval Crew (hex)";
		scope = 2;
		scopeCurator = 2;
	};
	class Ship;
	class Ship_F: Ship {
		class NewTurret;
		class Turrets;
	};
	class HAFM_MEKO_TN: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer), (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter""  AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		fuelCapacity = 35000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
		class Turrets: Turrets {
			class FrontTurret: NewTurret {
				maxElev = 85;
			};
		};
	};
	class HAFM_MEKO_HN: HAFM_MEKO_TN {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this  AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this  AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter""  AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		armor = 100;
		class Turrets: Turrets {
			class FrontTurret: NewTurret {
				maxElev = 85;
			};
		};
	};
	class HAFM_ABurke: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranes {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoat {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		fuelCapacity = 50000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
		class Turrets: Turrets {
			class FrontTurret: NewTurret {
				maxElev = 85;
			};
		};
	};
	class HAFM_052C: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimL"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimR"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimL"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimR"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
		fuelCapacity = 50000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
		class Turrets: Turrets {
			class FrontTurret;
		};
	};
	class HAFM_FREMM: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		fuelCapacity = 35000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
	};
	class HAFM_Admiral: Ship_F {
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
		fuelCapacity = 35000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
				statement = "(call HAFM_fnc_FindPlayer) moveInAny ((this getVariable ""Ship Zodiacs"") select 0 select 1 select 1)";
			};
		};
	};
	class HAFM_Replenishment: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""Door"" == 1 AND vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class ReArm {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {commander (vehicle (call HAFM_fnc_FindPlayer)) == (call HAFM_fnc_FindPlayer) AND !isNull objectParent (call HAFM_fnc_FindPlayer) && (vehicle (call HAFM_fnc_FindPlayer)) != this && !((vehicle (call HAFM_fnc_FindPlayer)) getVariable [""CM_Rearm"", false]) && [side (call HAFM_fnc_FindPlayer), side this] call BIS_fnc_sideIsFriendly && (vehicle (call HAFM_fnc_FindPlayer)) animationPhase ""senkou"" <= 2 && this distance2D (vehicle (call HAFM_fnc_FindPlayer)) <= 50}";
			};
			class ReFuel {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {commander (vehicle (call HAFM_fnc_FindPlayer)) == (call HAFM_fnc_FindPlayer) AND !isNull objectParent (call HAFM_fnc_FindPlayer) && (vehicle (call HAFM_fnc_FindPlayer)) != this && !((vehicle (call HAFM_fnc_FindPlayer)) getVariable [""CM_Refuel"", false]) && [side (call HAFM_fnc_FindPlayer), side this] call BIS_fnc_sideIsFriendly && (vehicle (call HAFM_fnc_FindPlayer)) animationPhase ""senkou"" <= 2 && this distance2D (vehicle (call HAFM_fnc_FindPlayer)) <= 50}";
			};
			class RePair {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {commander (vehicle (call HAFM_fnc_FindPlayer)) == (call HAFM_fnc_FindPlayer) AND !isNull objectParent (call HAFM_fnc_FindPlayer) && (vehicle (call HAFM_fnc_FindPlayer)) != this && !((vehicle (call HAFM_fnc_FindPlayer)) getVariable [""CM_Repair"", false]) && [side (call HAFM_fnc_FindPlayer), side this] call BIS_fnc_sideIsFriendly && (vehicle (call HAFM_fnc_FindPlayer)) animationPhase ""senkou"" <= 2 && this distance2D (vehicle (call HAFM_fnc_FindPlayer)) <= 50}";
			};
		};
		fuelCapacity = 50000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
	};
	class HAFM_Replenishment_OPF: HAFM_Replenishment {
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
	};
	class HAFM_BUYAN: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranes {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoat {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
		fuelCapacity = 20000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
	};
	class HAFM_Russen: Ship_F {
		class UserActions {
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
		};
		fuelCapacity = 20000;
		armor = 100;
		threat[] = {0.8, 0.9, 0.7};
	};
	class HAFM_GunBoat: Ship_F {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimL"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimR"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimL"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneAnimR"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		fuelCapacity = 20000;
		armor = 100;
		// handles like a light attack boat instead of a destroyer (HAFM: 2 and 0.5)
		rudderForceCoef = 4;
		rudderForceCoefAtMaxSpeed = 1.5;
		class Turrets: Turrets {
			class FrontTurret: NewTurret {
				discreteDistance[] = {100, 200, 300, 400, 500, 600, 700, 800, 900, 1000, 1100, 1200, 1300, 1400, 1500, 1600, 1700, 1800, 1900, 2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700, 2800, 2900, 3000, 3100, 3200, 3300, 3400, 3500, 3600, 3700, 3800, 3900, 4000};
				discreteDistanceInitIndex = 4;
			};
			class RearTurret: FrontTurret {
				discreteDistance[] = {100, 200, 300, 400, 500, 600, 700, 800, 900, 1000, 1100, 1200, 1300, 1400, 1500, 1600, 1700, 1800, 1900, 2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700, 2800, 2900, 3000, 3100, 3200, 3300, 3400, 3500, 3600, 3700, 3800, 3900, 4000};
				discreteDistanceInitIndex = 4;
			};
		};
		threat[] = {0.8, 0.9, 0.7};
	};
	// HSY-56A for CSAT. HAFM builds the zodiacs of this ship in its init event, which also runs in the Eden editor: they stay behind
	// when the ship is moved there. This version does it like all other HAFM ships (Extended_InitPost_EventHandlers below)
	class HAFM_GunBoat_OPF: HAFM_GunBoat {
		author = "Aplion, CSAT version: Chris / Claude";
		scope = 2;
		scopeCurator = 2;
		side = 0;
		faction = "OPF_F";
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
		_generalMacro = "HAFM_GunBoat_OPF";
		tf_RadioType = "TFAR_mr3000";
		class EventHandlers {
			init = "";
			fired = "_this call (uinamespace getvariable 'BIS_fnc_effectFired');";
			class CBA_Extended_EventHandlers: CBA_Extended_EventHandlers_base {};
		};
	};
	class HAFM_CB90: Ship_F {
		class UserActions {
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
		};
		fuelCapacity = 3000;
		threat[] = {0.8, 0.9, 0.7};
	};
	class HAFM_CB90_OPF: HAFM_CB90 {
		author = "Aplion, CSAT version: Chris / Claude";
		scope = 2;
		scopeCurator = 2;
		side = 0;
		faction = "OPF_F";
		crew = "NIC_HAFM_NAVYMAN_CSAT";
		typicalCargo[] = {"NIC_HAFM_NAVYMAN_CSAT", "NIC_HAFM_NAVYMAN_CSAT"};
		_generalMacro = "HAFM_CB90_OPF";
		hiddenSelections[] = {"camo"};
		hiddenSelectionsTextures[] = {"\NIC_HAFM_Patch\data\nic_cb90_csat_co.paa"};
		tf_RadioType = "TFAR_mr3000";
	};
	class HAFM_052D: HAFM_052C {
		class UserActions {
			class LoadZodiac_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""left_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class LoadZodiac_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {count ((this modeltoworld (this selectionPosition ""right_entry"")) nearEntities [[""Boat_F""], 10] apply {_x} select {isNull attachedTo _x}) != 0}";
			};
			class GetinShip_L1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class GetinShip_R1 {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) != this AND (locked this) <= 1}";
			};
			class Helipad_Land {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this, vehicle (call HAFM_fnc_FindPlayer)] call HAFM_fnc_Helipad_Land}";
			};
			class Helipad_Takeoff {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {[this] call HAFM_fnc_Helipad_Takeoff}";
			};
			class GetInShip {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this Getvariable ""Ship Helicopter"" AND (locked this) <= 1}";
			};
			class GetInHeli {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {vehicle (call HAFM_fnc_FindPlayer) == this AND !isnull (this Getvariable ""Ship Helicopter"")}";
			};
			class ExtendCranesL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class ExtendCranesR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F""}";
			};
			class GetInBoatL {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtLAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 0 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
			class GetInBoatR {
				condition = "(this call NIC_HAFM_fnc_friendlyCrew) && {this animationphase ""craneExtRAnim"" == 0 && alive this && !isnull (this getVariable ""Ship Zodiacs"" select 0 select 1 select 1) && !(vehicle (call HAFM_fnc_FindPlayer) isKindOf ""Boat_F"")}";
			};
		};
		Antiship[] = {"", "HAFM_3M54T"};
		class Turrets: Turrets {
			class FrontTurret: NewTurret {
				maxElev = 85;
				minTurn = -360;
				maxTurn = 360;
			};
			class WeaponsTurret: NewTurret {
				magazines[] = {"NIC_HHQ9_32rnd_Mag", "Laserbatteries"};
			};
		};
	};
};

// Type 052D: HAFM's own ship setup line, unchanged except: anti-ship label "YJ-18" (was YJ-83), 28 cruise missiles (was 14),
// followed by our loadout function (4 of the 8 anti-ship tubes marked not available).
class Extended_InitPost_EventHandlers {
	class HAFM_GunBoat_OPF {
		class HAFM_XEH_InitializeShip {
			init = "[_this select 0, ["""", 0], """", """", ["""", 0], [""""], [[""boat_L"", ""boat_R""], ""B_G_Boat_Transport_01_F""], false] call HAFM_fnc_ShipInit";
		};
	};
	// own entries next to HAFM's setup line, they run after it
	class HAFM_Admiral {
		class NIC_HAFM_loadout {
			init = "[_this select 0] call NIC_HAFM_fnc_loadout052D";
		};
	};
	class HAFM_BUYAN {
		class NIC_HAFM_loadout {
			init = "[_this select 0] call NIC_HAFM_fnc_loadout052D";
		};
	};
	class HAFM_052D {
		class HAFM_XEH_InitializeShip {
			init = "[_this select 0, [""YU-7"", 3], ""YJ-18"",  """",  [""CJ-10"", 28], [[[4], 9003, [235, 0, 125], false, objNull, objNull, ""Front Turret"", ""seaTurretF""], [[5], 9004, [40, 180, 320], false, objNull, objNull, ""Back Turret"", ""ramTurret""]], [[""boat_L"", ""boat_R""], ""B_G_Boat_Transport_01_F""], true] call HAFM_fnc_ShipInit; [_this select 0] call NIC_HAFM_fnc_loadout052D";
		};
	};
};

class Extended_DisplayLoad_EventHandlers {
	class RscDisplayGameOptions {
		NIC_HAFM_Patch = "_this call (uiNamespace getVariable ['NIC_HAFM_fnc_optionsGui', {}])";
	};
};
class RscStructuredText;
class RscPicture;
class RscTitles {
	// cruise missile warning, filled by fn_alert.sqf
	class NIC_HAFM_alert {
		idd = -1;
		movingEnable = 0;
		duration = 1e+006;
		fadeIn = 0;
		fadeOut = 0;
		onLoad = "uiNamespace setVariable ['NIC_HAFM_alertDisplay', _this select 0]";
		class controls {
			class Arrow: RscPicture {
				idc = 1101;
				text = "\A3\ui_f\data\map\markers\military\arrow2_ca.paa";
				colorText[] = {1, 0.19, 0.19, 1};
				x = "0.5 - 0.045 * safezoneH";
				y = "safezoneY + 0.15 * safezoneH";
				w = "0.09 * safezoneH";
				h = "0.12 * safezoneH";
			};
			class Text: RscStructuredText {
				idc = 1100;
				x = "safezoneX + 0.05 * safezoneW";
				y = "safezoneY + 0.28 * safezoneH";
				w = "0.9 * safezoneW";
				h = "0.5 * safezoneH";
				size = "0.022 * safezoneH";
				colorBackground[] = {0, 0, 0, 0};
				class Attributes {
					font = "RobotoCondensed";
					color = "#ffffff";
					align = "center";
					shadow = 2;
				};
			};
		};
	};
};
class Extended_PreInit_EventHandlers {
	class NIC_HAFM_Patch {
		init = "call compile preprocessFileLineNumbers '\NIC_HAFM_Patch\XEH_preInit.sqf'";
	};
};

// "Volume Control" of the drone warner (functions\fn_volume.sqf)
class RscText;
class RscXSliderH;
class RscButtonMenu;
class NIC_HAFM_VolumeDialog {
	idd = 74310;
	movingEnable = 1;
	enableSimulation = 1;
	onLoad = "['load', _this select 0] call NIC_HAFM_fnc_volume;";
	onUnload = "['close'] call NIC_HAFM_fnc_volume;";
	class controlsBackground {
		class Title: RscText {
			idc = -1;
			moving = 1;
			text = "$STR_NIC_HAFM_WARNER_TITLE";
			colorBackground[] = {"(profilenamespace getvariable ['GUI_BCG_RGB_R',0.13])", "(profilenamespace getvariable ['GUI_BCG_RGB_G',0.54])", "(profilenamespace getvariable ['GUI_BCG_RGB_B',0.21])", 0.9};
			x = "0.5 + (-9) * (((safezoneW / safezoneH) min 1.2) / 40)";
			y = "0.5 + (-3) * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
			w = "18 * (((safezoneW / safezoneH) min 1.2) / 40)";
			h = "1 * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
		};
		class Back: RscText {
			idc = -1;
			text = "";
			colorBackground[] = {0, 0, 0, 0.8};
			x = "0.5 + (-9) * (((safezoneW / safezoneH) min 1.2) / 40)";
			y = "0.5 + (-1.9) * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
			w = "18 * (((safezoneW / safezoneH) min 1.2) / 40)";
			h = "2.6 * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
		};
	};
	class controls {
		class Slider: RscXSliderH {
			idc = 1900;
			onSliderPosChanged = "['change', _this select 1] call NIC_HAFM_fnc_volume;";
			x = "0.5 + (-8.5) * (((safezoneW / safezoneH) min 1.2) / 40)";
			y = "0.5 + (-1.1) * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
			w = "13.5 * (((safezoneW / safezoneH) min 1.2) / 40)";
			h = "1 * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
		};
		class Value: RscText {
			idc = 1901;
			style = 1;
			text = "";
			x = "0.5 + (5) * (((safezoneW / safezoneH) min 1.2) / 40)";
			y = "0.5 + (-1.1) * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
			w = "3.7 * (((safezoneW / safezoneH) min 1.2) / 40)";
			h = "1 * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
		};
		class ButtonOK: RscButtonMenu {
			idc = 1;
			default = 1;
			text = "OK";
			x = "0.5 + (4) * (((safezoneW / safezoneH) min 1.2) / 40)";
			y = "0.5 + (0.8) * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
			w = "5 * (((safezoneW / safezoneH) min 1.2) / 40)";
			h = "1 * ((((safezoneW / safezoneH) min 1.2) / 1.2) / 25)";
		};
	};
};
