include("CanalSpan_Common");
local C=CanalSpan;
local busy=false;

local function Save(city,key,plan)
    local records=C.Records(city);records[key]=plan;city:SetProperty(C.Key,records);
end
-- Incomplete internal districts supply native 3D worksite art for every tile.
-- They never enter the production queue and do not enable canal navigation.
local function Worksites(city,key,plan)
    local row=assert(C.Worksite(),"Missing canal worksite data");
    plan.Worksites=plan.Worksites or {};
    for i=2,#plan.Plots do
        local index=plan.Plots[i];local p=Map.GetPlotByIndex(index);
        if C.OwnWorksite(city,plan,index) then
            plan.Worksites[tostring(index)].ID=CityManager.GetDistrictAt(p):GetID();Save(city,key,plan);
        elseif C.Clear(p,city) then
            plan.Worksites[tostring(index)]={};Save(city,key,plan);
            city:GetBuildQueue():CreateIncompleteDistrict(row.Index,index,0);
            assert(C.OwnWorksite(city,plan,index),"Canal worksite creation failed");
            plan.Worksites[tostring(index)].ID=CityManager.GetDistrictAt(p):GetID();Save(city,key,plan);
        end
    end
end
local function RemoveWorksite(city,plan,index)
    if C.OwnWorksite(city,plan,index)then
        CityManager.DestroyDistrict(CityManager.GetDistrictAt(Map.GetPlotByIndex(index)));
        assert(Map.GetPlotByIndex(index):GetDistrictType()==-1,"Canal worksite removal failed");
    end
end
-- This runs only inside the confirmed start operation. Do not call builder
-- harvest commands: district placement does not pay chop or harvest yields.
local function ClearSite(city,s)
    local p=Map.GetPlotByIndex(s.Index);
    if s.Improvement~=-1 then ImprovementBuilder.SetImprovementType(p,-1,city:GetOwner());end
    if s.Resource~=-1 then
        assert(p:GetImprovementType()==-1 and p:GetResourceType()==s.Resource
            and p:GetResourceCount()==s.Count,"Resource changed");
        ResourceBuilder.SetResourceType(p,-1);
    end
    if s.Feature~=-1 then
        assert(p:GetImprovementType()==-1 and p:GetResourceType()==-1 and p:GetFeatureType()==s.Feature,"Feature changed");
        TerrainBuilder.SetFeatureType(p,-1);
    end
    assert(C.Clear(p,city),"Canal site clearance failed");
end

-- Only undo the recorded changes of an unsuccessful start. Refuse to replace
-- a different district, resource, improvement, or a new owner's property.
local function RestoreSite(city,s)
    local p=Map.GetPlotByIndex(s.Index);
    assert(C.Belongs(p,city) and p:GetDistrictType()==-1 and p:GetWonderType()==-1,"Site occupied");
    if s.Feature~=-1 then
        if p:GetFeatureType()==-1 then TerrainBuilder.SetFeatureType(p,s.Feature);end
        assert(p:GetFeatureType()==s.Feature,"Feature restore failed");
    end
    if s.Resource~=-1 then
        if p:GetResourceType()==-1 then ResourceBuilder.SetResourceType(p,s.Resource,s.Count);end
        assert(p:GetResourceType()==s.Resource and p:GetResourceCount()==s.Count,"Resource restore failed");
    end
    if s.Improvement~=-1 then
        if p:GetImprovementType()==-1 then
            ImprovementBuilder.SetImprovementType(p,s.Improvement,s.Owner);
            if s.Pillaged and p:GetImprovementType()==s.Improvement then ImprovementBuilder.SetImprovementPillaged(p,true);end
        end
        assert(p:GetImprovementType()==s.Improvement and p:IsImprovementPillaged()==s.Pillaged,"Improvement restore failed");
    end
