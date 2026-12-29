# FAQ

### Why do some things look different in combat, or in dungeons and PvP?

WoW: Forever hides some values from addons in certain situations ("secret values"): the player's
health, a target's threat or class, combo points in PvP and more. Addons may still show them, but
may not compare or calculate with them. Forever Unit Frames always shows what the game allows, so a
few details are simpler then: a secret class token shows the class without its color, a secret
faction shows no PvP crest. Nothing breaks, and it all comes back as soon as the value is readable
again. Where the game itself can draw a secret value (health bars, aura borders, combo points), it
still shows in full.

### What if raid groups or debuffs are missing in a battleground?

Allow a few seconds after the loading screen for the roster to fill in. If you enter in combat,
WoW may delay layout changes until combat ends. Run `/fuf raiddebug` **before reloading**.
The two chat lines show how many raid members are visible, the active size profile, and how
many frames are tracking auras and have a debuff row enabled. They contain no player names.

In `/fuf raid`, check **Debuffs > Debuff row > Show the row** for the size shown by
`profile`. Each size has its own settings. Test mode uses sample icons for the size you are
editing. If the issue persists, include the battleground name and the two chat lines in your report.

### Why is a frame still bright when my spell is out of range?

Open `/fuf` and go to **General > Status > Range**. Friends default to **40 yards**.
To check a specific spell, choose **Spell** for friends or enemies and enter the name or ID of
a spell you know. A spell saved in **Yards** mode has no effect.

If WoW cannot check the spell or provide a reliable distance, the addon may fall back to the
broader group range check. A frame can stay bright when the distance is unknown.

While the issue is happening, target the unit and type `/fuf rangedebug`. To check a party or
raid slot directly, use `/fuf rangedebug party1` or `/fuf rangedebug raid2`, replacing the number
with the affected slot. Please include the output, your class, the spell and the affected frame
in your report.

### Click-casting (Clique) doesn't work

Every unit frame registers with click-casting addons through the common `ClickCastFrames` table
(since 0.15.2). If it still doesn't work, please report it with the addon's version; many addons
aren't built for WoW: Forever yet.

### Click-casting without another addon

The raid window's own click-casting (`/fuf raid` > General > Click-casting) also works on the unit
frames: player, pet, target, target of target, focus, the party and its pets, also while the raid frames are
switched off. Switch it in the unit frames' options on top of General > Click-casting (**Click-casting**), or
per frame on its Layout tab. With the default bindings nothing changes: left click targets, right
click opens the menu. While Clique is loaded, the automatic mode leaves the clicks to Clique.

### The menu on another click (to put a spell on the right click)

Choose **Open the menu** on a right click with modifiers, for example Ctrl-Alt-right, and put your spell on
the plain right click. Then move Blizzard's own "open menu" binding to the same click: Options >
Keybindings > Click Casting. Blizzard's click bindings come first, so without that step the modified
click does nothing. Other buttons than the right one cannot open the menu.

### A portrait shows a flat picture for a moment

With 3D portraits the 2D picture stands in while the game loads the 3D model, usually only for a
split second. If a unit has no 3D model at all, the 2D picture stays.

### Heals over time don't show as incoming heals

The client's incoming-heal information only covers heals being cast, not the ticks of heals over
time. Blizzard's own frames have the same limit.

### Where did an option go?

Each settings page lists every option with its place: tab, then section. For example *Name color in
bar texts* is on [[Text|Settings-Text]] > *Presentation*. The page names match the tabs in `/fuf`, and the
sidebar on the right lists them all. The search box at the top of `/fuf` finds any option by name.
In 0.40.0 a few moved: the threat bar to Status > *Threat* (with the threat glow), the shield watch to
the end of Bars, range and out-of-combat fading to Layout > *Visibility and fading*, the account's hidden
auras to General > Auras. Anchors, points, offsets and growth are folded under *Position and growth*.

### How do I get my frames back in place after a mistake?

`/fuf reset <frame>` resets one frame (player, target, targettarget, pet, focus, party),
`/fuf reset all` everything. Export your profile first (**Profiles**, the last entry of the list on the left) if you want to keep
a copy.

### Where are Blizzard's own frames?

Blizzard's player, target, focus, pet and party frames are hidden while ours are on. To use
Blizzard's frame for one of them, switch ours off on its **Layout** tab (*Enabled*) and `/reload`.

### A player I put on my tanks or favorites does not show

The panels change their lists only out of combat: someone added during a fight shows after it. The
name has to be written as the game writes it in your group (upper and lower case of the name do not
matter: "bob" becomes "Bob"); only a player from another realm as *Name-Realm*, the realm spelled as
the game spells it. Right-clicking the player's cell puts the name there for you. And the panel itself has
to be switched on for the raid size you are in (**Special panels** tab).

### Where is Blizzard's raid manager?

It is hidden with Blizzard's raid frames. The raid tools bar (**Tools** tab of `/fuf raid`) does its
work: the handle on the right edge of the raid panel folds it out. Tools only the leader and
assistants may use show for them only.

### Lua error in a raid?

Type `/fuf raid off` and then `/reload`: our raid frames are off, none of their code runs, and
Blizzard's raid frames are back. `/fuf raid on` switches them on again. Please report the error (below).

### I found a bug or have an idea

**Reporting bugs:** write to **foreverwowui@gmail.com** (the address is also at the bottom of the
What's New window, `/fuf news`), comment on CurseForge or open an issue on GitHub. The more exact the
better: which frame, which tab and setting, what you expected, the Lua error's text, and other addons
involved.

### How can I see my frames while changing their size?

In `/fuf` and `/fuf raid`, drag a settings slider. The window fades while the active row and
title bar stay readable. The slider beside the search box sets the opacity during a drag
(30% by default, 100% to turn fading off). Each window remembers its own setting.

Use the square button to switch between compact and automatic sizing. The text stays the
same size. On a small screen the two sizes may already match. Click **−** to keep just
the title bar, then **+** to return to the same page. Minimizing keeps the raid preview
running. You can also drag the window partway off either side or the bottom of the screen.
Grab the gold rim at the top to bring it back.

### Finding a setting

Both options windows (`/fuf` and `/fuf raid`) have a search box in their title bar. Type part of a setting's name or hint: a click on a result (Enter: the first) opens its page with the setting in view. In `/fuf` it looks through the page you are on, General and the other frames; in `/fuf raid` through General and the size you are editing.
