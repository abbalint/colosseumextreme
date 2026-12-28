/*
 * ============================================================
 *           C O L O S S E U M   E X T R E M E
 *                       Version 1.0 - RC v1034
 * ============================================================
 *
 * A custom random map adaptation of Colosseum for
 * Age of Empires III: Definitive Edition.
 *
 * Players fight with civilization-specific units, special abilities
 * and native combat promotion. Shop integration is pending.
 *
 * https://github.com/abbalint/colosseumextreme.git
 *
 * DEVELOPMENT HISTORY
 *
 * [December 2023]
 * - Original Colosseum World War map layout.
 *
 * [December 2026]
 * - Six common units, three civilization units and one support unit.
 * - Units are using the native veterancy system.
 * - RC: weighted army budget and 40-minute timeout.
 * - RC: original map geometry retained; in-game validation pending.
 
 *
 * ============================================================
 * LICENSE
 * ============================================================
 *
 * Copyright (c) 2023-2026 Balint Bekesi
 *
 * Permission is hereby granted, free of charge, to any person
 * obtaining a copy of this software and associated documentation
 * files, to use, copy, modify, merge, publish, distribute,
 * sublicense, and/or sell copies of the software.
 *
 * The following conditions apply:
 *
 * 1. This copyright and license notice must be retained in
 *    all copies or substantial portions of the software.
 *
 * 2. Modified versions of any source file must be distributed
 *    under a different filename than the original file.
 *    This includes XS scripts and their associated XML files.
 *    All corresponding file references must be updated.
 *
 * 3. Modified versions must not be misrepresented as the
 *    original, unmodified version.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF
 * ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED
 * TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
 * PARTICULAR PURPOSE AND NONINFRINGEMENT.
 *
 * IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
 * LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY ARISING
 * FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE
 * USE OR OTHER DEALINGS IN THE SOFTWARE.
 *
 * ============================================================
 */

include "mercenaries.xs";
void G(string t=""){rmTriggerAddScriptLine(t);}
void Z(string t=""){G(t);}
//-------------------- Math functions -------------------------------------------
float PI = 3.14159265;
// Point on a circle in the X-Z plane. Angle is in radians.
vector circlePoint(vector center=cOriginVector, float radius=0.0, float angle=0.0) {
	return (center + vector(1,0,0)*sin(angle)*radius + vector(0,0,1)*cos(angle)*radius);
}
//-----------------------------------------------------------------------------

int objects = 0;
void addobject(string protoname="", vector point=cOriginVector, int player=0){
	int oID = rmCreateObjectDef(protoname+""+objects);
	rmAddObjectDefItem(oID,protoname,1,0.0);
	rmPlaceObjectDefAtPoint(oID,player,point,1);
	if(rmGetNumberUnitsPlaced(oID)==1) objects = objects + 1;
}
int pathblockid=0;
int mapsize=0;
void placePathBlocksLine(vector a=cInvalidVector,vector b=cInvalidVector){
	float dist=xsVectorLength(b-a);
	if(dist<=0.0) return;
	int i=0;
	const int blocksize=2;
	while(i<=dist){
		vector p = ((a*(dist-i))+(b*i))/dist;
		G("trArmyDispatch(\"0,0\",\"SPCPathBlock1\",1,"+xsVectorGetX(p)+",0,"+xsVectorGetZ(p)+",0,false);");
		i=i+blocksize;
	}
}

