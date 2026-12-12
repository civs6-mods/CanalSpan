-- Exercise the actual WorldInput confirmation path and operation ordering.
local source='src/CanalSpan/'
local selected,valid,human,multi,accepted,requests,nativeCalls=10,true,true,false,nil,{},0
local plan={Anchor=20,Span=3,Direction=1,Plots={20,21,22},Start=19,Finish=23}
local row={Index=31,Hash=310,DistrictType='DISTRICT_CS_CANAL_3_D1'}
local city={GetOwner=function()return 0 end,GetID=function()return 7 end}
local p={GetX=function()return 20 end,GetY=function()return 2 end}
GameInfo={Districts={[1]={DistrictType='DISTRICT_CANAL'},[10]={DistrictType='DISTRICT_CS_LONG_CANAL'}}}
GameConfiguration={IsAnyMultiplayer=function()return multi end}
YieldTypes={GOLD=1,FAITH=2};CityCommandTypes={PARAM_YIELD_TYPE=1}
CityOperationTypes={PARAM_DISTRICT_TYPE=2,PARAM_X=3,PARAM_Y=4,BUILD=5,PARAM_INSERT_MODE=6}
PlayerOperations={EXECUTE_SCRIPT=8};InterfaceModeTypes={DISTRICT_PLACEMENT=9,SELECTION=10}
CanalSpan={CanPlan=function()return human end,Type=function()return row end,
 Visit=function(_,callback)callback(plan)end,Find=function()return valid and plan or nil end,SameRoute=function(a,b)return a==b end}
UI={GetInterfaceModeParameter=function(k)return k==2 and selected or 0 end,GetHeadSelectedCity=function()return city end,
 GetInterfaceMode=function()return 9 end,GetCursorPlotID=function()return 20 end,
 RequestPlayerOperation=function(owner,operation,args)requests[#requests+1]={'start',owner,operation,args}end}
CityManager={RequestOperation=function(c,operation,args)requests[#requests+1]={'build',c,operation,args}end}
Map={IsPlot=function()return true end,GetPlotByIndex=function()return p end}
UILens=setmetatable({},{__index=function()return function()end end})
LuaEvents=setmetatable({CanalSpan_OpenPlacementPicker=function(c,plans,preview,accept)assert(#plans==1);accepted=accept end},
 {__index=function()return function()end end})
Events=setmetatable({},{__index=function()return {Add=function()end}end})
Locale={Lookup=function(k)return k end}
local function native()nativeCalls=nativeCalls+1;return 'native' end
ConfirmPlaceDistrict=native;RealizePlotArtForDistrictPlacement=native;RealizeCurrentPlaceDistrictOrWonderPlot=native
SetInsertModeParams=function(args)args[6]=42 end;ExitPlacementMode=function()end
assert(loadfile(source..'WorldInput_CanalSpan.lua'))()
selected=1;assert(ConfirmPlaceDistrict()=='native');assert(#requests==0 and not accepted)
selected=10;ConfirmPlaceDistrict();assert(accepted and #requests==0)
valid=false;assert(not accepted(plan));assert(#requests==0)
valid=true;assert(accepted(plan));assert(#requests==2)
assert(requests[1][1]=='start' and requests[1][2]==0 and requests[1][3]==8)
assert(requests[1][4].OnStart=='CanalSpan_StartRoute' and requests[1][4].Span==3 and requests[1][4].City==7)
assert(requests[2][1]=='build' and requests[2][2]==city and requests[2][4][2]==310 and requests[2][4][6]==42)
human=false;assert(ConfirmPlaceDistrict()=='native');assert(#requests==2)
human=true;multi=true;assert(ConfirmPlaceDistrict()=='native');assert(#requests==2)
multi=false;plan.ClearanceKey='20,3,-1,0,-1,-1,0';ConfirmPlaceDistrict()
assert(not accepted(plan) and not accepted(plan,'different') and #requests==2)
assert(accepted(plan,plan.ClearanceKey) and #requests==4)
assert(requests[3][4].ConfirmedClearance==plan.ClearanceKey and requests[4][1]=='build')
print('CS_START_UI_PASS',7,'native forwarding, stale route, ordered human requests, insertion mode, AI/multiplayer, clearance check and forwarding')
