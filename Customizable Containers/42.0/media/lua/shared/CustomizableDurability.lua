local function CCGetPlayerWornItems(player)
	player = player or getPlayer()
	if not player then
		return nil, nil
	end

	return player, player:getWornItems()
end

local function CCIsClothingOptionEnabled(optionName)
	return SandboxVars
		and SandboxVars.CustomizableClothing
		and SandboxVars.CustomizableClothing[optionName] == true
end

function ItemDurabilityVar(player)
	if not CCIsClothingOptionEnabled("Durability") then
		return
	end

	local player, wornItems = CCGetPlayerWornItems(player)
	if not wornItems then
		return
	end

	local changed = false
	for i = 0, wornItems:size() - 1 do
		local wornItemEntry = wornItems:get(i)
		local wornItem = wornItemEntry and wornItemEntry:getItem() or nil

		if wornItem and wornItem:IsClothing() then
			local maximumCondition = wornItem:getConditionMax()
			if wornItem:getCondition() ~= maximumCondition then
				wornItem:setCondition(maximumCondition)
				wornItem:syncItemFields()
				changed = true
			end
		end
	end

	if changed then
		player:resetModel()
	end
end

function ItemDegradationVar(player)
	local removeHoles = CCIsClothingOptionEnabled("Holes")
	local removeBlood = CCIsClothingOptionEnabled("Blood")
	local removeDirt = CCIsClothingOptionEnabled("Dirt")
	local removeWetness = CCIsClothingOptionEnabled("Wetness")

	if not removeHoles and not removeBlood and not removeDirt and not removeWetness then
		return
	end

	local player, wornItems = CCGetPlayerWornItems(player)
	if not wornItems then
		return
	end

	local changed = false
	for i = 0, wornItems:size() - 1 do
		local wornItemEntry = wornItems:get(i)
		local wornItem = wornItemEntry and wornItemEntry:getItem() or nil

		if wornItem and wornItem:IsClothing() then
			local itemChanged = false
			if removeBlood or removeDirt then
				local clothingParts = BloodClothingType.getCoveredParts(wornItem:getBloodClothingType())
				if clothingParts then
					for partIndex = 0, clothingParts:size() - 1 do
						local part = clothingParts:get(partIndex)
						if part and removeBlood and wornItem:getBlood(part) ~= 0 then
							wornItem:setBlood(part, 0)
							itemChanged = true
						end
						if part and removeDirt and wornItem:getDirt(part) ~= 0 then
							wornItem:setDirt(part, 0)
							itemChanged = true
						end
					end
				end
			end

			if removeHoles then
				local visual = wornItem:getVisual()
				if visual then
					for bodyPartIndex = 0, BloodBodyPartType.MAX:index() - 1 do
						local bodyPart = BloodBodyPartType.FromIndex(bodyPartIndex)
						if bodyPart and visual:getHole(bodyPart) ~= 0 then
							visual:removeHole(bodyPartIndex)
							itemChanged = true
						end
					end
				end
			end

			if removeBlood and wornItem:getBloodLevel() ~= 0 then
				wornItem:setBloodLevel(0)
				itemChanged = true
			end
			if removeDirt and wornItem:getDirtiness() ~= 0 then
				wornItem:setDirtiness(0)
				itemChanged = true
			end
			if removeWetness and wornItem:getWetness() ~= 0 then
				wornItem:setWetness(0)
				itemChanged = true
			end

			if itemChanged then
				wornItem:syncItemFields()
				changed = true
			end
		end
	end

	if changed then
		player:resetModel()
	end
end

Events.OnLoad.Add(ItemDurabilityVar)
Events.OnClothingUpdated.Add(ItemDurabilityVar)
Events.OnLoad.Add(ItemDegradationVar)
Events.OnClothingUpdated.Add(ItemDegradationVar)