end
local function UndoStart(city,key,plan)
    local undo=plan.Restore;
    assert(city:GetOwner()==undo.Owner,"Canal city changed hands");
    for i=#plan.Plots,2,-1 do RemoveWorksite(city,plan,plan.Plots[i]);end
    if undo.RootID and C.HasWorksite(city,plan) then
        local root=CityManager.GetDistrictAt(Map.GetPlotByIndex(plan.Anchor));
        if root and root:GetID()==undo.RootID then
            CityManager.DestroyDistrict(root);
            assert(not C.HasWorksite(city,plan),"Canal root removal failed");
        end
    end
    for i=#undo.Tiles,1,-1 do
        RestoreSite(city,undo.Tiles[i]);undo.Tiles[i]=nil;Save(city,key,plan);
    end
    Save(city,key,nil);
end
local function Block(city,key,plan,conversion)
    local player=Players[city:GetOwner()];
    if not plan.Blocked and player:IsHuman() and NotificationManager then
        local plot=Map.GetPlotByIndex(plan.Anchor);
        pcall(NotificationManager.SendNotification,city:GetOwner(),NotificationTypes.USER_DEFINED_1,
            Locale.Lookup(conversion and "LOC_CS_RECOVERY_TITLE" or "LOC_CS_BLOCKED_TITLE"),
            Locale.Lookup(conversion and "LOC_CS_RECOVERY_BODY" or "LOC_CS_BLOCKED_BODY"),plot:GetX(),plot:GetY());
    end
    plan.Blocked=true;Save(city,key,plan);
end

-- Persist attempts BEFORE calling the engine: creation can mutate a plot and
-- still throw. Roll back only our attempted canal tiles, never other contents.
local function Recover(city,key,plan)
    local journal=plan.Conversion;if not journal then return true;end
    local row=C.EngineeringType(journal);if not row then return false;end
    C.ForgetEngineering(plan.Anchor);
    for _,index in ipairs(plan.Plots)do
        if journal.Attempted[tostring(index)] then
            local plot=Map.GetPlotByIndex(index);
            if not C.Belongs(plot,city) then return false;end
            if plot:GetDistrictType()==row.Index then
                CityManager.DestroyDistrict(CityManager.GetDistrictAt(plot));
            end
            if plot:GetDistrictType()~=-1 then return false;end
            journal.Attempted[tostring(index)]=nil;Save(city,key,plan);
        end
    end
    local anchor=Map.GetPlotByIndex(plan.Anchor);local row=C.Type(plan.Span,plan.Direction);
    if not C.Belongs(anchor,city) then return false;end
    if anchor:GetDistrictType()==-1 and journal.RootRemoved then
        if not C.Clear(anchor,city) then return false;end
        city:GetBuildQueue():CreateIncompleteDistrict(row.Index,plan.Anchor,100);
    end
    local root=CityManager.GetDistrictAt(anchor);
    if anchor:GetDistrictType()~=row.Index or not root or not root:IsComplete() then return false;end
    plan.Conversion=nil;Save(city,key,plan);return true;
end

local function Convert(city,key,plan)
    local row=assert(C.Segment(),"Missing completed long-canal data");
    local journal={Attempted={},RootRemoved=false,DistrictType=row.DistrictType};plan.Conversion=journal;Save(city,key,plan);
    -- Keep the fully paid worksite until the other segments have been created.
    -- Event callbacks are guarded; the journal also survives save/load.
    local function Create(index)
        journal.Attempted[tostring(index)]=true;Save(city,key,plan);
        city:GetBuildQueue():CreateIncompleteDistrict(row.Index,index,100);
        local plot=Map.GetPlotByIndex(index);local district=CityManager.GetDistrictAt(plot);
        assert(C.Belongs(plot,city) and plot:GetDistrictType()==row.Index
            and district and district:IsComplete(),"Long canal creation failed");
    end
    for i=2,#plan.Plots do RemoveWorksite(city,plan,plan.Plots[i]);Create(plan.Plots[i]);end
    journal.RootRemoved=true;Save(city,key,plan);
    local anchor=Map.GetPlotByIndex(plan.Anchor);
    CityManager.DestroyDistrict(CityManager.GetDistrictAt(anchor));
    assert(anchor:GetDistrictType()==-1,"Canal worksite removal failed");
    Create(plan.Anchor);
    C.RegisterEngineering(city,plan);
    Save(city,key,nil);
    print("[CanalSpan] Completed independent long canal",city:GetOwner(),city:GetID(),plan.Span,key);
