include("InstanceManager");
include("CanalSpan_Common");
local C=CanalSpan;
local rows=InstanceManager:new("CanalOption","Button",Controls.Options);
local session;
local axes={[0]="LOC_CS_AXIS_NE_SW",[1]="LOC_CS_AXIS_E_W",[2]="LOC_CS_AXIS_NW_SE"};
local bearings={[0]="NE",[1]="E",[2]="SE",[3]="SW",[4]="W",[5]="NW"};
local function showEnds(plan)
    for i,id in ipairs({"EndA","EndB"})do
        local index=plan and (i==1 and plan.Start or plan.Finish);local plot=index and Map.GetPlotByIndex(index);
        Controls[id]:SetHide(plot==nil);
        if plot then local x,y,z=UI.GridToWorld(plot:GetX(),plot:GetY());Controls[id]:SetWorldPositionVal(x,y,z+12);end
    end
end
local function endpoint(index,direction)
    local plot=Map.GetPlotByIndex(index);
    if plot:IsCity() then local city=CityManager.GetCityAt(plot:GetX(),plot:GetY());if city then return Locale.Lookup(city:GetName());end end
    if plot:GetDistrictType()==C.Native().Index then return Locale.Lookup("LOC_CS_EXISTING_CANAL");end
    return Locale.Lookup("LOC_CS_WATER_"..bearings[direction]);
end
local function hide()
    if session then UIManager:PopModal(ContextPtr);end
    session=nil;Controls.PickerRoot:SetHide(true);showEnds(nil);
    -- Endpoint previews also appear during map placement outside this modal.
    -- Keep their context available, with the full-screen input blocker hidden.
    ContextPtr:SetHide(false);
end
local function routeLabel(plan)
    if plan.Native then return Locale.Lookup("LOC_CS_NATIVE_ROUTE");end
    return Locale.Lookup("LOC_CS_ROUTE_AXIS",Locale.Lookup(axes[plan.Direction%3]),plan.Span);
end
local function layout()
    local height=math.min(196,math.max(60,Controls.Options:GetSizeY()));
    Controls.OptionsScroll:SetSizeY(height);
    local y=87+height+18;
    Controls.Connection:SetOffsetY(y);y=y+Controls.Connection:GetSizeY()+12;
    Controls.Cost:SetOffsetY(y);y=y+Controls.Cost:GetSizeY()+6;
    Controls.Turns:SetOffsetY(y);y=y+Controls.Turns:GetSizeY()+10;
    Controls.Feedback:SetOffsetY(y);
    if Controls.Feedback:GetText()~="" then y=y+Controls.Feedback:GetSizeY()+10;end
    Controls.Panel:SetSizeY(y+104);
    Controls.Panel:ReprocessAnchoring();
