# TankService

TankService saves three dungeon profiles per character in WoW Forever. Each profile has a dungeon selection, a playstyle, a short Group Finder note and a separate message for party chat.

## Install with WowUp

1. Select **WoW Forever** in WowUp. Open **Get Addons → Install from URL**.
2. Paste `https://github.com/hilman2/tankservice` and click **Import**, then **Install**.
3. Restart WoW and type `/tankservice`.

Use the [repository URL so WowUp can check for updates](https://wowup.io/guide/get-addons/overview). For manual installation, download the file ending in `-forever.zip` from the [latest release](https://github.com/hilman2/tankservice/releases/latest) and extract it into `_forever_/Interface/AddOns/`. TankService runs on its own.

## Ask the party about loot

Type `/tankservice party` to select the current profile's party message. Press **Ctrl+C**, open party chat with `/p` followed by a space, paste with **Ctrl+V** and press **Enter** when you're ready to send it.

> Is everyone okay with me taking greens and unneeded blues for tanking? I'll pass if anyone rolls Need.

Edit **Party message** to change the wording. **Select message** highlights your version for copying. You can do this while grouped, in combat or with Group Finder closed. TankService never sends a message for you.

## Prepare a dungeon listing

1. Type `/tankservice` and choose a profile.
2. Check the dungeons and choose a playstyle in Blizzard's Group Finder. Click **Save selection** in TankService.
3. Edit **Group Finder note** and **Party message** as needed. Text edits save automatically in the selected profile.
4. Click **Prepare as tank** to apply your saved selection, playstyle and tank role. Review the form, type your note and confirm the listing in Group Finder.

WoW [blocks pasting and automatic text entry in the Group Finder comment box](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Mainline/Blizzard_LFGVanilla_Listing.xml#L602-L618). Your note stays visible beside the form. Use `/tankservice text` to select it for copying elsewhere.

For later runs, `/tankservice 1`, `/tankservice 2` and `/tankservice 3` prepare the corresponding profile. If a saved dungeon is missing, check the level filter. TankService leaves active listings alone.