void main(void) {
	rmSetStatusText("",0.01);
	float numTiles=2604+300;
	mapsize=2.0*sqrt(numTiles*cNumberNonGaiaPlayers);
	rmSetMapSize(mapsize,mapsize);
	rmTerrainInitialize("default\default",0);
	rmSetStatusText("",0.2);
	G("int bastion_pos=-1;");
	Z("int units=-1;");
	Z("int unitTypes=-1;");
	Z("int civUnits=-1;");
	Z("bool ceReady=false;");
	Z("bool ceEnded=false;");
	Z("int ceStart=0;");
	Z("int cePhase=0;");
	Z("int ceFortHP=-1;");
	Z("int ceAlive=-1;");
	Z("int ceSelectors=-1;");
	Z("int ceMarkers=-1;");
	Z("int cePopLimit=100;");
	Z("int ceMatchLimitMS=2400000;");
	Z("int cePopulation=-1;");
	Z("void setCivUnits(int p=0,string a=\"\",string b=\"\",string c=\"\",string d=\"\"){");
	Z("  xsArraySetString(civUnits,p*4,a);");
	Z("  xsArraySetString(civUnits,p*4+1,b);");
	Z("  xsArraySetString(civUnits,p*4+2,c);");
	Z("  xsArraySetString(civUnits,p*4+3,d);");
	Z("}");
	Z("string getAvailableUnit(int p=0,int slot=0){");
	Z("  if(slot<0 || slot>=10) return(\"\");");
	Z("  if(slot<6) return(xsArrayGetString(unitTypes,slot));");
	Z("  return(xsArrayGetString(civUnits,p*4+slot-6));");
	Z("}");
	////////////////
	
	G("void selectAllGaiaUnitsofType(string protoname=\"\") {");
	G("  xsSetContextPlayer(0);");
	G("  kbLookAtAllUnitsOnMap();");
	G("  int q=kbUnitQueryCreate(\"\");");
	G("  kbUnitQueryResetData(q);");
	G("  kbUnitQueryResetResults(q);");
	G("  kbUnitQuerySetPlayerID(q, 0);"); 
	G("  kbUnitQuerySetUnitType(q,kbGetProtoUnitID(protoname));");
	G("  kbUnitQuerySetState(q,2);");
	G("  kbUnitQueryExecute(q);");
	G("  trUnitSelectClear();");
	G("  for(j=0;<kbUnitQueryNumberResults(q)) {");
	G("   int unit=kbUnitQueryGetResult(q,j);");
	G("   trUnitSelectByID(unit);");
	G("  }");
	G("  kbUnitQueryDestroy(q);");
	G("}");

	Z("int ceCost(string n=\"\"){");
	Z("  if(n==\"deNatTotenkopf\") return(4);");
	Z("  if(n==\"xpJaguarKnight\") return(2);");
	Z("  if(n==\"deNatRoyalArquebusier\") return(2);");
	Z("  if(n==\"Grenadier\") return(4);");
	Z("  if(n==\"Halberdier\") return(3);");
	Z("  if(n==\"deRevolutionaryScout\") return(3);");
	Z("  if(n==\"Musketeer\") return(2);");
	Z("  if(n==\"Dragoon\") return(3);");
	Z("  if(n==\"Hussar\") return(3);");
	Z("  if(n==\"deNatMountainTrooper\") return(2);");
	Z("  if(n==\"deMercBrigadier\") return(2);");
	Z("  if(n==\"deMercBosniak\") return(4);");
	Z("  if(n==\"deSaloonHajduk\") return(2);");
	Z("  if(n==\"deNatLineInfantry\") return(2);");
	Z("  if(n==\"ypConsulateStadhouders\") return(2);");
	Z("  if(n==\"deNatMountedInfantryRider\") return(3);");
	Z("  if(n==\"deNatMountedInfantry\") return(3);");
	Z("  if(n==\"deNatBrunswicker\") return(2);");
	Z("  if(n==\"deSaloonCrabat\") return(3);");
	Z("  if(n==\"deNatNorthernMusketeer\") return(3);");
	Z("  if(n==\"deSpyOttoman\") return(2);");
	Z("  if(n==\"deNatShockRider\") return(4);");
	Z("  if(n==\"deMercIrishBrigadier\") return(2);");
	Z("  if(n==\"ypConsulateCzapakaUhlan\") return(4);");
	Z("  if(n==\"Priest\") return(5);");
	Z("  if(n==\"Imam\") return(5);");
	Z("  if(n==\"dePadre\") return(5);");
	Z("  if(n==\"Surgeon\") return(5);");
	Z("  if(n==\"Missionary\") return(5);");
	Z("  if(n==\"xpAztecWarchief\") return(5);");
	Z("  if(n==\"xpIroquoisWarChief\") return(5);");
	Z("  if(n==\"xpLakotaWarchief\") return(5);");
	Z("  if(n==\"ypMonkChinese\") return(5);");
	Z("  if(n==\"ypMonkJapanese\") return(5);");
	Z("  if(n==\"ypMonkIndian\") return(5);");
	Z("  if(n==\"dePriestess\") return(5);");
	Z("  if(n==\"deGeneral\") return(5);");
	Z("  if(n==\"deAbun\") return(5);");
	Z("  return(5);");
	Z("}");
	Z("void ceBalance(int p=0,string n=\"\"){");
	Z("  trProtoUnitSetFlag(p,n,\"CreateUniqueInstance\",false);");
	Z("  if(n==\"deNatTotenkopf\"){");
	Z("    trModifyProtounit(n,p,0,180.0);");
	Z("    trModifyProtounitData(n,p,17,40,1);");
	Z("  }");
	Z("  if(n==\"xpJaguarKnight\"){");
	Z("    trModifyProtounit(n,p,0,-15.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deNatRoyalArquebusier\"){");
	Z("    trModifyProtounit(n,p,0,40.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"Grenadier\"){");
	Z("    trModifyProtounit(n,p,0,60.0);");
	Z("    trModifyProtounitData(n,p,17,40,1);");
	Z("  }");
	Z("  if(n==\"Halberdier\"){");
	Z("    trModifyProtounit(n,p,0,300.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deRevolutionaryScout\"){");
	Z("    trModifyProtounit(n,p,0,90.0);");
	Z("    trModifyProtounitData(n,p,17,30,1);");
	Z("  }");
	Z("  if(n==\"Musketeer\"){");
	Z("    trModifyProtounit(n,p,0,80.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"Dragoon\"){");
	Z("    trModifyProtounit(n,p,0,100.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"Hussar\"){");
	Z("    trModifyProtounit(n,p,0,30.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deNatMountainTrooper\"){");
	Z("    trModifyProtounit(n,p,0,50.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deMercBrigadier\"){");
	Z("    trModifyProtounit(n,p,0,70.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deMercBosniak\"){");
	Z("    trModifyProtounit(n,p,0,-100.0);");
	Z("    trModifyProtounitData(n,p,17,40,1);");
	Z("  }");
	Z("  if(n==\"deSaloonHajduk\"){");
	Z("    trModifyProtounit(n,p,0,70.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deNatLineInfantry\"){");
	Z("    trModifyProtounit(n,p,0,90.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"ypConsulateStadhouders\"){");
	Z("    trModifyProtounit(n,p,0,80.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deNatMountedInfantryRider\"){");
	Z("    trModifyProtounit(n,p,0,80.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deNatMountedInfantry\"){");
	Z("    trModifyProtounit(n,p,0,75.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deNatBrunswicker\"){");
	Z("    trModifyProtounit(n,p,0,85.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deSaloonCrabat\"){");
	Z("    trModifyProtounit(n,p,0,80.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deNatNorthernMusketeer\"){");
	Z("    trModifyProtounit(n,p,0,220.0);");
	Z("    trModifyProtounitData(n,p,17,35,1);");
	Z("  }");
	Z("  if(n==\"deSpyOttoman\"){");
	Z("    trModifyProtounit(n,p,0,40.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"deNatShockRider\"){");
	Z("    trModifyProtounit(n,p,0,160.0);");
	Z("    trModifyProtounitData(n,p,17,40,1);");
	Z("  }");
	Z("  if(n==\"deMercIrishBrigadier\"){");
	Z("    trModifyProtounit(n,p,0,70.0);");
	Z("    trModifyProtounitData(n,p,17,25,1);");
	Z("  }");
	Z("  if(n==\"ypConsulateCzapakaUhlan\"){");
	Z("    trModifyProtounit(n,p,0,210.0);");
	Z("    trModifyProtounitData(n,p,17,40,1);");
	Z("  }");
	Z("  if(n==\"Priest\"){");
	Z("    trModifyProtounit(n,p,0,50.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"Imam\"){");
	Z("    trModifyProtounit(n,p,0,50.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"dePadre\"){");
	Z("    trModifyProtounit(n,p,0,0.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"Surgeon\"){");
	Z("    trModifyProtounit(n,p,0,-110.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"Missionary\"){");
	Z("    trModifyProtounit(n,p,0,50.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"xpAztecWarchief\"){");
	Z("    trModifyProtounit(n,p,0,-250.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"xpIroquoisWarChief\"){");
	Z("    trModifyProtounit(n,p,0,-250.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"xpLakotaWarchief\"){");
	Z("    trModifyProtounit(n,p,0,-250.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"ypMonkChinese\"){");
	Z("    trModifyProtounit(n,p,0,-200.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"ypMonkJapanese\"){");
	Z("    trModifyProtounit(n,p,0,0.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"ypMonkIndian\"){");
	Z("    trModifyProtounit(n,p,0,0.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"dePriestess\"){");
	Z("    trModifyProtounit(n,p,0,-70.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"deGeneral\"){");
	Z("    trModifyProtounit(n,p,0,-250.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("  if(n==\"deAbun\"){");
	Z("    trModifyProtounit(n,p,0,-110.0);");
	Z("    trModifyProtounitData(n,p,17,50,1);");
	Z("  }");
	Z("}");
	Z("int ceUsedPop(int p=0){");
	Z("  int total=0;");
	Z("  for(slot=0;<10){");
	Z("    string n=getAvailableUnit(p,slot);");
	Z("    total=total+ceCost(n)*kbUnitCount(p,kbGetProtoUnitID(n),cUnitStateAlive);");
	Z("    if(n==\"deNatMountedInfantryRider\") total=total+ceCost(n)*kbUnitCount(p,kbGetProtoUnitID(\"deNatMountedInfantry\"),cUnitStateAlive);");
	Z("  }");
	Z("  total=total+2*kbUnitCount(p,kbGetProtoUnitID(\"ypMonkDisciple\"),cUnitStateAlive);");
	Z("  total=total+3*kbUnitCount(p,kbGetProtoUnitID(\"deHospitaller\"),cUnitStateAlive);");
	Z("  total=total+6*kbUnitCount(p,kbGetProtoUnitID(\"ypNatMercWarElephant\"),cUnitStateAlive);");
	Z("  return(total);");
	Z("}");
	Z("void ceSpecial(int p=0,string n=\"\"){");
	Z("  if(n==\"deNatTotenkopf\"){");
	Z("    trModifyProtounitAction(n,\"DeathStrikeChargeAttack\",p,5,1.0,1);");
	Z("  }");
	Z("  if(n==\"xpJaguarKnight\"){");
	Z("    trModifyProtounitAction(n,\"Stealth\",p,5,1.0,1);");
	Z("  }");
	Z("  if(n==\"deSpyOttoman\"){");
	Z("    trModifyProtounitAction(n,\"ChargeCarbineAttack\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"ChargePistolAttack\",p,5,1.0,1);");
	Z("  }");
	Z("  if(n==\"deNatShockRider\"){");
	Z("    trModifyProtounitAction(n,\"LanceChargeAttack\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"LanceChargeAttack\",p,2,75.0,1);");
	Z("  }");
	Z("  if(n==\"deMercBosniak\"){");
	Z("    trModifyProtounitAction(n,\"LanceChargeAttack\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"AutoStealth\",p,5,1.0,1);");
	Z("  }");
	Z("  if(n==\"deNatRoyalArquebusier\"){");
	Z("    trModifyProtounitAction(n,\"EagleEyeChargeAttack\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"EagleEyeChargeAttack\",p,2,100.0,1);");
	Z("  }");
	Z("  if(n==\"Halberdier\"){");
	Z("    trModifyProtounitAction(n,\"IncreaseHPWithUnits\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"RomanTactics2\",p,5,1.0,1);");
	Z("    trProtoUnitSetUnitType(p,n,\"LogicalTypeRomanTactics\",true);");
	Z("  }");
	Z("  if(n==\"Imam\"){");
	Z("    trModifyProtounitAction(n,\"ExtraDamage\",p,5,1.0,1);");
	Z("  }");
	Z("  if(n==\"dePadre\"){");
	Z("    trModifyProtounitAction(n,\"Heal\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"AreaHeal\",p,5,1.0,1);");
	Z("    trModifyProtounitAction(n,\"AreaHealDolores\",p,5,0.0,1);");
	Z("    trModifyProtounitAction(n,\"AreaHealDoloresImproved\",p,5,0.0,1);");
	Z("    trProtoUnitSetUnitType(p,n,\"Hero\",false);");
	Z("  }");
	Z("  if(n==\"deRevolutionaryScout\") trProtoUnitSetFlag(p,n,\"CanDodgeAttacks\",true);");
	Z("  if(n==\"dePadre\" || n==\"Priest\" || n==\"Surgeon\" || n==\"Missionary\" || n==\"deAbun\" || n==\"dePriestess\") trProtoUnitSetFlag(p,n,\"CanAutoHeal\",true);");
	Z("  if(n==\"ypMonkJapanese\") trTechSetStatus(p,2308,2);");
	Z("  trProtoUnitSetFlag(p,n,\"DoNotDieAtZeroHitpoints\",false);");
	Z("}");

	G("rule a active {");	
	
	Z("xsSetContextPlayer(0);");
	Z("civUnits = xsArrayCreateString(cNumberPlayers*4,\"\",\"CivUnits\");");
	// Civilization rosters: six common + three combat + one support.
	for(p=1;<cNumberPlayers){
		int civ=rmGetPlayerCiv(p);
		string a="Musketeer"; string b="Hussar"; string c="Dragoon"; string d="Priest";
		if(civ==rmGetCivID("British")){ a="Musketeer"; b="Dragoon"; c="deNatMountainTrooper"; d="Priest"; }
		if(civ==rmGetCivID("French")){ a="Musketeer"; b="Hussar"; c="deMercBrigadier"; d="Imam"; }
		if(civ==rmGetCivID("Spanish")){ a="deMercBosniak"; b="deSaloonHajduk"; c="deNatLineInfantry"; d="dePadre"; }
		if(civ==rmGetCivID("Portuguese")){ a="deNatMountainTrooper"; b="Dragoon"; c="deNatNorthernMusketeer"; d="Priest"; }
		if(civ==rmGetCivID("Dutch")){ a="deNatLineInfantry"; b="ypConsulateStadhouders"; c="deNatMountedInfantryRider"; d="Surgeon"; }
		if(civ==rmGetCivID("Germans")){ a="deNatBrunswicker"; b="deNatMountainTrooper"; c="deSaloonCrabat"; d="Imam"; }
		if(civ==rmGetCivID("Russians")){ a="deNatNorthernMusketeer"; b="deSaloonHajduk"; c="Hussar"; d="Missionary"; }
		if(civ==rmGetCivID("Ottomans")){ a="deSpyOttoman"; b="deMercBosniak"; c="deNatLineInfantry"; d="Imam"; }
		if(civ==rmGetCivID("XPAztec")){ a="deNatLineInfantry"; b="deNatShockRider"; c="deNatNorthernMusketeer"; d="xpAztecWarchief"; }
		if(civ==rmGetCivID("XPIroquois")){ a="deNatMountainTrooper"; b="deNatMountedInfantryRider"; c="deNatBrunswicker"; d="xpIroquoisWarChief"; }
		if(civ==rmGetCivID("XPSioux")){ a="deNatShockRider"; b="deNatMountedInfantryRider"; c="deSaloonCrabat"; d="xpLakotaWarchief"; }
		if(civ==rmGetCivID("Chinese")){ a="deSaloonCrabat"; b="deNatLineInfantry"; c="deNatMountedInfantryRider"; d="ypMonkChinese"; }
		if(civ==rmGetCivID("Japanese")){ a="deNatShockRider"; b="deNatMountainTrooper"; c="deNatBrunswicker"; d="ypMonkJapanese"; }
		if(civ==rmGetCivID("Indians")){ a="deNatMountainTrooper"; b="deMercBosniak"; c="deNatLineInfantry"; d="ypMonkIndian"; }
		if(civ==rmGetCivID("DESwedish")){ a="deNatNorthernMusketeer"; b="deNatBrunswicker"; c="deSaloonCrabat"; d="Surgeon"; }
		if(civ==rmGetCivID("DEInca")){ a="deSaloonHajduk"; b="deNatLineInfantry"; c="deNatShockRider"; d="dePriestess"; }
		if(civ==rmGetCivID("DEAmericans")){ a="Musketeer"; b="deMercIrishBrigadier"; c="deNatMountedInfantryRider"; d="deGeneral"; }
		if(civ==rmGetCivID("DEMexicans")){ a="deSaloonHajduk"; b="deNatLineInfantry"; c="deMercBosniak"; d="dePadre"; }
		if(civ==rmGetCivID("DEEthiopians")){ a="deNatShockRider"; b="deNatMountedInfantryRider"; c="deNatMountainTrooper"; d="deAbun"; }
		if(civ==rmGetCivID("DEHausa")){ a="deMercBosniak"; b="deNatMountainTrooper"; c="deSaloonCrabat"; d="Imam"; }
		if(civ==rmGetCivID("DEItalians")){ a="deNatBrunswicker"; b="deNatMountainTrooper"; c="deMercBosniak"; d="dePadre"; }
		if(civ==rmGetCivID("DEMaltese")){ a="deNatLineInfantry"; b="deNatNorthernMusketeer"; c="deMercBrigadier"; d="Priest"; }
		if(civ==rmGetCivID("DEDanish")){ a="deNatNorthernMusketeer"; b="Dragoon"; c="deSaloonCrabat"; d="Surgeon"; }
		if(civ==rmGetCivID("DEPolish")){ a="ypConsulateCzapakaUhlan"; b="deNatShockRider"; c="deSaloonHajduk"; d="Imam"; }
		Z("setCivUnits("+p+",\""+a+"\",\""+b+"\",\""+c+"\",\""+d+"\");");
	}
	Z("unitTypes=xsArrayCreateString(6,\"\",\"unitTypes\");");
	Z("xsArraySetString(unitTypes,0,\"deNatTotenkopf\");");
	Z("xsArraySetString(unitTypes,1,\"xpJaguarKnight\");");
	Z("xsArraySetString(unitTypes,2,\"deNatRoyalArquebusier\");");
	Z("xsArraySetString(unitTypes,3,\"Grenadier\");");
	Z("xsArraySetString(unitTypes,4,\"Halberdier\");");
	Z("xsArraySetString(unitTypes,5,\"deRevolutionaryScout\");");
	Z("bastion_pos=xsArrayCreateVector(cNumberPlayers,cInvalidVector,\"Bastion\");");
	Z("units=xsArrayCreateVector(cNumberPlayers*10,cInvalidVector,\"PickerPositions\");");
	Z("ceFortHP=xsArrayCreateFloat(cNumberPlayers,0.0,\"FortHP\");");
	Z("ceAlive=xsArrayCreateInt(cNumberPlayers,0,\"Alive\");");
	Z("ceSelectors=xsArrayCreateInt(cNumberPlayers,-1,\"Selectors\");");
	Z("ceMarkers=xsArrayCreateInt(cNumberPlayers*10,-1,\"Markers\");");
	Z("cePopulation=xsArrayCreateInt(cNumberPlayers,0,\"ArmyBudget\");");
	vector mapCenter=vector(1,0,1)*(mapsize/2.0);
	vector last_corner_of_gate=cOriginVector;
	vector first_corner_of_gate=cOriginVector;
	vector last_corner_of_gate2=cOriginVector;
	vector first_corner_of_gate2=cOriginVector;
	vector veryfirstcorner=cOriginVector;
	G("trUnitSelectClear();");

	for(ii=2;<=(cNumberNonGaiaPlayers*2+1)) {
		int i=ii/2;
		float angle=PI*ii/cNumberNonGaiaPlayers;
		if((ii%2)==0) {
			for(j=11;<210) {
				rmCreateArmy(i,""+i+","+j);
			}
			vector bastions=circlePoint(mapCenter,mapsize/2.0-30.0,angle);
			G(" xsArraySetVector(bastion_pos,"+i+",vector("+xsVectorGetX(bastions)+",0,"+xsVectorGetZ(bastions)+"));");			
			for(j=0;<8) {
				if(j!=4) {
					//-------- forttowers ---------------------
					vector forttowers_pos = circlePoint(bastions,15.0,angle+2.0*PI*j/8.0);
					if(j==0) G("trArmyDispatch(\""+i+",206\",\"MercJaeger\",1,"+xsVectorGetX(forttowers_pos)+",0,"+xsVectorGetZ(forttowers_pos)+","+(i*(360.0/cNumberNonGaiaPlayers)+(j)*360.0/8.0)+",false);");					 
					else {
						G("trArmyDispatch(\""+i+",207\",\"MercBlackRider\",1,"+xsVectorGetX(forttowers_pos)+",0,"+xsVectorGetZ(forttowers_pos)+","+(i*(360.0/cNumberNonGaiaPlayers)+(j)*360.0/8.0)+",false);");					 
					}
				}
			}
			for(j=0;<16) {
				//-------- fortwalls --------------------- 
				vector fortwalls_pos = circlePoint(bastions,25.0,angle+2.0*PI*j/16.0);
				if(j!=7 && j!=8 && j!=9) {		
					G("trUnitSelectClear();");
					G("trArmyDispatch(\"0,2\",\"MercMameluke\",1,"+xsVectorGetX(fortwalls_pos)+",0,"+xsVectorGetZ(fortwalls_pos)+","+(i*(360.0/cNumberNonGaiaPlayers)+((j))*360.0/16.0)+",true);");

					//------ fortcorners ---------------------
					vector fortcorners_pos = circlePoint(bastions,25.0,angle+2.0*PI*j/16.0-PI/16.0);
					G("trUnitSelectClear();");
					G("trArmyDispatch(\"0,3\",\"MercHackapell\",1,"+xsVectorGetX(fortcorners_pos)+",0,"+xsVectorGetZ(fortcorners_pos)+","+(i*(360.0/cNumberNonGaiaPlayers)+(j)*360.0/16.0)+",true);");
				}
				else {
					G("trArmyDispatch(\""+i+",203\",\"MercRonin\",1,"+xsVectorGetX(fortwalls_pos)+",0,"+xsVectorGetZ(fortwalls_pos)+","+(i*(360.0/cNumberNonGaiaPlayers)+((j))*360.0/16.0+180.0)+",false);");
				}
				
				if(j==6) {
					first_corner_of_gate2=first_corner_of_gate;
					first_corner_of_gate=fortcorners_pos;
					if(i==cNumberNonGaiaPlayers) placePathBlocksLine(veryfirstcorner,first_corner_of_gate);
				}
				if(j==10) {					
					last_corner_of_gate2=last_corner_of_gate;
					last_corner_of_gate=fortcorners_pos;
					if(i==1)veryfirstcorner=fortcorners_pos;
					if(last_corner_of_gate!=cOriginVector && first_corner_of_gate2!=cOriginVector) placePathBlocksLine(first_corner_of_gate2,last_corner_of_gate);
				}
			}
		}
		
		else {
			vector unitpicker=circlePoint(mapCenter,mapsize/2.0-27.0,angle);
	
			int UPA = rmCreateArea("unitpicker"+i);
			rmSetAreaLocation(UPA, xsVectorGetX(unitpicker)/mapsize, xsVectorGetZ(unitpicker)/mapsize); 
			rmSetAreaElevationVariation(UPA, 1.0);
			rmSetAreaSize(UPA, 5.0/mapsize, 5.0/mapsize);
			rmSetAreaCoherence(UPA, 1.0);
			rmSetAreaTerrainType(UPA, "texas\ground5_tex");
			rmBuildArea(UPA);
   
			G(" trCreateRevealer("+i+",\"unitpicker_sight\",vector("+xsVectorGetX(unitpicker)+",0,"+xsVectorGetZ(unitpicker)+"),20,false);");
			int selectorObject=objects;
			addobject("IGCOldCoot",unitpicker,i);
			if(objects>selectorObject) Z("xsArraySetInt(ceSelectors,"+i+","+selectorObject+");");
			for(j=0;<16.0) {
				vector pickerwalls=circlePoint(unitpicker,20.0,2.0*PI*j/16.0-PI);
				G("trUnitSelectClear();");
				G("trArmyDispatch(\"0,1\",\"MercHighlander\",1,"+xsVectorGetX(pickerwalls)+",0,"+xsVectorGetZ(pickerwalls)+","+(j*360.0/16.0)+",true);");
			}
			for(j=0;<10) {
				vector units=circlePoint(unitpicker,14.0,2.0*PI*j/10.0-PI);
				rmCreateArmy(0, "units"+i+"_"+j);
				G("xsArraySetVector(units,"+(i*10+j)+",vector("+xsVectorGetX(units)+",0,"+xsVectorGetZ(units)+"));");
				int markerObject=objects;
				addobject("CinematicBlock",units,0);
				if(objects>markerObject) Z("xsArraySetInt(ceMarkers,"+(i*10+j)+","+markerObject+");");
			}
		}
	}
	for(ii=1;<cNumberPlayers) {
	 addobject("AIStart",xsVectorSetZ(xsVectorSetX(cOriginVector,mapsize/2),mapsize/2),ii);
	}
	
	G(" for(i=1;<cNumberPlayers){ ");
	G("  trUnitSelectClear();");
	G("  trArmySelectInt(i,203);");
	G("  trUnitChangeProtoUnit(\"SPCFortGate\");");
	G(" }");
	
	G(" for(i=1;<cNumberPlayers){ ");
	G("  trUnitSelectClear();");
	G("  trArmySelectInt(i,206);");
	G("  trUnitChangeProtoUnit(\"SPCFortCenter\");");
	G(" }");
	G(" for(i=1;<cNumberPlayers){ ");
	G("  trUnitSelectClear();");
	G("  trArmySelectInt(i,207);");
	G("  trUnitChangeProtoUnit(\"SPCFortTower\");");
	G(" }");
	
	G(" selectAllGaiaUnitsofType(\"MercMameluke\");");
	G(" trUnitMakeInvulnerable(true);");
	G(" trUnitChangeProtoUnit(\"SPCFortWallLarge\");");
	
	
	G(" selectAllGaiaUnitsofType(\"MercHighlander\");");
	G(" trUnitMakeInvulnerable(true);");
	G(" trUnitChangeProtoUnit(\"WallStraight5\");");
	
	G(" selectAllGaiaUnitsofType(\"MercHackapell\");");
	G(" trUnitMakeInvulnerable(true);");
	G(" trUnitChangeProtoUnit(\"SPCFortCorner\");");
	
	for(i=1;<=cNumberNonGaiaPlayers) {
		G(" trPlayerSetDiplomacy("+i+",0,\"neutral\");");
		G(" trPlayerSetDiplomacy(0,"+i+",\"neutral\");");
		G(" trCreateRevealer("+i+",\"map_center\",vector("+(mapsize/2)+",0,"+(mapsize/2)+"),"+(12*cNumberNonGaiaPlayers)+",false);");
		G(" trCreateRevealer("+i+",\"base\",xsArrayGetVector(bastion_pos,"+i+"),30,false);");
		G("trModifyProtounit(\"SPCFortTower\","+i+",2,-22);");
		G("trModifyProtounit(\"SPCFortCenter\","+i+",2,-15);");
		G("trModifyProtounit(\"SPCFortCenter\","+i+",0,5000);");
		G("trModifyProtounit(\"IGCOldCoot\","+i+",2,-19);");
		G("trModifyProtounit(\"IGCOldCoot\","+i+",1,2.25);");
		G("trPlayerSetHCAccess("+i+",false);");
	}
	G("trMusicPlay(\"music\\battle\\Ruinion.mp3\", \"0.1\");");
	Z("for(i=1;<cNumberPlayers){");
	Z("  trPlayerSetAge(i,1,false);");
	Z("  trPlayerSetAge(i,2,false);");
	Z("}");
	Z("xsDisableSelf();");
	Z("}");

	G("rule init active minInterval 1 {");
	Z("if(unitTypes<0 || civUnits<0) return;");
    Z(" gadgetUnreal(\"ScoreLabel\");");
    Z(" gadgetUnreal(\"PlayerList\");");
    Z(" gadgetUnreal(\"resourcePanel_Food\");");
    Z(" gadgetUnreal(\"resourcePanel_Wood\");");
    Z(" gadgetUnreal(\"resourcePanel_Idle\");");
    Z(" gadgetUnreal(\"SettlerCountDialog_goldLabel\");");
    Z(" gadgetUnreal(\"gold_gatherpermin\");");
    Z(" gadgetUnreal(\"AgeUpButton\");");
	Z("xsSetContextPlayer(0);");
	Z("for(p=1;<cNumberPlayers){");
	Z("  trTechSetStatus(p,529,2);");
	Z("  trTechSetStatus(p,5498,2);");
	Z("  trTechSetStatus(p,6106,2);");
	Z("  bool needsCavalryTech=false;");
	Z("  for(slot=6;<9){");
	Z("    string cavalry=getAvailableUnit(p,slot);");
	Z("    if(cavalry==\"Hussar\" || cavalry==\"Dragoon\") needsCavalryTech=true;");
	Z("  }");
	Z("  if(needsCavalryTech) trTechSetStatus(p,6107,2);");
	Z("  for(slot=0;<10){");
	Z("    string n=getAvailableUnit(p,slot);");
	Z("    ceBalance(p,n);");
	Z("    ceSpecial(p,n);");
	Z("    if(n==\"deNatMountedInfantryRider\") ceBalance(p,\"deNatMountedInfantry\");");
	Z("  }");
	Z("  if(getAvailableUnit(p,9)==\"dePadre\") trTechSetStatus(p,4318,2);");
	Z("}");
	Z("for(p=1;<cNumberPlayers){");
	Z("  for(slot=0;<10){");
	Z("    int marker=xsArrayGetInt(ceMarkers,p*10+slot);");
	Z("    if(marker<0) continue;");
	Z("    trUnitSelectClear();");
	Z("    trUnitSelect(\"\"+marker);");
	Z("    trUnitChangeProtoUnit(getAvailableUnit(p,slot));");
	Z("    trUnitMakeInvulnerable(true);");
	Z("  }");
	Z("}");
	Z("trUnitSelectClear();");
	Z("ceStart=trTimeMS();");
	Z("ceReady=true;");
	Z("xsDisableSelf();");
	Z("}");
	Z("rule disable_plans active minInterval 5 {");
	Z("  if(ceReady==false || ceEnded) return;");
	Z("  for(p=1;<cNumberPlayers){");
	Z("    trKillAIPlan(p,\"Land Explore\");");
	Z("    trKillAIPlan(p,\"Primary Land Defend\");");
	Z("    trKillAIPlan(p,\"Land Reserve Units\");");
	Z("  }");
	Z("}");
	Z("rule welcome active minInterval 1 {");
	Z("  if(ceReady==false) return;");
	Z("  trChatSendToPlayer(0,-1,\"Colosseum Extreme: move your selector to a unit to spawn. Destroy enemy forts. Time limit: 40 minutes.\");");
	Z("  xsDisableSelf();");
	Z("}");
	Z("rule main_loop active minInterval 1 {");
	Z("  if(ceReady==false || ceEnded) return;");
	Z("  xsSetContextPlayer(0);");
	Z("  kbLookAtAllUnitsOnMap();");
	Z("  for(p=1;<cNumberPlayers){");
	Z("    if(trPlayerActive(p)==false) continue;");
	Z("    int selector=xsArrayGetInt(ceSelectors,p);");
	Z("    if(selector<0) continue;");
	Z("    xsSetContextPlayer(p);");
	Z("    int used=ceUsedPop(p);");
	Z("    vector selectorPos=kbGetBlockPosition(\"\"+selector);");
	Z("    if(selectorPos==cInvalidVector) continue;");
	Z("    for(slot=0;<10){");
	Z("      if(xsArrayGetInt(ceMarkers,p*10+slot)<0) continue;");
	Z("      if(xsVectorLength(selectorPos-xsArrayGetVector(units,p*10+slot))>=3.0) continue;");
	Z("      string n=getAvailableUnit(p,slot);");
	Z("      int count=3;");
	Z("      if(slot==9) count=1;");
	Z("      while(count>0 && ((used+count*ceCost(n))>cePopLimit)) count=count-1;");
	Z("      if(count>0){");
	Z("        vector pos=xsArrayGetVector(bastion_pos,p);");
	Z("        trArmyDispatch(\"\"+p+\",1\",n,count,xsVectorGetX(pos),0,xsVectorGetZ(pos),0,true);");
	Z("        used=used+count*ceCost(n);");
	Z("      }");
	Z("      break;");
	Z("    }");
	Z("    xsArraySetInt(cePopulation,p,used);");
	Z("  }");
	Z("xsSetContextPlayer(0);");
	Z("trUnitSelectClear();");
	Z("}");
	Z("rule ceVictory active minInterval 1 {");
	Z("  if(ceReady==false || ceEnded) return;");
	Z("  xsSetContextPlayer(0);");
	Z("  int elapsed=trTimeMS()-ceStart;");
	Z("  int phase=0;");
	Z("  if(elapsed>=1800000) phase=1;");
	Z("  if(elapsed>=2100000) phase=2;");
	Z("  if(elapsed>=2280000) phase=3;");
	Z("  for(p=1;<cNumberPlayers){");
	Z("    trUnitSelectClear();");
	Z("    trArmySelectInt(p,206);");
	Z("    bool alive=trPlayerActive(p) && trUnitDead()==false;");
	Z("    xsArraySetInt(ceAlive,p,0);");
	Z("    xsArraySetFloat(ceFortHP,p,0.0);");
	Z("    if(alive){");
	Z("      xsArraySetInt(ceAlive,p,1);");
	Z("      if(phase>cePhase) trDamageUnitPercent(20.0);");
	Z("      if(trUnitDead()) { xsArraySetInt(ceAlive,p,0); trSetPlayerDefeated(p); }");
	Z("      else xsArraySetFloat(ceFortHP,p,100.0-trUnitPercentDamaged());");
	Z("    } else if(trPlayerActive(p)) trSetPlayerDefeated(p);");
	Z("  }");
	Z("  if(phase>cePhase){");
	Z("    cePhase=phase;");
	Z("    trChatSendToPlayer(0,-1,\"Sudden Death: all surviving forts lose 20% HP.\");");
	Z("  }");
	Z("  int winner=0;");
	Z("  float best=-1.0;");
	Z("  int survivors=0;");
	Z("  for(p=1;<cNumberPlayers){");
	Z("    if(xsArrayGetInt(ceAlive,p)==0) continue;");
	Z("    survivors=survivors+1;");
	Z("    bool enemy=false;");
	Z("    float score=xsArrayGetFloat(ceFortHP,p);");
	Z("    for(q=1;<cNumberPlayers){");
	Z("      if(q==p || xsArrayGetInt(ceAlive,q)==0) continue;");
	Z("      if(trPlayerGetDiplomacy(p,q)==\"ally\" && trPlayerGetDiplomacy(q,p)==\"ally\") score=score+xsArrayGetFloat(ceFortHP,q);");
	Z("      else enemy=true;");
	Z("    }");
	Z("    if(enemy==false){ winner=p; break; }");
	Z("    if(elapsed>=ceMatchLimitMS && score>best){ best=score; winner=p; }");
	Z("  }");
	Z("  if(winner>0 || survivors==0){");
	Z("    ceEnded=true;");
	Z("    for(p=1;<cNumberPlayers){");
	Z("      if(winner>0 && xsArrayGetInt(ceAlive,p)==1 && (p==winner || (trPlayerGetDiplomacy(winner,p)==\"ally\" && trPlayerGetDiplomacy(p,winner)==\"ally\"))) trSetPlayerWon(p);");
	Z("      else if(trPlayerActive(p)) trSetPlayerDefeated(p);");
	Z("    }");
	Z("    trEndGame();");
	Z("    xsDisableSelf();");
	Z("  }");
	Z("  trUnitSelectClear();");
	Z("}");
	G("rule experienceToGold");
	G("active");
	G("minInterval 1");
	G("{");
	G("    if(ceReady==false || ceEnded) return;");
	G("    for(p = 1; < cNumberPlayers) {");
	G("        if(trPlayerActive(p)) {");
	G("            float xp = trPlayerCurrentXPCount(p);");
	G("            if(xp > 0) {");
	G("                trPlayerGrantResources(p, \"XP\", (-1.0)*xp);");
	G("                trPlayerGrantResources(p, \"Gold\", xp);");
	G("            }");
	G("        }");
	G("    }");
	G("}");
	

	

	
	
	rmSetStatusText("",1.0);
}