end
local function clearanceText(plan)
    if not plan.Clearance then return plan.Warning or "";end
    local lines={Locale.Lookup("LOC_CS_CLEAR_PROMPT")};
    for _,change in ipairs(plan.Clearance)do
        local names={};
        if change.Feature~=-1 then names[#names+1]=Locale.Lookup(GameInfo.Features[change.Feature].Name);end
        if change.Resource~=-1 then names[#names+1]=Locale.Lookup(GameInfo.Resources[change.Resource].Name);end
        if change.Improvement~=-1 then names[#names+1]=Locale.Lookup(GameInfo.Improvements[change.Improvement].Name);end
        lines[#lines+1]=Locale.Lookup("LOC_CS_CLEAR_TILE",change.Tile,table.concat(names," / "));
    end
    return table.concat(lines,"[NEWLINE]");
end
local function renderInfo(plan)
    if not session then return;end
    if plan.Native then Controls.Connection:SetText(Locale.Lookup("LOC_CS_NATIVE_CONNECTION"));
    else Controls.Connection:SetText("A  "..endpoint(plan.Start,(plan.Direction+3)%6).."[NEWLINE]B  "..endpoint(plan.Finish,plan.Direction));end
    Controls.Cost:SetText(Locale.Lookup("LOC_CS_TOTAL_COST",plan.Span,C.PreviewCost(session.city,plan.Span)));
    local ok,turns=pcall(function()return C.PreviewTurns(session.city,plan.Span);end);
    Controls.Turns:SetText(Locale.Lookup(ok and type(turns)=="number" and turns>0 and turns<9999 and "LOC_CS_TURNS" or "LOC_CS_TURNS_UNKNOWN",turns or 0));
    Controls.Feedback:SetText(clearanceText(plan));
    Controls.Build:SetText(Locale.Lookup(plan.Clearance and "LOC_CS_CLEAR_BUILD" or "LOC_CS_BUILD"));
    Controls.Hint:SetText(Locale.Lookup(session.selected and "LOC_CS_SELECTED" or "LOC_CS_SELECT_HELP"));
    Controls.Build:SetDisabled(session.selected==nil);
    layout();
    showEnds(plan);session.preview(plan);
end
local function preview(index)
    if not session or session.selected then return;end
    session.hover=index;renderInfo(session.choices[index]);
end
function SelectRoute(index)
    if not session or not session.choices[index] then return;end
    session.selected=index;session.hover=index;
    for i,row in ipairs(session.rows)do
        row.Button:SetSelected(i==index);
        local plan=session.choices[i];
        row.Button:SetText((i==index and "[ICON_Checkmark] " or "")..routeLabel(plan).."[NEWLINE]"..Locale.Lookup("LOC_CS_OPTION_COST",C.PreviewCost(session.city,plan.Span)));
    end
    renderInfo(session.choices[index]);
end
function BuildRoute()
    if not session or not session.selected then return;end
    local current=session;local plan=current.choices[current.selected];
    local ok,reason=current.accept(plan,plan.ClearanceKey);
    if ok then hide();else
        Controls.Feedback:SetText(reason or Locale.Lookup("LOC_CS_ROUTE_CHANGED"));
        current.selected=nil;Controls.Build:SetDisabled(true);
        layout();UI.PlaySound("Play_UI_Error");
    end
end
function BackToPlacement()
    if not session then return;end
    local callback=session.cancel;hide();callback();
end
local function exit()
    if not session then return;end
    local callback=session.exit;hide();callback();
end
local function open(city,choices,onPreview,onAccept,onCancel,onExit)
    hide();rows:ResetInstances();
    session={city=city,choices=choices,preview=onPreview,accept=onAccept,cancel=onCancel,exit=onExit,rows={},hover=1};
    for index,plan in ipairs(choices)do
        local row=rows:GetInstance();session.rows[index]=row;
        row.Button:SetText(routeLabel(plan).."[NEWLINE]"..Locale.Lookup("LOC_CS_OPTION_COST",C.PreviewCost(city,plan.Span)));
        row.Button:SetSelected(false);
        row.Button:RegisterCallback(Mouse.eMouseEnter,function()preview(index);end);
        row.Button:RegisterCallback(Mouse.eLClick,function()SelectRoute(index);end);
    end
    Controls.Options:CalculateSize();Controls.Options:ReprocessAnchoring();Controls.OptionsScroll:CalculateInternalSize();
    Controls.PickerRoot:SetHide(false);UIManager:PushModal(ContextPtr);
    if #choices==1 then SelectRoute(1);else renderInfo(choices[1]);end
end
Controls.Build:RegisterCallback(Mouse.eLClick,BuildRoute);
Controls.Back:RegisterCallback(Mouse.eLClick,BackToPlacement);
Controls.Close:RegisterCallback(Mouse.eLClick,exit);
ContextPtr:SetInputHandler(function(message,key)
    if not session then return false;end
    if message==MouseEvents.RButtonUp then BackToPlacement();
    elseif message==KeyEvents.KeyUp then
        if key==Keys.VK_ESCAPE then BackToPlacement();
        elseif key==Keys.VK_RETURN then BuildRoute();
        elseif key==Keys.VK_UP then SelectRoute(((session.selected or session.hover)-2)%#session.choices+1);
        elseif key==Keys.VK_DOWN then SelectRoute((session.selected or session.hover)%#session.choices+1);end
    end
    return true;
end);
local function modeChanged(old,new)if old==InterfaceModeTypes.DISTRICT_PLACEMENT and new~=old then hide();end end
local function cityChanged()
    if session then local city=UI.GetHeadSelectedCity();if not city or city:GetOwner()~=session.city:GetOwner() or city:GetID()~=session.city:GetID() then hide();end end
end
LuaEvents.CanalSpan_OpenPlacementPicker.Add(open);
LuaEvents.CanalSpan_ShowPlacementEnds.Add(showEnds);
LuaEvents.CanalSpan_HidePlacementPicker.Add(hide);
Events.InterfaceModeChanged.Add(modeChanged);Events.CitySelectionChanged.Add(cityChanged);
ContextPtr:SetShutdown(function()
    hide();LuaEvents.CanalSpan_OpenPlacementPicker.Remove(open);
    LuaEvents.CanalSpan_ShowPlacementEnds.Remove(showEnds);LuaEvents.CanalSpan_HidePlacementPicker.Remove(hide);
    Events.InterfaceModeChanged.Remove(modeChanged);Events.CitySelectionChanged.Remove(cityChanged);
end);
hide();print("[CanalSpan] 0.4.1 placement picker loaded");
