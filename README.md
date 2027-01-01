# Flukeys QOL Mod for Project Zomboid.

# About it

A big pack of QOL tweaks that fill in the gaps I feel are missing from the base game, or not done well.
It's not a cheaty mod -- everything in it was made with some thought and experience behind it.

Built for and run on a private dedicated server for a small friend group. Anything that matters (repairs,
locks, crafting, the vendor, etc.) is checked and applied by the server, so it holds up in multiplayer.

Everything here is authored by me, with major help from AI on the lua side, and inspired by many great mods
past and present. The one exception is the Capacity Limit Override (see
[Server Tools & Setup](#server-tools--setup)).

## What it does

### Overrides & Tweaks

- **Blowtorches & Propane** - last longer, and one full Propane Tank refills exactly 10 empty torches
- **Gas Pump Refills** - refill Blowtorches and Propane Tanks at any powered gas pump
- **Bigger Canteens** - hold 1 Litre instead of 500ml
- **Faster Car Work** - quicker hood opening, and tires pump up 3x faster
- **Chocolate Milk** - from brown (simmental) cows, of course
- **Lighter Hauling** - less weight on logs, planks, nails, screws, wallpaper, common tools and more
- **Stop The Plant Rot** - grown crops stay harvestable forever, or for a set number of days (sandbox option)

### Vehicles

**Repairs**

- **Repair Kits** - Suspension, Brake, Muffler, Body, Gas Tank, Tire and Car Accessories kits. Take the part
  off, right-click it and repair, even from 0%. Works on vanilla and lots of modded vehicles
- **Upholstery Kit** - repairs any car seat, vanilla or modded
- **Batteries & Lightbars** - repair car batteries (even dead ones) and modded emergency lightbars
- **Modded Vehicle Repairs** - extra glass, armor, trunk and tire repairs for KI5's vehicles, the HUMMER H3
  and others
- **Engine Rebuilding** - bring engine quality back up to 100 with Spare Engine Parts and a Wrench
- **Car Lock Repair** - fix broken locks. Higher Mechanics means a better chance

**Crafting & Dismantling**

- **Car Keys** - cut your own key from the driver's seat or beside the vehicle. Respects vehicle claims
- **Engine Parts & Vehicle Glass** - craft engine parts, windshields and windows
- **Dismantling & Recycling** - break car parts down for materials
- **Automaker** - build a drivable vehicle from scratch (currently disabled)

**Looks & Handling**

- **Car Painting** - spray vanilla vehicles in a nice variety of colours. It's noisy!
- **Vinyl Swapping** - change your vehicle's look and keep everything inside (vanilla and a few KI5 vehicles)
- **Remove Hotwire** - undo a hotwire from the driver's seat
- **Tow From Vehicle** - attach or detach a trailer without getting out

### Locks & Security

- **Lockpicking** - pick house and vehicle doors with a screwdriver or multitool and a paperclip. Higher
  Mechanics means a better chance
- **Security Gate Cutting** - torch through the gates blocking gun stores and other shops (Welding 2)

You need a Welder's Mask for all torch jobs in the pack. Just carry one and it goes on by itself.

### Crafting & Recipes

- **Extra Skill Books** - Running, Nimble, Sneaking, Lightfooted, Axe, Long Blunt, Short Blunt, Short Blade
  and Spear. Found as loot, or sold as full sets at the Emergency Vendor
- **Boxing & Unboxing** - pack up engine parts, electronics, syringes, hinges, light bulbs and more
- **Metal Recycling** - turn scrap and unusable metal into sheets, bars, pipes, wire, nails or screws
- **Battery Upgrades** - DIY Battery to 200Ah Deep Cycle to 400Ah Super Battery
- **Survival Recipes** - rope, tarp, disinfectant, sewing needles, a survivor multitool and more
- **Clothing Salvage** - rip a whole stack of clothes at once, and salvage things the game won't rip, like
  shoes, belts and gloves
- **Patch Wall Cracks** - remove cracks from walls for good, using plaster inside or concrete outside

### Weapons

- **New Weapons** - Bastard Sword, Carbon Fibre Combat Axe and Long Reach Axe
- **Blade Repair** - fully restore my weapons and any vanilla long blade. Needs level 8 in the weapon's skill,
  Maintenance and Welding
- **Bulk Magazine Loading** - load or unload a whole stack of magazines at once
- **Ammo Conversions** - turn ammo you don't need into a caliber you do

### Economy & Trading

- **ATMs** - try credit cards you find for cash. It's noisy, and the Lucky/Unlucky traits matter
- **Usable Money** - carry cash in Money Bags and spend it at the vendor, which makes change for you
- **Emergency Vendor** - buy and sell items at any vending machine
- **Survivor Chopper Travel** - buy a one-way ticket at the vendor and fast-travel to another town

### Survival & Base

- **Zombie Butchering** - clean up the dead around your base, or other things...
- **Bloodcure** - a multi-stage infection cure made from butchered zombies. Needs the magazine
- **Visual Learner** - a trait that gives you XP from reading instead of the usual boost
- **Clothing Repair** - patch any clothing, modded included, using materials from nearby containers
- **HomeHeat** - turn the wall vents found around the map into heaters for your safehouse. Needs power
- **Stop The Drop** - keep your hat and other items when you fall down
- **Boulder Breaking** - smash big boulders into stone and flint with a pickaxe or sledgehammer

### Items & Equipment

- **Dolly & Toy Wagon** - the old Hydrocraft look, holding 150 and 100, for crazy hoarders like me. You can
  climb fences, windows and walls with one in your 2nd hand (98% of the time you won't drop it)
- **FLuKeez's Canteen** - a wearable 3 Litre canteen, my own signature item
- **Transfer Amount** - type exactly how many items to grab, put or drop

### Fixes

- **Customizable Containers** - upgraded storage keeps its size when you drive away and come back
- **Vanilla Foods Expanded** - cooked food shows its proper name instead of a raw ID
- **Skill Books** - no more getting stuck or losing the bonus when you resume a partly-read book
- **Magazines** - fixed a vanilla crash when reloading them
- **Clothing Patches** - repairs to clothes you're wearing now show up right away in multiplayer

## Standalone Mods (same repo, separate mods)

- **Better Tooltip** - a cleaner item tooltip with key stats, condition bars and weapon comparison. Hold Shift
  for extra detail
- **Bigger Trunks** - bigger trunks and cargo beds on vanilla and modded vehicles. Size is set in sandbox
  options
- **Flip This Car** - heave a flipped vehicle back onto its wheels. Needs Strength 5 by default
- **My Personal Bank Safe** - pry up a bank vault, take it home and use it as a safe only you can open
- **New Music MP Fix** - temporary multiplayer fix for zombie loot in Tali's New Music (required)
- **Paint My W900** - repaint the W900 Semi-Truck (required) and its trailers with vanilla paint
- **Play Arcade Machines** - play arcade and pinball machines to relieve stress, unhappiness and boredom.
  Needs power
- **Server Rules** - new players must accept your rules before they can play. Press F9 to see them again.
  Admins write the rules, info page and settings right in the game: press F9, then Edit.
  Add your own banner picture too; example files are in `ServerRules/Examples/`
- **Solid Tow Bar** - towed cars follow like a trailer instead of rolling into the back of you
- **Trait Respec** - swap a trait you have for its point value and spend it on another. Press F7
- **Working Bandsaw** - cut logs into planks in bulk with the vanilla Metal Bandsaw. Needs power

## Server Tools & Setup

- **Capacity Limit Override** - removes the game's cap on container capacity. It has to be installed on the
  server and on every player's PC; the New Player Setup Guide shows how. Credit goes to dane for the original
  Capacity Limit Bypass. It needed fixes that the original never got, so this is our own fixed version of it
- **New Player Setup Guide** - a PDF with everything you need to join my server
- **Server Manager** (`pzmanagement/`) - scheduled restarts, crash recovery and in-game announcements
- **Vehicle Part Scanner** (`tools/`) - lists modded vehicle parts the repair kits don't cover yet

## Installation

For Build 42.19 to 42.23 (Paint My W900 needs 42.20 or newer).

Make sure the main pack (`FlukeysQOL`) is the last thing on your Mods= line. The standalone mods are optional, so
only add the ones you want.

# Copyright

Copyright (c) 2026 justanothersteamclient (https://steamcommunity.com/id/justanothersteamclient). All rights
reserved. I'm typically known as Starman, and long time friends know me by Flukey.

- **You can** play with these mods and use them on your own server, public or private.
- **You can't** re-upload, repack or redistribute any of it, whole or in part, on the Steam Workshop or
  anywhere else, without my written consent. That covers the code, art, sounds and text.
- **Want to use something in your own mod?** Ask me first, and give credit if I say yes.

This doesn't cover dane's original Capacity Limit Bypass, which belongs to dane.

I don't ask for money or donations. Please just respect the time, patience and testing that went into making
this work. Peace.