end

local function Process(city,anchor,n,d)
    local key=tostring(anchor:GetIndex());local plan=C.Records(city)[key];
    if plan and plan.Restore then UndoStart(city,key,plan);return;end
    if plan and plan.Conversion then
        if not Recover(city,key,plan) then Block(city,key,plan,true);return;end
    end
    local row=C.Type(n,d);
    if not row or not C.Belongs(anchor,city) or anchor:GetDistrictType()~=row.Index then return;end
    if not plan then
        plan=C.CanPlan(city) and C.Find(city,anchor,n,d,true) or nil;
        if not plan then
            local district=CityManager.GetDistrictAt(anchor);
            if district then CityManager.DestroyDistrict(district);end
            print("[CanalSpan] Rejected invalid extension",city:GetOwner(),city:GetID(),key);return;
        end
        Save(city,key,plan);
    end
    Worksites(city,key,plan);
    local root=CityManager.GetDistrictAt(anchor);
    if not root or not root:IsComplete() then return;end
    if not C.SameRoute(C.Find(city,anchor,n,d,true),plan) then
        Block(city,key,plan,false);return;
    end
    Convert(city,key,plan);
end

local function Run(city,anchor,n,d)
    if busy or GameConfiguration.IsAnyMultiplayer() then return;end
    busy=true;
    local ok,err=pcall(Process,city,anchor,n,d);
    if not ok then
        print("[CanalSpan] ERROR",tostring(err));
        local key=tostring(anchor:GetIndex());local plan=C.Records(city)[key];
        if plan and plan.Conversion then
            local restored,reason=pcall(Recover,city,key,plan);
            if not restored then print("[CanalSpan] Recovery pending",tostring(reason));end
            Block(city,key,plan,true);
        end
    end
    busy=false;
end
local function Changed(owner,id,cityID,x,y,districtType)
    if busy then return;end
    local n,d=C.Decode(districtType);if not n then return;end
    local player=Players[owner];local city=player and player:GetCities():FindID(cityID);
    local anchor=Map.GetPlot(x,y);
    if city and anchor and anchor:GetDistrictType()==districtType then Run(city,anchor,n,d);end
