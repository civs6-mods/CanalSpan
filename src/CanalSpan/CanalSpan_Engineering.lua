-- One persistent engineering object, multiple independent canal districts.
-- Pure gameplay Lua: no engine hooks, replacement districts or external process.
local C=CanalSpan;
local syncing=false;
local function Store(state)Game.SetProperty(C.EngineeringKey,state);end
local function Guard(callback,...)
    if syncing or GameConfiguration.IsAnyMultiplayer() then return;end
    syncing=true;local ok,err=pcall(callback,...);syncing=false;
    if not ok then print("[CanalSpan] Engineering retry pending",tostring(err));end
end
local function CityKey(city)return city:GetX()..":"..city:GetY();end
local function Permit(city,plan,enabled)
    local row=GameInfo.Buildings[C.RepairPermit(plan)];if not row then return;end
    local buildings=city:GetBuildings();
    if enabled then
        if not buildings:HasBuilding(row.Index)then
            city:GetBuildQueue():CreateIncompleteBuilding(row.Index,Map.GetPlot(city:GetX(),city:GetY()):GetIndex(),100);
        end
        -- Capture/disasters may pillage the hidden eligibility building too.
        -- It is only a permit, not another paid repair layer for the player.
        if buildings:IsPillaged(row.Index)then buildings:SetPillaged(row.Index,false);end
    elseif buildings:HasBuilding(row.Index)then buildings:RemoveBuilding(row.Index);end
end
local function FindMember(state,index,districtID)
    for _,plan in pairs(state.Groups)do for i,plot in ipairs(plan.Plots)do
        if plot==index and (districtID==nil or plan.DistrictIDs[i]==districtID)then return plan;end
    end end
end
local function Allocate(state,city)
    local key=CityKey(city);local slot=(state.Slots[key] or 0)+1;
    -- Never reuse a slot: a queued completion from an old object must not repair
    -- a different object. A normal city's workable radius contains 36 plots.
    assert(slot<=36,"Canal repair identity slots exhausted");state.Slots[key]=slot;return slot;
