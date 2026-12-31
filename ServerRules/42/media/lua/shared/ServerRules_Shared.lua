-- ServerRules_Shared.lua
-- Names shared by the client UI and the server, so the two can't drift apart.

ServerRules = ServerRules or {}

ServerRules.MODULE = "ServerRules"       -- sendClientCommand / sendServerCommand module name

-- Client -> server
ServerRules.CMD_CHECK   = "Check"        -- "have I accepted the current rules?"
ServerRules.CMD_ACCEPT  = "Accept"       -- args: { version = n, steamId = "..." }
ServerRules.CMD_DECLINE = "Decline"      -- args: { reason = "declined" | "timeout" }
ServerRules.CMD_VIEW    = "View"         -- keybind: "show me the rules again" (read-only if already accepted)
ServerRules.CMD_INFO    = "Info"         -- Info-News button: "send me the info/news sections"
ServerRules.CMD_EDIT    = "Edit"         -- Edit button (admins): "send me the editable text"
ServerRules.CMD_BANNER  = "Banner"       -- args: { id, part = n }: "send me this piece of the banner picture"
ServerRules.CMD_SAVE    = "Save"         -- args: { title, banner, timeLimit, protect, welcome, rules, exempt, info, askAgain, steamId }

-- Server -> client
ServerRules.CMD_SHOW     = "Show"        -- args: { version, title, banner, welcome, rules = {...}, timeLimit, previousVersion, readOnly, canEdit, hasInfo, bannerFile = { id, size, parts, w, h } }
ServerRules.CMD_ACCEPTED = "Accepted"    -- already accepted this version, nothing to show
ServerRules.CMD_RECORDED = "Recorded"    -- acceptance saved, close the window
ServerRules.CMD_NONE     = "None"        -- no rules configured, args: { canSetup } (true for an admin)
ServerRules.CMD_INFOSHOW = "InfoShow"    -- args: { sections = { { title, alert, lines = {...} }, ... } }
ServerRules.CMD_EDITDATA = "EditData"    -- opens the editor; args: { title, banner, timeLimit, protect, welcome, rules, exempt, info (lists of lines), bannerStatus }
ServerRules.CMD_BANNERPART = "BannerPart" -- args: { id, part = n, data = one piece of the PNG, a character per byte }
ServerRules.CMD_SAVED    = "Saved"       -- args: { ok, reason = "permission" | "toolong" | "write" }