end
local function Retry(owner)
    if busy or GameConfiguration.IsAnyMultiplayer() then return;end
    local player=Players[owner];local cities=player and player:GetCities();if not cities then return;end
    for _,city in cities:Members()do
        local pending={};
        for _,plan in pairs(C.Records(city))do pending[#pending+1]=plan;end
        for _,plan in ipairs(pending)do
            local anchor=Map.GetPlotByIndex(plan.Anchor);
            if anchor and (plan.Restore or plan.Conversion or C.HasWorksite(city,plan)) then
                Run(city,anchor,plan.Span,plan.Direction);
            elseif plan.Worksites then
                -- A removed/replaced root must not leave invisible reservations.
                -- Only our recorded internal districts are removed.
                busy=true;local ok=pcall(function()
                    for i=2,#plan.Plots do RemoveWorksite(city,plan,plan.Plots[i]);end
                    Save(city,tostring(plan.Anchor),nil);
                end);busy=false;
                if not ok then print("[CanalSpan] Worksite cleanup pending",plan.Anchor);end
            end
        end
    end
end
-- Require every tile of a destructive start to have its actual worksite
-- before committing. On failure a saved undo record can only restore land.
local function StartWithClearance(city,key,plan,row)
    local changes=plan.Clearance;
    plan.Clearance=nil;plan.ClearanceKey=nil;
    local undo={Owner=city:GetOwner(),Tiles={}};plan.Restore=undo;
    local anchor=Map.GetPlotByIndex(plan.Anchor);
    local ok,err=pcall(function()
        for _,s in ipairs(changes)do
            -- Another mod's removal callback can change a later tile.
            assert(C.StillMatches(city,s,row.Index),"Canal site changed");
            undo.Tiles[#undo.Tiles+1]=s;Save(city,key,plan);
            ClearSite(city,s);
        end
        assert(C.Clear(anchor,city) and C.SameRoute(plan,C.Find(city,anchor,plan.Span,plan.Direction,true)),
            "Canal route changed during clearance");
        undo.RootAttempted=true;
        city:GetBuildQueue():CreateIncompleteDistrict(row.Index,plan.Anchor,0);
        assert(C.HasWorksite(city,plan),"Canal root creation failed");
        undo.RootID=CityManager.GetDistrictAt(Map.GetPlotByIndex(plan.Anchor)):GetID();
        Worksites(city,key,plan);
        for i=2,#plan.Plots do
            assert(C.OwnWorksite(city,plan,plan.Plots[i]),"Canal segment creation failed");
        end
        plan.Restore=nil;Save(city,key,plan);
    end);
    if ok then return;end
    print("[CanalSpan] Rolling back canal start",tostring(err));
    -- A native method can place a district before throwing.
    plan.Restore=undo;
    if not undo.RootID and undo.RootAttempted and C.HasWorksite(city,plan) then
        local root=CityManager.GetDistrictAt(Map.GetPlotByIndex(plan.Anchor));
        if root then undo.RootID=root:GetID();end
    end
    -- Freeze partial helper identities too, so a delayed retry cannot remove
    -- a replacement with the same type but a different district ID.
    for i=2,#plan.Plots do
        local index=plan.Plots[i];
        if C.OwnWorksite(city,plan,index) then
            plan.Worksites[tostring(index)].ID=CityManager.GetDistrictAt(Map.GetPlotByIndex(index)):GetID();
        elseif plan.Worksites then plan.Worksites[tostring(index)]=nil;end
    end
    Save(city,key,plan);UndoStart(city,key,plan);
end
-- New native starts are disabled in SQL. Only an explicit human UI request
-- may place a zero-progress root; the following BUILD operation uses the
-- ordinary production queue (including its insertion mode and full cost).
local function StartRoute(owner,args)
    if busy or GameConfiguration.IsAnyMultiplayer() or type(args)~="table" then return;end
    local player=Players[owner];
    if not player or not player:IsHuman() or not player:IsTurnActive() then return;end
    if type(args.City)~="number" or type(args.Anchor)~="number" or args.Anchor%1~=0 then return;end
    local cities=player:GetCities();local city=cities and cities:FindID(args.City);
    local anchor=Map.GetPlotByIndex(args.Anchor);
    local plan=C.Find(city,anchor,args.Span,args.Direction,false);if not plan then return;end
    if plan.ClearanceKey~=args.ConfirmedClearance then return;end
    local key=tostring(plan.Anchor);local row=C.Type(plan.Span,plan.Direction);
    busy=true;
    if plan.Clearance then
        local ok,err=pcall(StartWithClearance,city,key,plan,row);
        busy=false;
        if not ok then print("[CanalSpan] Land restoration pending",tostring(err));end
        return;
    end
    local ok,err=pcall(function()Save(city,key,plan);city:GetBuildQueue():CreateIncompleteDistrict(row.Index,plan.Anchor,0);end);
    busy=false;
    -- The native API can return false after successfully placing the district.
    -- Check the actual object; never treat the return value as a transaction.
    if not C.HasWorksite(city,plan) then Save(city,key,nil);return;end
    if not ok then print("[CanalSpan] Start needs recovery",tostring(err));end
    Run(city,anchor,plan.Span,plan.Direction);
end
GameEvents.CanalSpan_StartRoute.Add(StartRoute);
Events.DistrictAddedToMap.Add(Changed);
Events.DistrictBuildProgressChanged.Add(Changed);
Events.PlayerTurnActivated.Add(Retry);
Events.LoadGameViewStateDone.Add(function()for owner=0,63 do if Players[owner]then Retry(owner);end end end);
include("CanalSpan_Engineering");
print("[CanalSpan] 0.6.2 independent long-canal construction loaded");
