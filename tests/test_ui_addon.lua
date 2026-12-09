-- Real CanalSpan and installed BridgeSpan v53 adapters, with engine/UI contracts mocked.
local canal='src/CanalSpan/'
local bridge=assert(arg[1], 'Pass the BridgeSpan v53 mod directory as the first argument')
local function event()
 local handlers={}
 return {
  Add=function(f)handlers[#handlers+1]=f end,
  Remove=function(f)for i=#handlers,1,-1 do if handlers[i]==f then table.remove(handlers,i)end end end,
  Fire=function(...)local snapshot={table.unpack(handlers)};for _,f in ipairs(snapshot)do f(...)end end,
  Count=function()return #handlers end,
 }
end
local function setup(context)
 local env=setmetatable({}, {__index=_G})
 env._G=env
 env.Events=setmetatable({}, {__index=function(t,k)local e=event();rawset(t,k,e);return e end})
 env.ContextPtr={GetID=function()return context end}
 env.GameConfiguration={IsAnyMultiplayer=function()return false end}
 env.Locale={Lookup=function(k)return k end}
 env.CityCommandResults={FAILURE_REASONS=1}
 env.YieldTypes={GOLD=1,FAITH=2};env.CityCommandTypes={PARAM_YIELD_TYPE=1}
 env.CityOperationTypes={PARAM_DISTRICT_TYPE=2,PARAM_X=3,PARAM_Y=4,BUILD=5}
 env.InterfaceModeTypes={DISTRICT_PLACEMENT=7};env.CursorTypes={RANGE_ATTACK=1}
 env.UILens=setmetatable({}, {__index=function()return function()return 1 end end})
 env.UIManager={SetUICursor=function()end};env.PopupDialogInGame={new=function()end}
 env.LuaEvents=setmetatable({}, {__index=function()return function()end end})
 env.GameInfo={Districts={DISTRICT_CANAL={Index=1,Hash=1,DistrictType='DISTRICT_CANAL'}}}
 env.GameInfo.Districts[1]=env.GameInfo.Districts.DISTRICT_CANAL
 env.GameInfo.Districts[10]={Index=10,Hash=10,DistrictType='DISTRICT_CS_LONG_CANAL',Name='long'}
 local queue={CanProduce=function()return false,{[1]={'LOC_DISTRICT_ZONE_NO_SUITABLE_LOCATION'}}end,
  HasBeenPlaced=function(_,hash)return hash==3 end,GetDistrictCost=function()return 162 end,GetTurnsLeft=function()return 12 end}
 env.city={GetOwner=function()return 0 end,GetID=function()return 1 end,
  GetBuildQueue=function()return queue end,
  GetDistricts=function()return {Members=function()return function()end end}end}
 env.canalVisits=0;env.bridgeVisits=0;env.selected=99
 env.CanalSpan={
  CanPlan=function()return true end,PreviewCost=function()return 162 end,PreviewTurns=function()return 24 end,Ready=function()return true end,Entry=function()return env.GameInfo.Districts[10]end,
  Visit=function()env.canalVisits=env.canalVisits+1;return true end,
  Decode=function(name)return type(name)=='string' and name:match('^DISTRICT_CS_CANAL_') end,
  Native=function()return env.GameInfo.Districts.DISTRICT_CANAL end,
 }
 env.BridgeSpanDistrict={
  Length=function(value)
   if value==5 or value=='DISTRICT_BS_BRIDGE_1' then return 1 end
   if value=='DISTRICT_BS_BRIDGE_2_D0' then return 2,0 end
  end,
  HasEmbarkTechnology=function()return true end,
  VisitPlacements=function()env.bridgeVisits=env.bridgeVisits+1;return true end,
  IsBridgeDistrict=function(row)return row and row.DistrictType:match('^DISTRICT_BS_')end,
 }
 env.UI={GetInterfaceModeParameter=function(key)return key==2 and env.selected or 0 end,
  GetHeadSelectedCity=function()return env.city end,GetInterfaceMode=function()return 7 end,
  GetCursorPlotID=function()return 0 end,PlaySound=function()end}
 env.Map={IsPlot=function()return true end,GetPlotByIndex=function()return {GetX=function()return 0 end,GetY=function()return 0 end}end}
 env.CityManager={CanStartOperation=function()return false,{}end}
 env.CityOperationResults={SUCCESS_CONDITIONS=1,FAILURE_REASONS=2}
 env.imports={}
 env.include=function(name)
  env.imports[name]=(env.imports[name] or 0)+1
  if name=='BridgeSpan_DistrictCommon' or name=='CanalSpan_Common' then return end
  local path=(name:match('BridgeSpan') and bridge or canal)..name..'.lua'
  assert(loadfile(path,'t',env))()
 end
 env.print=function()end
 return env
end
local function installHost(env,kind)
 local function native(...)return 'host',select('#',...),... end
 env.OnInputHandler=native;env.OnMouseSelectionMove=native
 env.SetInsertModeParams=function()end;env.ExitPlacementMode=function()end
 env.RealizePlotArtForDistrictPlacement=native;env.RealizeCurrentPlaceDistrictOrWonderPlot=native;env.ConfirmPlaceDistrict=native
 local rows={
  {Type='DISTRICT_CANAL',Hash=1,Disabled=true,Enable=false,ReasonTT='site',ToolTip='',BasicTT=''},
  {Type='DISTRICT_CS_CANAL_2_D0',Hash=2,Enable=true},
  {Type='DISTRICT_CS_CANAL_3_D0',Hash=3,Enable=true},
  {Type='DISTRICT_BS_BRIDGE_1',Hash=5,Disabled=false,Enable=true},
  {Type='DISTRICT_BS_BRIDGE_2_D0',Hash=6,Enable=true},
  {Type='DISTRICT_BS_SUPPORT_2',Hash=7,Enable=true},
  {Type='DISTRICT_CAMPUS',Hash=8,Enable=true},
 }
 env.raw={City=env.city,Extra={keep=true}}
 env.raw[kind=='concise' and 'Districts' or 'DistrictItems']=rows
 local function read(...)return env.raw,... end
 if kind=='concise' then env.GetPanelData=read
 elseif kind=='helper' then env.GetDataHelper=read;env.GetData=function(...)return env.GetDataHelper(...)end
 elseif kind=='view' then env.View=read
 else env.GetData=read end
 return rows
end
local cases=0
for _,context in ipairs({'WorldInput','ProductionPanel'})do
 for _,kind in ipairs(context=='WorldInput' and {'native'} or {'native','concise','helper'})do
  for _,order in ipairs({'canal-first','bridge-first','canal-only'})do
   for _,firstEvent in ipairs({'LoadGameViewStateDone','GameCoreEventPublishComplete'})do
    local env=setup(context)
    local loaders=order=='canal-first' and {'ToolTipLoader_CanalSpanUI','ToolTipLoader_BridgeSpanUI'}
     or order=='bridge-first' and {'ToolTipLoader_BridgeSpanUI','ToolTipLoader_CanalSpanUI'}
     or {'ToolTipLoader_CanalSpanUI'}
    for _,name in ipairs(loaders)do env.include(name)end
    assert(not env.CS_ProductionInstalled and not env.CS_WorldInputInstalled,'wait for host initialization')
    local rows=installHost(env,kind)
    local input,drag=env.OnInputHandler,env.OnMouseSelectionMove
    env.Events[firstEvent].Fire()
    local wrapped=context=='WorldInput' and env.ConfirmPlaceDistrict or (env.GetData or env.GetPanelData)
    assert(env.CS_ProductionInstalled or env.CS_WorldInputInstalled)
    for _,name in ipairs(loaders)do env.include(name)end
    env.Events.LoadGameViewStateDone.Fire();env.Events.GameCoreEventPublishComplete.Fire()
    assert(wrapped==(context=='WorldInput' and env.ConfirmPlaceDistrict or (env.GetData or env.GetPanelData)))
    assert(env.Events.LoadGameViewStateDone.Count()==0 and env.Events.GameCoreEventPublishComplete.Count()==0)
    assert(env.OnInputHandler==input and env.OnMouseSelectionMove==drag,'native dragging must remain intact')
    if context=='ProductionPanel' then
     local read=env.GetData or env.GetPanelData
     local data,a,b,c=read('first',nil,'last')
     local visible=data[kind=='concise' and 'Districts' or 'DistrictItems']
     assert(a=='first' and b==nil and c=='last')
     assert(#visible==(order=='canal-only' and 7 or 5))
     assert(visible[1].Type=='DISTRICT_CANAL' and visible[2].Hash==3 and visible[3].Hash==5)
     assert(visible[1]==rows[1] and visible[1].Disabled and not visible[1].Enable)
     assert(visible[#visible].Type=='DISTRICT_CS_LONG_CANAL')
     assert(#rows==7 and rows[1].Disabled and not rows[1].Enable and data.Extra==env.raw.Extra)
    else
     for _,name in ipairs({'RealizePlotArtForDistrictPlacement','RealizeCurrentPlaceDistrictOrWonderPlot','ConfirmPlaceDistrict'})do
      local result,n,a,b,c=env[name]('a',nil,'c')
      assert(result=='host' and n==3 and a=='a' and b==nil and c=='c')
     end
     env.selected=1;env.RealizePlotArtForDistrictPlacement();assert(env.canalVisits==0,'native canal remains native')
     env.selected=10;env.RealizePlotArtForDistrictPlacement();assert(env.canalVisits==1)
     env.selected=5;env.RealizePlotArtForDistrictPlacement()
     assert(env.bridgeVisits==(order=='canal-only' and 0 or 1),'bridge placement survives canal attachment')
     assert(env.canalVisits==1,'canal must ignore bridges')
    end
    cases=cases+1
   end
  end
 end
end
-- Hosts with a private provider can still expose the stock renderer.
local fallback=setup('ProductionPanel');local rows=installHost(fallback,'view')
fallback.View=function(data,...)return data,... end
fallback.include('ToolTipLoader_CanalSpanUI');fallback.Events.GameCoreEventPublishComplete.Fire()
local projected,extra=fallback.View(fallback.raw,'renderer')
assert(#projected.DistrictItems==7 and #rows==7 and extra=='renderer')
-- A UI reload gets fresh globals and can attach through publish-complete without a load event.
local reload=setup('ProductionPanel');installHost(reload,'concise')
reload.include('ToolTipLoader_CanalSpanUI');reload.Events.GameCoreEventPublishComplete.Fire()
assert(reload.CS_ProductionInstalled and #reload.GetPanelData().Districts==7)
-- Unrelated contexts and unsupported hosts must not be commandeered.
local other=setup('UnitPanel');other.include('ToolTipLoader_CanalSpanUI');assert(not other.CS_UIRegistered)
local missing=setup('WorldInput');missing.include('ToolTipLoader_CanalSpanUI');missing.Events.LoadGameViewStateDone.Fire()
assert(not missing.CS_WorldInputInstalled and not missing.ConfirmPlaceDistrict)
print('CS_UI_ADDON_PASS: '..cases..' bridge-order/provider/event combinations; native input, both placements, duplicate install, reload and fallback')
