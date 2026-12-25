**Summary**

Clean, fully configurable unit frames for WoW: Forever. Player, target, target of target, focus, pet and party, with auras that update in combat, threat, range and dispel indicators, and raid frames for parties and raids of 10, 20 and 40. English, Deutsch, Español, Français, 한국어, 简体中文, 繁體中文.

---

# Forever Unit Frames

Unit frames built for **WoW: Forever**, in the spirit of Shadowed Unit Frames. Every size, position, colour and font is configurable in a movable options window. The frames look good out of the box.

📖 **[Wiki: every setting explained, getting started and FAQ](https://github.com/StephanRosin/forever-unit-frames/wiki)**. Each option with what it does, its default and the frames it applies to, always matching the current version.

🎨 **[Share your setup](https://github.com/StephanRosin/forever-unit-frames/discussions/categories/show-and-tell)**: browse other players' setups, copy their import strings or post your own (posting needs a free GitHub account).

## Frames
- Player, Target, Target of Target, Focus, Pet and Party.
- Party pets: a list directly below the party block, showing only the pets that exist, without gaps (can be turned off). Their buffs and debuffs in one row beside each pet, with their own icon size, count, side and offset. Pets can stand in a list below the group or each one beside its owner (left or right), with their own width, height, spacing and X/Y offset.
- Party targets: beside each member a small frame with what that member has targeted, right, left, above or below; size and X/Y offset adjustable (off by default).
- Party frames hide while you are in a raid group (can be turned off).
- Party frames for healers: your HoTs still to come on the health bar, a red power bar on low mana, boss debuffs and crowd control first (each can be turned off).
- Party layout: one column or row, or several ("Members per line", e.g. 2 x 2), growing from an edge or from the middle.
- Focus: highlight your focus on the party frames; the focus frame can hide while your focus is in your group.
- **Low health warning** (off by default). Enable it under **Player → Extras** to show a movable icon, text or both when your health drops below a threshold you choose. Pulse and glowing screen edges are optional.
- **Low mana warning** for the player (off by default): an icon and/or text below a percentage you choose, with an optional sound and glowing screen edges.
- Player frame can fade out of combat while nothing is going on (out of combat, not casting, full health, no target — the health and target checks can be switched off); opacity configurable. Selecting a target brings it back so you see your resources before a pull.
- A three-row layout: a title row with name and level in class colour, health, and power. Each row's height is set in percent of the frame.
- **Spacing & boxes:** gaps between title row, health, power, portrait and castbar turn the frame into separate boxes; the gaps can be filled with a color of their own.
- Round class badge, and a secondary name (surname) that can be turned on or off.
- A small gold **AFK** or red **DND** badge right after the name of anyone who is away or busy.
- Elite, rare and boss marker on the portrait, as a word, or as a thin gold (elite) or silver (rare) ring around the frame.
- Creatures someone else has tapped (no experience or loot for you) get a grey health bar, as on Blizzard's target frame.
- Combo points on the target frame: a row of square or round pips below the frame (size, color, position, hide when empty).
- Combat icon on target, target of target, focus and party (see who pulled), and a PvP crest on every player frame; both optional, with size and position. Combat icons show two animated swords clashing while in combat (or Blizzard's icon springing in with a flash, pulsing, or still).
- Absorb shields and incoming heals drawn in the health bar, with an optional overheal lane; incoming heals can also be drawn in full past the frame's edge. Shields can also sit at the bar's end, so they show at full health too.
- Texts on each bar: name, level, health or power values (in full or short, 3.4K), or level, class and race ("60 Mage Gnome"; creatures show their type, "60 Humanoid"). Names on the bars can take the class or reaction color; in "level, class and race" just the class (or creature type) can. More choices are "Current / max (deficit)" and "Name and raid group". Health and power numbers each have a size of their own, and every text an X/Y offset.
- Level numbers can take their difficulty color (red, orange, yellow, green, grey), independent of the rest of the line.
- Power bar colored per type (mana, rage, focus, energy), by class, as a gradient or by thresholds.
- Optionally no empty power bar on NPCs without power (target, target of target, focus): the health bar takes its space.
- Druids see their mana in bear and cat form: a thin strip along the bottom of the power bar.
- Health bar colored by class, reaction, one color, a gradient with three colors of your choice, or thresholds that switch the color at once. Reaction, class and pet colors are yours to pick too, and so is the color of missing health.
- Bars can fill from left, right or vertically.
- Damage and heal numbers on the frame (combat feedback).
- Combat and resting icons on the player frame, with Blizzard's own art: crossed swords while you are in combat, the animated "Zzz" while you rest in an inn or a city. Centred on the health bar by default, side by side when both show. Each can be turned off; size, anchor point on the health bar and X/Y offset are configurable.
- 2D portraits (round or square, can be mirrored) or 3D portraits with zoom, for players and creatures.

## Raid frames
- Raid frames for parties and for raids of 10, 20 and 40 players in the look of the unit frames: a panel of blocks (raid groups, classes, roles, or one block for everyone), side by side or stacked, sorted by raid order, name or role. Blizzard's raid frames hide while ours are on; a party can be shown in the raid view too.
- A profile for Party, 10, 20 and 40 per character, each with a look of its own (texture, fonts, colours, border, rounded corners). The size follows the raid instance, or is fixed.
- Health in the class colour, a fixed colour, a gradient or by thresholds; name (with the level if you like) and missing health in the middle; Dead, Ghost, Offline and AFK; a power strip of adjustable height that turns red and pulses when a healer runs low on mana; incoming heals, your HoTs still to come, shields and damage and heal numbers.
- Dispellable debuffs as an icon in the centre or a coloured square in a corner, the cell tinted or bordered in the debuff's colour, and a debuff row with boss debuffs and crowd control first. Up to five corner indicators for your heals over time and shields, by spell ID or by name from your spell book, as a coloured square or the spell's icon, with charges as a number; they keep updating in combat.
- Icons for role, raid marker, leader, master looter, ready check, incoming summon, incoming resurrection and another phase; members out of range fade; lines in the cell show aggro, your target and your focus.
- **Special panels:** main tanks, main assists, your own tanks, favorites (right-click a cell to add a player) and the raid's pets, each in a panel of its own.
- **Own panels:** up to nine panels of your own beside the main panel; drag a block from one panel to another (a "Healers" panel beside the groups).
- **Raid tools bar** in place of Blizzard's raid manager: raid target icons, ready check, role poll, world markers, everyone assistant, party/raid conversion and the loot method. A handle on its edge folds it out and in, in combat too.
- **Click-casting:** spells, items, macros, target, focus, assist and the menu on up to 40 mouse combinations over the raid cells and every unit frame (player, pet, target, target of target, focus, party; switchable per frame), and keys that cast on the member under the mouse. The spell and its rank are picked from lists (Max follows new ranks, or a fixed rank); editable in the raid window and under General in the unit frames' window. Presets per class fill empty slots only; a card shows your bindings when you hover a cell; macros are picked from your macro list. Steps aside while Clique is loaded.
- **Buff watch:** missing and expiring group buffs of your class in a small window (font, size and width to your taste) and on the cells; a click or the smart buff key casts the next one, out of combat. Paladins can set a blessing per class and per role.
- **Templates and setup wizard:** role templates (healer, tank, DPS, dispel only), looks (Forever, Flat, Classic) and a setup wizard (first row of the General tab) that walks you through role, layout, healing and warnings, click-casting and look, fills only what is empty and is undone in one step. Named profiles of all sizes or one for every character of your account; copy, reset, export and import all sizes or one; one step of undo.
- `/fuf raid` opens the raid options window (top bar General | Party | 10 | 20 | 40 | Profiles); so do a button in `/fuf`, the raid frames' own minimap button and the addon compartment. Its test mode shows a pretend raid of the size you edit.
- Trouble in a raid? `/fuf raid off` and `/reload` switch the raid frames off and bring back Blizzard's; `/fuf raid on` switches them on again.

## Status
In a "Status" tab per frame.
- Raid target markers (skull, cross, star, ...) on every frame, in Blizzard's art, centred on the frame's top edge by default; size, anchor point and X/Y offset are configurable.
- Group icons on the player and party frames: leader (or guide) and assistant, the ready check (waiting, ready, not ready; the result stays a few seconds after the check), an incoming resurrection, an incoming summon and a member in another phase. Blizzard's own art, in a row at the frame's top left corner by default.
- Dead, ghost and offline units always grey out and show "Dead", "Ghost" or "Offline" instead of their health values.
- Range fading: party members, their pets, your pet, the target and the focus fade while out of range (the opacity is configurable). Under General > Status > Range you choose, separately for friends and enemies, how range is measured: automatic (your class's spell, e.g. Priest: Lesser Heal / Smite, Druid: Healing Touch / Wrath, Shaman: Healing Wave / Lightning Bolt, Paladin: Holy Light, Mage: Arcane Intellect / Fireball, Warlock: Unending Breath / Shadow Bolt, Hunter: Mend Pet / Auto Shot), any spell by name or ID, or a range in yards (5 to 40). Classes without a suitable spell, such as Warriors and Rogues, use yards automatically: group members by their exact distance, others by item range checks, with the follow distance as the last resort.
- Target highlight: the party member you have targeted gets a bright border, in a color and thickness of your choice.
- Threat glow: the player and party frames glow in the threat colour while the unit has threat; on the target, focus and target of target it shows your threat on the unit (off by default there).
- Dispel highlight: the border of the player and party frames takes the debuff's colour while the unit carries a debuff your class can dispel.
- Hover highlight (off by default): the frame or raid cell under the mouse lights up.

## Auras
- Buffs and debuffs on every frame, drawn by the game's own aura containers, so they **keep updating in combat**.
- Weapon enchants (poisons, sharpening stones, Rockbiter Weapon ...) before the player's buffs, with their time left and the weapon's tooltip.
- Your own debuffs come first and bigger.
- Buff borders by caster: yours in one color (green by default), everyone else's in another (red).
- "Only mine" with exceptions: "Also from others" lists spells that show from anyone, e.g. another warrior's Demoralizing Shout on your target.
- Right-click cancels one of your own buffs, in combat too.
- Party: debuffs you can dispel can get a group of their own, with their own size and position (for example big in the middle of the frame); the normal debuff row then leaves them out.
- Wraps to new rows when they don't fit, with a limit per row.
- Anchor to the frame, the health bar, the power bar, the castbar or the other aura group, with any of the 9 points and an X/Y offset.
- Size, spacing, growth direction, maximum count, "only mine", "dispellable only", "hide tracking" (herb, mineral and treasure finding, hunter tracking, sensing), "hide permanent" (every aura without a duration, e.g. auras and stances), "hide longer than N minutes" (hour potions, food, hour-long buffs), **hidden auras by spell** (a list for every frame, every raid size or everywhere; Shift + right-click on a row of auras picks one; works where the game allows it: buffs on you and your group, debuffs on enemies), **your own auras placed freely** apart from the others, remaining time in a color of your choice, dispel-type colours and an icon border that can be switched off or made thicker.

## Castbars
- Castbars for player, target, target of target, focus and party.
- Docked below or above the frame, or detached with its own position and width.
- Optional spell rank after the name ("Heal (Rank 3)").
- "Always show" keeps an empty bar in the frame so nothing below it jumps.
- Latency zone on the player castbar (off by default): the part of the bar where casting again is safe, at the bar's end, left or right, with an X offset.
- The player castbar can run alongside Blizzard's, or hide it.
- **Five-second rule** on the player's mana bar: a glowing spark runs along the bar for five seconds after you spend mana (direction, size and color selectable), with an optional countdown and dimming.
- **Shield watch** (player): icons of your active shields (Power Word: Shield, Ice Barrier, Mana Shield, wards, Sacrifice, protection potions and absorb items) and the exact total of all your absorbs, live in combat, freely placed. Optionally an absorb bar that empties as the shield takes damage, in four designs, a fixed colour or red to green, with its own texture and a glow.
- Combat numbers placed left, center or right with their own font, size and outline; the player and pet frames can stay in full while you are in a group.

## Threat bar
- An optional row below the player frame and its docked castbar, inside the same border: your threat on your target (a healer with a friendly target: on the target's target).
- **Tank:** your threat and your lead over the next player. Green while they are far off, yellow when they close in, red when you are overtaken, purple when another tank took it.
- **Damage and healers:** your share of the threat needed to pull (the 110 % / 130 % rule included) and the gap to the tank. Green, yellow from the warning share, red with aggro.
- Works in dungeons: only your target is read, whose threat numbers the client keeps readable there. Role detected automatically (assigned role, Defensive Stance, Bear Form, Righteous Fury) or set by hand; height and warning share adjustable.

## Totems
- Totem icons on the player frame, one per totem slot, with the remaining time. Right-click one to destroy it.
- Placed next to the player frame by default; size, spacing, anchor point and X/Y offset are configurable.

## Look
- Bar textures, including Blizzard's own; LibSharedMedia textures and fonts appear too if another addon provides them. Fonts with size and outline (including a soft outline) and colours.
- Rounded corners, and an outer border (Flat or Gold with shading) that encloses the frame and its docked castbar.
- Soft drop shadow.
- The title row's background can be switched off on its own, so the bars keep theirs and the missing health stays visible.
- Global font settings with "Apply to all frames".

## Themes (beta)
Forever addons can wear a shared look: Classic 2.0, Wood, Parchment, Tech, Runestone, Stained Glass, Comic, Frost, Pixel, Swiss Clean, Console, Pitwall and Goblin Workshop, seven of them also in an HD version. Pick one under General > Theme. It works on its own, but looks best when your other Forever addons wear the same theme: the free addon **[Forever Themes](https://www.curseforge.com/wow/addons/forever-themes)** sets one theme for all of them. Classic stays the default, and switching back to it always restores your previous settings exactly.

A theme dresses every frame, its docked castbar and the raid cells with its backdrop, ring, ornaments, font and bar texture. Each theme keeps its own settings, for the unit frames and for the raid frames; the first time, it starts from your Classic settings. "Copy from theme" and "Copy to theme" carry all settings from one theme to another. The theme fonts ship with the addon (SIL Open Font License).

## Options
- `/fuf` opens a movable options window: frames on the left, tabs on top.
- General > Frames: every frame with an on/off switch in one list.
- Works with click-casting addons such as Clique: every unit frame registers itself through the common ClickCastFrames table.
- Long option descriptions show in full in a tooltip when you hover the row.
- A minimap button: left-click opens the options, right-click unlocks or locks the frames, drag it around the minimap (round or square). It can be hidden; with a LibDataBroker display it also appears there, and it is listed in Blizzard's addon compartment.
- Every position can be set by dragging (`/fuf unlock`) or as exact X/Y values.
- Test mode shows every enabled indicator on every frame: sample auras, casts, totems, the combat, resting and PvP icons, raid markers, the group and ready check icons, a threat glow on the player, and a full party with one member dead, one offline, one out of range, a threat glow and a dispel highlight, so you can set everything up without a group.
- **Profiles:** named profiles for the unit frames, shared by the whole account; each character picks its own. Export a profile as a string and import someone else's; your own language stays. The raid frames have their own export and import.

## Commands
`/fuf` (options), `/fuf raid` (raid frames' options), `/fuf raid off` / `/fuf raid on`, `/fuf news` (what's new in this version), `/fuf tools` (folds the raid tools bar; in combat only its handle folds at once), `/fuf unlock`, `/fuf lock`, `/fuf status`, `/fuf reset <frame|all>`, `/fuf set <scope> <setting> <value>`. For bug reports: `/fuf raiddebug` (missing raid groups or debuffs), `/fuf rangedebug` (range of your target)

## Notes
- Made for WoW: Forever only. It relies on Forever's API and will not load on other clients.
- Languages: English, German (Deutsch), Spanish (Español, also for Latin American clients), French (Français), Korean (한국어), Simplified Chinese (简体中文) and Traditional Chinese (繁體中文). The addon follows the game's language. Use the dropdown below the frame list to switch languages immediately. Other game languages use English.
- Corrections to the translations are very welcome on the [issue tracker](https://github.com/StephanRosin/forever-unit-frames/issues).
- Updating from 0.2.x: the settings backup in the "FUF Save" character macros is no longer needed. Settings found only there are moved to the normal saved settings once, then the addon deletes its own backup macros.

## Feedback
Found a bug or a Lua error, or have an idea? Write to **foreverwowui@gmail.com** or leave a comment here on CurseForge. Please mention the frame, the tab and the setting, and other addons involved.
