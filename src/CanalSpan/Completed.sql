-- Independent completed long-canal tiles. The native Canal is read only.
-- Canal=1 asks the GS engine to provide its ordinary canal movement behavior;
-- this is not a replacement and does not inherit modifiers targeting DISTRICT_CANAL.
-- InternalOnly blocks the engine's unit pillage operation. Keep completed tiles
-- public to combat; MaxPerPlayer=0 still prevents ordinary player/AI starts.
INSERT INTO Types(Type,Kind) VALUES('DISTRICT_CS_LONG_CANAL_SEGMENT','KIND_DISTRICT');
CREATE TEMP TABLE CS_CompletedDistrict AS SELECT * FROM Districts WHERE DistrictType='DISTRICT_CANAL';
UPDATE CS_CompletedDistrict SET DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT',
 Name='LOC_CS_LONG_CANAL_NAME',Description='LOC_CS_LONG_CANAL_HELP',
 PrereqTech=NULL,PrereqCivic=NULL,
 Cost=0,RequiresPopulation=0,OnePerCity=0,InternalOnly=0,MaxPerPlayer=0,
 TraitType=NULL,Maintenance=0,Appeal=0,Housing=0,Entertainment=0;
INSERT INTO Districts SELECT * FROM CS_CompletedDistrict;
DROP TABLE CS_CompletedDistrict;
CREATE TEMP TABLE CS_CompletedXP2 AS SELECT * FROM Districts_XP2 WHERE DistrictType='DISTRICT_CANAL';
UPDATE CS_CompletedXP2 SET DistrictType='DISTRICT_CS_LONG_CANAL_SEGMENT';
INSERT INTO Districts_XP2 SELECT * FROM CS_CompletedXP2;
DROP TABLE CS_CompletedXP2;
INSERT INTO District_ValidTerrains(DistrictType,TerrainType)
 SELECT 'DISTRICT_CS_LONG_CANAL_SEGMENT',TerrainType FROM District_ValidTerrains WHERE DistrictType='DISTRICT_CANAL';
