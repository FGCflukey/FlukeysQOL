CCModOptions = {}

local modOptions = PZAPI.ModOptions:create("CustomizableContainers", "Customizable Containers")

modOptions:addTitle("Container Labels")

CCModOptions.showContainerLabels = modOptions:addTickBox(
    "show_container_labels",
    "Show Container Labels",
    true,
    "Display labels on containers."
)

CCModOptions.labelFontSize = modOptions:addComboBox(
    "label_font_size",
    "Label Font Size",
    "Choose the font used for world container labels."
)
CCModOptions.labelFontSize:addItem("Small", true)
CCModOptions.labelFontSize:addItem("Medium", false)
CCModOptions.labelFontSize:addItem("Large", false)

CCModOptions.consistentSizeWithZoom = modOptions:addTickBox(
    "consistent_size_with_zoom_v1",
    "Consistent Size With Zoom",
    false,
    "Scale label text with camera zoom so it stays a more consistent size relative to containers."
)

CCModOptions.consistentLabelSize = modOptions:addSlider(
    "consistent_label_size_v1",
    "Consistent Label Size",
    0.5,
    2.0,
    0.05,
    1.0,
    "Adjust the overall size of all world labels."
)

CCModOptions.visibilityMode = modOptions:addComboBox(
    "visibility_mode_v1",
    "Visibility Mode",
    "Choose how container labels become visible."
)
CCModOptions.visibilityMode:addItem("Line of Sight + Hover", true)
CCModOptions.visibilityMode:addItem("Line of Sight", false)
CCModOptions.visibilityMode:addItem("Hover", false)
CCModOptions.visibilityMode:addItem("Range Based", false)

CCModOptions.visibilityFadeSpeed = modOptions:addSlider(
    "visibility_fade_speed_v1",
    "Visibility Fade Speed",
    1,
    20,
    1,
    12,
    "Set how quickly labels appear and disappear for the selected visibility mode. Higher is faster. 20 is instant."
)

CCModOptions.labelDistanceRangeBased = modOptions:addSlider(
    "label_distance_range_based",
    "Label Distance (Range Based)",
    0,
    40,
    1,
    5,
    "Set the maximum label distance in tiles for Range Based mode. Use 0 for unlimited range."
)

function CCModOptions.getLabelFont()
    if CCModOptions.isConsistentSizeWithZoomEnabled() then
        return UIFont.Large
    end

    local value = CCModOptions.labelFontSize:getValue()

    if value == 1 then
        return UIFont.Small
    end

    if value == 2 then
        return UIFont.Medium
    end

    return UIFont.Large
end

function CCModOptions.isConsistentSizeWithZoomEnabled()
    return CCModOptions.consistentSizeWithZoom:getValue()
end

function CCModOptions.getConsistentLabelSize()
    return CCModOptions.consistentLabelSize:getValue()
end

function CCModOptions.getVisibilityMode()
    local value = CCModOptions.visibilityMode:getValue()

    if value == 1 then
        return "line_of_sight_hover"
    end

    if value == 2 then
        return "line_of_sight"
    end

    if value == 3 then
        return "hover"
    end

    return "range_based"
end

function CCModOptions.getVisibilityFadeSpeed()
    return CCModOptions.visibilityFadeSpeed:getValue()
end

function CCModOptions.getLabelDistanceRangeBased()
    return CCModOptions.labelDistanceRangeBased:getValue()
end

local function formatFadeSpeedValue(_, value)
    if value >= 20 then
        return "Instant"
    end

    return tostring(math.floor(value + 0.5))
end

local function updateFormattedSliderLabel(option, value)
    if option and option.element and option.element.label and option.formatValue then
        option.element.label:setName(option:formatValue(value))
    end
end

local function onFormattedSliderChanged(self, value)
    updateFormattedSliderLabel(self, value)
end

CCModOptions.visibilityFadeSpeed.formatValue = formatFadeSpeedValue
CCModOptions.visibilityFadeSpeed.onChange = onFormattedSliderChanged

local function formatScaleValue(_, value)
    return string.format("%.2f", value)
end

CCModOptions.consistentLabelSize.formatValue = formatScaleValue
CCModOptions.consistentLabelSize.onChange = onFormattedSliderChanged

local function patchMainOptionsSliderFormatting()
    if not MainOptions or MainOptions.customizableContainersFadeFormattingPatched then
        return
    end

    local originalAddModOptionsPanel = MainOptions.addModOptionsPanel

    function MainOptions:addModOptionsPanel(...)
        originalAddModOptionsPanel(self, ...)
        updateFormattedSliderLabel(CCModOptions.visibilityFadeSpeed, CCModOptions.visibilityFadeSpeed:getValue())
        updateFormattedSliderLabel(CCModOptions.consistentLabelSize, CCModOptions.consistentLabelSize:getValue())
    end

    MainOptions.customizableContainersFadeFormattingPatched = true
end

patchMainOptionsSliderFormatting()

if Events and Events.OnGameBoot then
    Events.OnGameBoot.Add(patchMainOptionsSliderFormatting)
end