end
function C.RegisterEngineering(city,route)
    local state=C.EngineeringState();local existing=FindMember(state,route.Anchor);
    if existing and C.EngineeringValid(existing,city)then
        assert(#existing.Plots==#route.Plots,"Overlapping canal engineering objects");
        for i,p in ipairs(route.Plots)do assert(existing.Plots[i]==p,"Different canal route at same anchor");end
        return existing;
    end
    local ids={};for i,index in ipairs(route.Plots)do
        local p=Map.GetPlotByIndex(index);local d=p and CityManager.GetDistrictAt(p);
        assert(C.Belongs(p,city) and p:GetDistrictType()==C.Segment().Index and d and d:IsComplete(),"Incomplete engineering object");
        local other=FindMember(state,index,d:GetID());assert(not other or other.Invalid,"Canal tile already belongs to an object");
        ids[i]=d:GetID();
    end
    local id=tostring(state.NextID);state.NextID=state.NextID+1;
    local plan={ID=id,Owner=city:GetOwner(),CityID=city:GetID(),CityX=city:GetX(),CityY=city:GetY(),
        Anchor=route.Anchor,Span=#route.Plots,Direction=route.Direction,Start=route.Start,Finish=route.Finish,
        Plots={},DistrictIDs=ids,DistrictType=C.Segment().DistrictType,Slot=Allocate(state,city),Pillaged=false};
    for i,index in ipairs(route.Plots)do plan.Plots[i]=index end
    state.Groups[id]=plan;Store(state);return plan;
end
function C.ForgetEngineering(anchor)
    local state=C.EngineeringState();for _,p in pairs(state.Groups)do
        if p.Anchor==anchor and not p.Invalid then p.Invalid=true;p.Pending=nil;end
    end;Store(state);
end
local function Sync(plan,city,state)
    if not C.EngineeringValid(plan,city)then Permit(city,plan,false);return;end
    local damaged=plan.Pillaged;
    if plan.Pending~="repair"then
        for _,index in ipairs(plan.Plots)do if CityManager.GetDistrictAt(Map.GetPlotByIndex(index)):IsPillaged()then damaged=true end end
    else damaged=false;end
    -- Journal the intended final state before any native mutation. Partial API
    -- failure resumes at load/next turn without another paid repair project.
    plan.Pillaged=damaged;plan.Pending=damaged and "damage" or "repair";Store(state);
    for _,index in ipairs(plan.Plots)do
        local d=CityManager.GetDistrictAt(Map.GetPlotByIndex(index));
        if d:IsPillaged()~=damaged then d:SetPillaged(damaged);end
        assert(d:IsPillaged()==damaged,"Native canal damage state did not change");
    end
    plan.Pending=nil;Store(state);Permit(city,plan,damaged);
end
local function ScanCity(city)
    local state=C.EngineeringState();
    -- Only recorded long canals (and existing 0.4.x identities) are managed.
    -- Ordinary canals retain the game's native damage and repair behavior.
    for _,plan in pairs(state.Groups)do
        if plan.Owner==city:GetOwner() and plan.CityID==city:GetID()then Sync(plan,city,state);end
    end
end
local function ScanPlayer(owner)
    local player=Players[owner];local cities=player and player:GetCities();if not cities then return;end
    for _,city in cities:Members()do ScanCity(city);end
end
local function Reload()
    for owner=0,63 do if Players[owner]then ScanPlayer(owner);end end
end
local function DamageChanged(owner,id,cityID,x,y)
    local p=Map.GetPlot(x,y);local d=p and CityManager.GetDistrictAt(p);
    if not d or not d:IsComplete()then return;end
    local city=C.EngineeringCity({Owner=owner,CityID=cityID});if not city then return;end
    local state=C.EngineeringState();local plan=FindMember(state,p:GetIndex(),id);
    if not plan then return;end
    if not C.EngineeringValid(plan,city)then return;end
    if d:IsPillaged()then plan.Pillaged=true;plan.Pending="damage";
    else plan.Pillaged=false;plan.Pending="repair";end -- native/other-mod repair of a member is a whole-object repair too
    Store(state);Sync(plan,city,state);
end
local function ProjectCompleted(owner,cityID,projectID)
    local row=GameInfo.Projects[projectID];if not row or not row.ProjectType:match("^PROJECT_CS_REPAIR_")then return;end
    local city=C.EngineeringCity({Owner=owner,CityID=cityID});if not city then return;end
    local state=C.EngineeringState();
    for _,plan in pairs(state.Groups)do
        if plan.Owner==owner and plan.CityID==cityID and C.RepairProject(plan)==row.ProjectType then
            if not C.EngineeringValid(plan,city) or not plan.Pillaged then return;end
            plan.Pending="repair";Store(state);Sync(plan,city,state);
            print("[CanalSpan] Repaired whole canal",owner,cityID,plan.ID,plan.Span);return;
        end
    end
end
local function Removed(owner,id,cityID,x,y)
    local p=Map.GetPlot(x,y);if not p then return;end
    local state=C.EngineeringState();local plan=FindMember(state,p:GetIndex(),id);if not plan then return;end
    plan.Invalid=true;plan.TransferPending=p:GetOwner()~=owner;plan.Pending=nil;Store(state);
    local city=C.EngineeringCity(plan);if city then Permit(city,plan,false);end
end
local function Transfer(owner,cityID)
    local city=C.EngineeringCity({Owner=owner,CityID=cityID});if not city then return;end
    local state=C.EngineeringState();
    for _,plan in pairs(state.Groups)do
        if plan.Owner~=owner and (not plan.Invalid or plan.TransferPending) and plan.CityX==city:GetX() and plan.CityY==city:GetY()then
            -- Only an explicit whole-city transfer may rebind native IDs.
            local ids={};local row=C.EngineeringType(plan);local valid=row~=nil;
            for i,index in ipairs(plan.Plots)do
                local p=Map.GetPlotByIndex(index);local d=p and CityManager.GetDistrictAt(p);
                if not row or not C.Belongs(p,city) or p:GetDistrictType()~=row.Index or not d or not d:IsComplete()then valid=false;break end
                ids[i]=d:GetID();
            end
            if valid then
                -- A slot belongs to the physical city's engineering identity,
                -- across captures. It is never rebound to a different route.
                plan.Owner=owner;plan.CityID=cityID;plan.DistrictIDs=ids;plan.Invalid=nil;plan.TransferPending=nil;
            end
        end
    end
    Store(state);ScanCity(city);
end
Events.DistrictPillaged.Add(function(...)Guard(DamageChanged,...);end);
Events.CityProjectCompleted.Add(function(...)Guard(ProjectCompleted,...);end);
Events.DistrictRemovedFromMap.Add(function(...)Guard(Removed,...);end);
Events.CityTransfered.Add(function(...)Guard(Transfer,...);end);
Events.PlayerTurnActivated.Add(function(...)Guard(ScanPlayer,...);end);
Events.LoadGameViewStateDone.Add(function()Guard(Reload);end);
print("[CanalSpan] 0.6.0 whole-canal engineering loaded");
