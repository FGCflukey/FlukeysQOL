# Flukeys QOL Mod for Project Zomboid.

# About it

Built for and run on a private dedicated server for a small friend group. Most features that touch
persistent or shared state (repairs, crafting from containers, vehicle locks, door locks, the vendor,
the heater, etc.) are server-authoritative -- the server re-validates and applies the real change
itself rather than trusting the client, so this holds up correctly in multiplayer, not just solo.

This mod pack is a bunch of QOL tweaks to the base game. This mod aims to fill in many gaps I feel are
not in the game or implemented well or completely. Everything here is authored by me, except the Capacity
Limit Override (see [Server Tools & Setup](#server-tools--setup)). I was inspired 
by many great mods, past and present. I wrote this with major help from AI to help me in lua. This is
not cheaty mod. Everything you can do was made with some thought/experience behind it. 

List of current things this mod does...

### Overrides & Tweaks

- Overrides UseDelta on BlowTorches and Propane Tanks because it just makes more sense!
- Replaces vanilla's own Welding Torch refill recipe with a proper one -- a full Propane
  Tank now refills exactly 10 completely empty torches, instead of vanilla's own
  undocumented (and buggy) ratio
- Overrides Canteens to hold more water, from 500ml to 1 Litre
- Added Faster Car Hood/engine access, overrides default annoying slowness
- Added Re-fuelling BlowTorch and Propane Tank at Gas Pumps -- requires power at the pump
- Added "Chocolate Milk From Brown Cows", so brown (simmental) cows give chocolate milk
- Lighter weights for everyday hauling stuff -- Logs, Planks, Firewood, Twigs, Nails, Screws, Hinges,
  Doorknobs, Wallpaper rolls, Wrench, Pipe Wrench, Ratchet, Bolt Cutters, Animal Bones
  and Grass Tufts
- Added Stop The Plant Rot - fully grown crops stay harvestable instead of rotting, forever or for a set
  number of in-game days (sandbox option). Watering and disease still matter.
- Faster Tire Inflating - pumping up a tire is 3x faster, and your character crouches down and faces the
  tire itself instead of the middle of the car

### Vehicles

- Added Car Painting. Now you have a nice variety of colours to paint your ride with. Vanilla only.
  Hold a spray can of the colour you want -- the bigger the vehicle, the longer it takes, and the noise
  will attract zombies
- Added Vehicle Vinyl Swapping. Want a different look for your vehicle? (vanilla, plus a few KI5 vehicles)
  Everything inside comes along -- trunk, glovebox, seats and bags -- and engine quality carries over
- Added Remove Hotwire for Cars. Sit in the driver's seat of a hotwired car, engine off, and use the
  radial menu. Needs Electrical 2 and Mechanics 3 by default (both adjustable in sandbox options)
- Added Car Key crafting. Got the skills use some metal and make your own car key. You can also cut
  Small Sheet Metal into Key Blanks (snips + saw). Cut the key from the driver's seat (engine off) or
  standing next to the vehicle with the radial menu -- so trailers and campers can get keys too. If
  you use a vehicle-claim mod (Minidoracat Vehicle Manager), you can't cut a key for a vehicle someone
  else has claimed
- Added Crafting Engine Parts, recipes for mechanic, welding and blacksmithing req.
- Added Engine Rebuilding - bring an engine's quality back up to 100 using Spare Engine Parts (5x the
  car's engine repair level) and a Wrench. Engine must be at least 90% condition and you need the Mechanics
  level that car requires
- Added repair kits (Suspension, Brake, Muffler, Body, Gas Tank) to restore a worn car part's condition
  using a Blowtorch, Scrap Metal/Sheet Metal and the matching skill level, plus a Tire kit (screwdriver,
  tire pump, tire pieces). Take the part off the car, then right-click it -- the kit and materials can
  come from a backpack, dolly, or even a nearby crate, not just your main inventory. Works on fully
  broken (0%) parts too, and how far you can repair depends on your skill level. Gas tanks and tires
  have to be removed before repairing, just like vanilla
- Added the Car Accessories Repair Kit for roof racks, roofs, roll bars, spoilers, mudflaps and other
  trim (Small Metal Sheet + Blowtorch). Found as loot or bought at the Emergency Vendor
- The repair kits cover parts from lots of vehicle mods, not just vanilla -- KI5's vehicles (M998,
  M35, Jeep YJ, S10, '04 Dodge RAM, Campers, Trailers), the '70 Challenger, Countach, Porsche 911,
  Corvette, Constelar Motorhome, HUMMER H3 and the W900 Semi-Truck (fuel and cistern tanks, armor,
  ladder, roof rack). Truck beds and tanks that can't be taken off get a welding repair right from the
  mechanics window instead
- You need a Welder's Mask for every torch job in the pack (car part repairs, dismantling car parts,
  cutting security gates, blade repair). Just carry one -- your character puts it on before starting
- Added Battery repair (Battery Repair Kit or Electronics Scrap) through the normal Repair menu -- and a
  completely dead (0%) car battery can still be repaired
- Added emergency lightbar repair (2 Electric Wire + 1 Electronics Scrap, Electrical 2) for the Jeep YJ
  lightbar, the H3 Roof LED Light Bar and the '04 Dodge RAM's roof and bumper lights. One repair brings
  them back to full
- Added car seat repair with the Upholstery Kit (Tailoring 2, Mechanics 1) for every vehicle seat, vanilla
  and modded (H3, KI5 campers/M998/M35A2, Dodge, 80s Pickup, F-Series, Jeep YJ, Porsche, Corvette,
  Countach). The first repair brings a seat back to full, and higher Tailoring/Mechanics keeps later
  repairs at or near 100%. Keep the kit in your main inventory
- Added Dismantling of General Car Parts, serves as a fill-in for missing stuff or as a 2nd option
- Added Repairing Broken Car Locks. Success is based on Mechanics level. But chance to fail exists.
- Added Vehicle Recycling, from earlier 42 builds I did. (Vehicle Parts making currently disabled.)
- Added welding repairs for KI5's M998 Humvee trunk, doors and armor parts
- Added repairs for the HUMMER H3 mod - windshields, windows, tires (incl. run-flat and chained) and
  snorkel, plus welding its armor parts (bull bars, plows, rams, roll bar, roof rack, etc.) back up
  even when fully broken. Also Heavy Chain Link recipes for chaining the H3's tires. Each car mod's
  repairs live in their own file, so they're easy to disable along with that mod
- Added glass repairs for KI5's Campers - every camper windshield and window (Superglue, Mechanics 3)
- Added glass and seat repairs for KI5's '04 Dodge RAM
- Added Automaker - build a real, drivable vehicle from scratch. Read the magazines, gather the metal/
  electrical materials, meet the skill and recipe requirements, and build any installed vehicle mod's
  cars too, not just vanilla ones. (Currently disabled while trialing a Workshop alternative.)
- Added TowFromVehicle - attach/detach a trailer from inside the towing vehicle
- Added Vehicle Glass crafting - windshields and windows (front/rear) in Standard, Heavy Duty and Sport
  tiers, plus a quick-and-dirty glass pane option

### Locks & Security

- Added Lock picking for Doors & Vehicle Doors using a screwdriver (or multitool) & paperclip. Success
  based on Mechanics level. Picking any one vehicle door also unlocks the trunk. You have to be standing
  at the door. Works from the right-click menu or the radial menu (V) at a house door or vehicle. You
  can't pick a vehicle you're already carrying the key for
- Added Security Gate cutting, rewards scrap. Think Gun Store security fence blocking the door. Welding 2 Req.
  You can't pick a door's lock while a security gate is still covering it -- cut the gate first

### Crafting & Recipes

- Added extra skill books (5 volumes each) for Running, Nimble, Sneaking and Lightfooted, plus the weapon
  skills listed under Weapons. Each has its own boxed set you can pack/unpack just like vanilla's skill
  book sets. Find them in bookstores, post offices, book crates, mobile library trucks, home shelves and
  survivor bags, or buy the full sets at the Emergency Vendor
- Added boxing/unboxing for Engine Parts, Electronics Scrap, Electric Wire, Syringes, Test Tubes, Hinges,
  Doorknobs, Nuts & Bolts, Fiberglass Tape and Alcohol Wipes
- Added 6-pack boxing/unboxing for all 9 colours of Light Bulb, matching vanilla's own box for the
  plain white ones
- Added full metal-recycling chains - turn Unusable Metal, Scrap Metal, or Iron/Steel Scrap into Sheet
  Metal, Metal Bars, Metal Pipes, Wire, Nails or Screws, whichever you're actually short on
- Added Crafting Nail boxes with Sheet Metals and Scrap Metal
- Added a battery upgrade chain - DIY Battery to 200Ah Deep Cycle to 400Ah Super Battery
- Added a bunch of general survival recipes - rope/twine from rags, a tarp, disinfectant, sewing needles,
  wooden/log buttons, a fishing hook, welding mask, mortar and pestle, a survivor multitool, recycling
  ripped sheets into thread, and more
- Added Clothing Salvage - right-click a stack or a selection of clothing for **Rip All (N)** (the
  game's own rip, once per item), and **Salvage Clothing** (One / All) for things the game won't rip:
  shoes and boots, socks, underwear, gloves, belts, holsters, wallets, ties, bandanas and shemaghs, into
  Leather Strips, Denim Strips or Ripped Sheets. Salvage needs scissors or a sharp knife. Both give
  Tailoring XP (leather 5, denim 2, cloth 1). Worn items are never touched, "All" skips favourites, and
  wallets have to be emptied first
- Added Patch Wall Cracks - right-click a cracked wall (inside or outside, any floor) to remove the
  cracks for good. Interior walls take a Bucket of Plaster, exterior walls a Bucket of Concrete, both
  with a Plaster Trowel; one use per wall tile, plus a little Carpentry XP. Not allowed on someone
  else's safehouse. (Wall grime is already cleaned by the game's own Clean Stains option - carry bleach
  or cleaning liquid plus a sponge, dish cloth or mop)

### Weapons

- Added extra skill books for Axe, Long Blunt, Short Blunt, Short Blade and Spear, with boxed sets too
- Added Carbon Fibre Combat Axe and Long Reach Axe. Long Reach is weird, but works.
- Added a Bastard Sword
- Added Blade Repair - right-click a Bastard Sword, Carbon Fibre axe, Survivor Multitool or any vanilla
  long blade (Katana, Sword, Machete...) to Fully Restore it: condition and sharpness back to 100% and
  times-repaired reset. Needs a Whetstone, 3 Scrap Metal, a Welding Torch and a Welder's Mask, plus level
  8 in the weapon's skill, Maintenance and Welding. My own weapons can even be restored from fully broken
- Added Bulk Weapon Magazine Reloading/Unloading. Right click your stack!
- Added Ammo Conversions - turn loose rounds of any caliber into any other, one for one. Covers all 9
  vanilla calibers plus 7.62x39mm (from the Vanilla Weapons Plus mod). Boxes convert too, but only into
  boxes holding the same number of rounds: 9mm, .38, .45 and .357 (50 rounds), or .44, .308, 5.56, .30-30
  and 7.62x39 (20 rounds). Shotgun shells convert loose only

### Economy & Trading

- Added ATM usage. Find credit cards and try them to get some money! Watch out, it's noisy! Most cards
  pay out, the Lucky/Unlucky traits shift your odds, and you'll never get stuck on a long run of declines.
  Works on wall-mounted ATMs too. Your character steps up to the machine while using it, faces it the
  whole time (even cashing out a stack of cards), and steps back when done
- Added Usable Money. Money Bags are a plain container for your cash. Duffle<->Moneybag conversion.
  Vendor friendly -- it'll make change from bundles, even ones inside a bag.
- Added Emergency Vendor. Right-click on a Vending Machine. Buy/Sell items if you have the cash or need it!
  It has its own header banner, and alternate rows are shaded so it's easy to match an item to its price.
  The window closes on its own if you walk away from the machine
- Added Survivor Chopper Travel - buy a one-way chopper ticket at the Emergency Vendor and use it to
  instantly fast-travel to that town

### Survival & Base

- Added Zombie butchering to cleanup the dead around your base or other things... (animal corpses excluded)
- Added new version of PZ Bloodcure which utilizes the Zombie butchering. Multi-stage recipe. And Magazine.
- Added Visual Learner trait, allows the player to get XP from books instead of the usual vanilla boost
- Added universal clothing repair - mends any wearable clothing item, including modded ones, instead of
  needing a per-mod "Repair Any Clothes" patch. Thread, needle and fabric can come from the wardrobe or
  crate in front of you -- your character grabs what's needed and puts the leftovers back
- Added HomeHeat - a placeable, wall-mounted safehouse radiator with on/off and Cool/Normal/Hot presets,
  so you can keep a room warm without a constant fire or wood stove going
- Added Stop The Drop - When you flee & fall down, you won't drop your hat/other items. Idc for mechanic.
- Added Boulder Breaking - smash the big boulders you couldn't touch before with a pickaxe or sledgehammer.
  The whole boulder comes down (even the big 2x2 ones) and drops Stones, Large Stones and Flint Nodules.
  Bigger boulders take longer and give more. Gives Masonry and Strength XP

### Items & Equipment

- Added the old Hydrocraft looking Dolly and Toy Wagon for crazy hoarders like me
- Allows Climbing all obstacles, fences, windows and tall walls protecting Dolly/Toy Wagon in 2nd hand
- (Note to above. In some circumstance you can still drop it. 98% of time you wont.)
- Dolly holds 150 and Toy Wagon holds 100. (Vehicle trunk capacity increase currently disabled.)
- Added FLuKeez's Canteen - a wearable 3 Litre canteen (satchel slot), my own personal signature item
- Transfer Amount - right-click a stack for "Grab amount...", "Put amount..." or "Drop amount..." and
  type how many to move (skips favourited and equipped items)

### Mod Compatibility Fixes

- Customizable Containers - upgraded storage keeps its upgraded capacity when you drive away and come
  back, instead of resetting to the default size
- Vanilla Foods Expanded (and any mod with the same problem) - food cooked on a server no longer shows
  its raw ID as its name (like "VFX.PattyLamb"); the proper name is put back, including on items that
  already got the raw name

### Vanilla Fixes

- Fixed resuming a partly-read skill book -- no more getting stuck reading forever, missing the 100%
  bonus, or a doubled page sound
- Fixed a vanilla crash when reloading magazines
- Fixed clothing patches that seemed to do nothing in multiplayer -- fully restoring a hole on something
  you're wearing now shows up right away

## Standalone Mods (same repo, separate mods)

- **Better Tooltip** - a cleaner, more informative item tooltip: one compact card with the item's key
  stats, condition/freshness bars, blood and dirt, weapon attachments, comparison against your equipped
  weapon, what mod an item comes from, and Shift for extra detail. Fluid bars show the liquid's real
  colour, bags and wallets show their contents as icons, and cooked dishes show their ingredients. Covers
  radios, TVs, VHS tapes and CDs, clocks and furniture too -- only animals still use the vanilla tooltip.
  Scalable and toggleable from Mod Options. Client-side only
- **Bigger Trunks** - makes vehicle trunks and cargo beds bigger, on vanilla and modded vehicles alike
  (KI5, H3 and others), with no vehicle list to maintain. Sandbox options for the multiplier, which
  normal trunk sizes get enlarged (so huge cargo trailers can stay as they are) and the largest size
  allowed. Glove boxes, seats, roof racks and toolboxes are never changed. Server-side, synced in
  multiplayer, survives reloads
- **Flip This Car** - flip a tipped-over or upside-down vehicle back onto its wheels. Stand next to it,
  right-click or use the radial menu, and heave it over. Needs Strength 5 by default (sandbox option),
  no tools. Syncs properly in multiplayer so everyone sees it land upright
- **My Personal Bank Safe** - pry a decorative bank vault off the floor with a crowbar, carry it home and
  place it as your own lockable personal safe. Only you can open it
- **Play Arcade Machines** - play vanilla arcade cabinets and pinball machines to reduce stress,
  unhappiness and boredom, with a real custom playing animation. Needs power
- **Server Rules** - new players get a welcome message and the server rules on join, must tick every rule
  and accept to play (decline or run out of time and they're disconnected). Recorded per player, and
  re-asked whenever the rules version changes. Rules live in a simple text file. The rules box scrolls,
  so it works with large fonts. Players can re-open the rules with F9, and there's an Info & News page
  for server info. Admins can exempt chosen players from accepting
- **New Music MP Fix** - temporary hotfix for Tali's New Music in multiplayer: mood music really
  lowers boredom, unhappiness and stress (applied by the server, so it no longer snaps back), and
  clients stop creating their own copies of zombie music loot. Needs Tali's New Music; remove it once
  New Music fixes these itself
- **Paint My W900** - repaint the W900 Semi-Truck and its trailers with vanilla paint cans and a paint brush,
  picking from every colour the W900 mod ships with. Truck uses 1 can, trailers 2, mixed colours need 1 can
  of each. Also removes rust. Needs the W900 Semi-Truck mod
- **Solid Tow Bar** - a car towed by another car now follows like a trailer instead of hanging on an
  invisible rope, so it no longer rolls into the back of you when you brake. Works for any non-trailer
  vehicle, modded ones included, with nothing to craft. Cars towed by their rear bumper keep the normal
  rope. Bar length is a sandbox option
- **Trait Respec** - remove a trait you have and get its real point value back to spend on another.
  Opens with F7 (you can change the key in Mod Options)
- **Working Bandsaw** - use the vanilla Metal Bandsaw to cut logs into planks in bulk. Needs power. Pick
  the saw up with a crowbar and place it anywhere, or buy one at the Emergency Vendor. Sandbox options for
  speed, planks per log and how far away it looks for logs

## Server Tools & Setup

- **Capacity Limit Override** (`CapacityLimitOverride/`) - removes the game's built-in cap on container
  capacity. It's a Java add-on, not a normal mod, so it has to be installed on the server and on every
  player's PC. Players close the game, run `Install CapacityLimitOverride.bat`, then always start the game
  with `ProjectZomboid64-Override.bat` instead of Steam's Play button. The installer finds the game folder
  itself and keeps any memory settings you changed. Credit for the override itself goes to dane, who made
  the original Capacity Limit Bypass. It needed fixes that the original never got, so this is our own
  fixed version of it
- **New Player Setup Guide** (`New Player Setup Guide.pdf`) - step-by-step setup for joining my server.
  Generated by `build_guide.py`
- **Server Manager** (`pzmanagement/`) - PowerShell script that runs the dedicated server: scheduled
  restarts with countdown warnings, automatic relaunch after a crash, and welcome messages and tips over
  RCON. Start it with `manage_server.cmd`; settings are at the top of `manage_server.ps1`
- **Vehicle Part Scanner** (`tools/scan_vehicle_parts.py`) - lists parts from vehicle mods that the repair
  kits don't cover yet

## Installation

For Build 42.19 to 42.23 (Paint My W900 needs 42.20 or newer).

Make sure the main pack (`mymod`) is the last thing on your Mods= line. That's all. The standalone mods are
optional, each with its own mod ID, so only add the ones you want.


# Disclaimer

This mod and all of its code (apart from dane's original Capacity Limit Bypass, credited above) were
authored by me, justanothersteamclient. https://steamcommunity.com/id/justanothersteamclient. I am
typically known as Starman and long time friends know me by Flukey. You are not welcome to take this mod
or use anything in it without giving me credit. This work is considered private and can only be used with
my consent only. I would appreciate it if you reach out to me before trying to use/take this. Please show
respect towards the people who took the time/patience and testing to make this work. Don't be a fraud. I
don't ask for money or donations. Just appreciate the respect and kudos. Peace.