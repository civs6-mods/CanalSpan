-- ToolTipHelper discovers ToolTipLoader_* inside the active host context.
-- Let the host (official, HD or another UI mod) finish defining its functions.
local context = ContextPtr and ContextPtr:GetID();
local adapters = {
    ProductionPanel = "ProductionPanel_CanalSpan",
    WorldInput = "WorldInput_CanalSpan",
};
local adapter = adapters[context];
if not adapter or CS_UIRegistered then return; end
CS_UIRegistered = true;
local installed = false;
local function install()
    if installed then return; end
    installed = true;
    Events.LoadGameViewStateDone.Remove(install);
    Events.GameCoreEventPublishComplete.Remove(install);
    include(adapter);
end
Events.LoadGameViewStateDone.Add(install);
Events.GameCoreEventPublishComplete.Add(install);
