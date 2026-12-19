# TankService

Pick dungeons, choose a playstyle and edit your loot agreement in one window in WoW Forever. TankService saves three profiles per character. Each has a Group Finder note and a separate message for party chat.

## Install with WowUp

1. Select **WoW Forever** in WowUp. Open **Get Addons → Install from URL**.
2. Paste `https://github.com/hilman2/tankservice` and click **Import**, then **Install**.
3. Restart WoW. Click the shield on the minimap or type `/tankservice`.

Use the [repository URL so WowUp can check for updates](https://wowup.io/guide/get-addons/overview). For manual installation, download the file ending in `-forever.zip` from the [latest release](https://github.com/hilman2/tankservice/releases/latest) and extract it into `_forever_/Interface/AddOns/`. TankService runs on its own.

## Prepare a dungeon listing

1. Left-click the minimap shield. Choose a profile at the top and give it a name.
2. Search for a dungeon and click its row to select it. **Selected** shows only your picks. Orange names indicate a level filter or a missing dungeon. Hover for details.
3. Choose a playstyle and edit the two messages. Changes save automatically. To reuse an existing selection and playstyle, click **Import from Group Finder**.
4. Click **Prepare as tank** to replace the dungeon selection in Group Finder. TankService switches to a compact view beside the form. Review your selection, type the note and confirm the listing yourself. **Edit profiles** returns to the full window.

WoW [blocks pasting and automatic text entry in the Group Finder comment box](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Mainline/Blizzard_LFGVanilla_Listing.xml#L602-L618). Use **Select note** or `/tankservice text` to highlight the note for copying elsewhere.

For later runs, `/tankservice 1`, `/tankservice 2` and `/tankservice 3` prepare the corresponding profile. If a dungeon is filtered out, check the suggested level setting in Group Finder. TankService leaves active listings alone.

## Ask the party about loot

Right-click the minimap shield or type `/tankservice party` to select your party message. Press **Ctrl+C**, open party chat with `/p` followed by a space, paste with **Ctrl+V** and press **Enter** when you're ready to send it.

> Is everyone okay with me taking greens and unneeded blues for tanking? I'll pass if anyone rolls Need.

Edit **Party message** to change the wording. **Select message** highlights your version for copying. You can do this while grouped, in combat or with Group Finder closed. TankService never sends a message for you.

Drag the shield to move it around the minimap. Drag the window by its title and use **Esc** to close it.
