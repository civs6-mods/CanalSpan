-- Independent entry must not change native/foreign rows or cached provider data.
local source='src/CanalSpan/'
local human,ready,route,multi,raw,fail,visits,calls
local entry={Index=10,Hash=10,DistrictType='DISTRICT_CS_LONG_CANAL',Name='long'}
local queue={CanProduce=function()error('native eligibility must stay untouched')end,
 HasBeenPlaced=function(_,h)return h==3 end,GetDistrictCost=function()return 162 end,GetTurnsLeft=function()return 12 end}
local city={GetBuildQueue=function()return queue end}
GameConfiguration={IsAnyMultiplayer=function()return multi end};Locale={Lookup=function(k)return 'translated:'..k end}
CanalSpan={CanPlan=function()return human end,CongressBlocked=function()return false end,PreviewCost=function()return 162 end,PreviewTurns=function(_,span)return 12*span end,Ready=function()return ready end,Entry=function()return entry end,
 Visit=function()visits=visits+1;return route end,Decode=function(n)return n:match('^DISTRICT_CS_CANAL_')end}
function include(n)assert(loadfile(source..n..'.lua'))()end
function GetDataHelper(...)calls=calls+1;if fail then error(fail,0)end;return raw,... end
function GetData(...)return GetDataHelper(...)end
function GetPanelData(...)return GetDataHelper(...)end
include('ProductionPanel_CanalSpan')
local cases=0
for _,combined in ipairs({false,true})do for _,h in ipairs({false,true})do for _,r in ipairs({false,true})do for _,valid in ipairs({false,true})do
 human,ready,route,multi=h,r,valid,false;visits,calls=0,0
 local native={Type='DISTRICT_CANAL',Hash=1,Disabled=true,Enable=false,ToolTip='native',BasicTT='native',GoldEnable=true}
 local resume={Type='DISTRICT_CS_CANAL_3_D0',Hash=3,Enable=true,ToolTip='',BasicTT='',GoldEnable=true}
 local foreign={Type='DISTRICT_BS_BRIDGE_1',Hash=5,Extra={keep=true}}
 local items={native,{Type='DISTRICT_CS_CANAL_2_D0',Hash=2},resume,foreign,{Type='DISTRICT_CS_WORKSITE_SEGMENT',Hash=9}}
 local key=combined and 'Districts' or 'DistrictItems'
 raw={City=city,[key]=items,DistrictPurchases={native,items[2],foreign},Other={keep=true}}
 local data,a,b,c=(combined and GetPanelData or GetData)('first',nil,'last')
 assert(a=='first' and b==nil and c=='last' and calls==1)
 local visible=data[key];assert(#visible==(h and r and 4 or 3))
 assert(visible[1]==native and native.Disabled and not native.Enable and native.ToolTip=='native')
 assert(visible[2].Hash==3 and visible[3]==foreign and resume.GoldEnable)
 if combined then assert(not visible[2].GoldEnable)end
 if h and r then
  local item=visible[4];assert(item.Type==entry.DistrictType and item.Enable==valid and item.Disabled~=valid)
  assert(not item.GoldEnable and not item.FaithEnable and visits==1)
  -- Stock PopulateDistrictsWithNestedBuildings compares this unconditionally.
  assert(item.ContaminatedTurns==0 and not(item.ContaminatedTurns>0))
  assert(item.TurnsLeft==24 and item.Turns==24)
 else assert(visits==0)end
 assert(#items==5 and data.Other==raw.Other and #raw.DistrictPurchases==3 and #data.DistrictPurchases==2)
 assert(#CanalSpan_FilterProductionData(data)[key]==#visible,'do not duplicate entry')
 cases=cases+1
end end end end
for _,data in ipairs({{}, {City=city,DistrictItems={metadata='keep'}},
 {City=city,DistrictItems={[2]={Type='DISTRICT_CANAL',Hash=1}}},
 {City=city,DistrictItems=setmetatable({}, {})},setmetatable({City=city},{})})do
 assert(CanalSpan_FilterProductionData(data)==data)
end
assert(CanalSpan_FilterProductionData(nil)==nil)
multi=true;assert(GetData()==raw);multi=false
local marker={error=true};fail=marker;local ok,err=pcall(GetData);assert(not ok and err==marker);fail=nil
assert(GetData());local wrapped=GetData;include('ProductionPanel_CanalSpan');assert(GetData==wrapped)
raw=nil;local a,b=GetData('nil-data');assert(a==nil and b=='nil-data')
print('CS_PRODUCTION_PASS',cases,'human/AI, unlock, route, stock/Concise, native preservation, cache and provider cases')
