setTimeForScripts 90;

call compile preprocessFileLineNumbers "\dz\modulesDayZ\init.sqf";

DZ_MP_CONNECT = true;
DZ_MAX_ZOMBIES = 500;

if (isServer) then
{
  dbLoadHost;
  if ((isNil "init_newPlayer") || (isNil "init_newBody")) then
  {
    call compile preprocessFileLineNumbers "\dz\server\scripts\init.sqf";
  };

  // The client sends a zero-based index ordered by race and then gender.
  private ["_characterConfig", "_skinFormat", "_races", "_genders"];
  _characterConfig = configFile >> "CfgCharacterCreation";
  _skinFormat = getText (_characterConfig >> "format");
  _races = getArray (_characterConfig >> "race");
  _genders = getArray (_characterConfig >> "gender");
  if (isNil "DZ_SkinsArray" || { (count DZ_SkinsArray) != (count _races) * (count _genders) }) then
  {
    DZ_SkinsArray = [];
    {
      private ["_race"];
      _race = _x;
      { DZ_SkinsArray set [count DZ_SkinsArray, format [_skinFormat, _x, _race]]; } forEach _genders;
    } forEach _races;
  };

  if (isNil "dbLoadPlayer") then
  {
    dbLoadPlayer = compile preprocessFileLineNumbers "\dz\server\scripts\functions\dbLoadPlayer.sqf";
  };
  call dbLoadPlayer;
};

_humidity = random 1;
//setDate getSystemTime;
setDate [2013, 12, 16, 15, 0];
0 setOvercast _humidity;
simulWeatherSync;

_position = [7500,7500,0];
//exportProxies [_position,200000];
call init_spawnZombies;
sleep 1;
importProxies;
spawnLoot [_position,30000,35000];

dbInitServer;

// Persistent world objects (vehicles / tents)
call compile preprocessFileLineNumbers "dz_worldPersist.sqf";

setTimeForScripts 0.03;
