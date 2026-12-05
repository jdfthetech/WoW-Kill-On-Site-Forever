# Kill On Site Forever

For World of Warcraft: Forever 1.60.1 (interface 16001).

## Install

1. Exit the game.
2. Extract the zip into `World of Warcraft/_forever_/Interface/AddOns/`. The TOC should end up at `Interface/AddOns/KillOnSiteForever/KillOnSiteForever.toc`. Use your Forever client’s folder if it has a different name.
3. Start the game and enable **Kill On Site Forever** on the AddOns screen.

## In game

- Click the minimap icon or type `/KOSF` to open **Kill On Site List**. Left-click and drag the button around the minimap edge to move it. The addon remembers its position.
- Enter a **First name** and **Last name** at the top and click **Add**. Use **Remove** on an entry to delete it. Each character has its own list. If you are upgrading from an account-wide list, each character starts with a copy of your old entries on first login.
- Right-click an opposite-faction player’s target portrait and select **Kill On Site**.
- In the Combat Log tab, right-click the player’s clickable name. **Kill On Site** appears when the stock link menu supplies a readable player GUID and the addon can verify the full name and opposing faction. If the menu does not offer it, use the portrait or enter the name manually.
- With nameplates off, select a listed character to see the marker on the target portrait, or hover over them to see it beside your cursor. The addon leaves your game’s nameplate settings alone.
- For overhead markers in the game world,(icons over enemies head) enable enemy nameplates in WoW (default key **V**) and keep **Show Enemy Target** checked. The client must expose a character’s full name for the addon to match them to the list.
- Check **Hide nameplate bars** in **Kill On Site List** to hide the standard bars while keeping player names, enemy NPC names, and player markers visible. Hostile NPC and player names appear red while this option is on. Uncheck it to restore the bars and normal name colors.
- Use **Show Enemy Target** to toggle the overhead, portrait, and cursor indicators. Use **Background opacity** to adjust the list window’s background from 0% to 100%.
- Use **Marker icon**, above the character import section, to choose the gold, white, or red target, poop emoji, sad face, or clown emoji. The preview, list header, minimap button, and player markers update as soon as you select an icon. Your selection is saved across characters on the account.
- Type `/KOSF_minimapicon` or `/KOSF_mapbutton` to hide or show the minimap button. The slash command for opening the list works either way.

## Import and export

- To import from an alt, log in to that character once with the addon installed. On the destination character, open `/KOSF` (or the icon in the minimap), use the arrow buttons below the list to find the alt, and click **Import selected**. Only saved lists on the same ruleset and region appear.
- To share a list, use the arrows to select **This character** or an eligible alt, then click **Export text**. Copy the selected code from the panel on the left. The recipient opens **Import text**, pastes the complete code, and clicks **Import list**.
- Imports merge into your current character's list and skip names already on it.

## Saved data and artwork

The game writes changes on `/reload`, logout, or a normal exit to `WTF/Account/<account>/SavedVariables/KillOnSiteForever.lua`.

The default gold target reticle is `KillOnSiteForever/Media/Icon.tga`. The five optional designs are `icon1.tga` through `icon5.tga` in the same folder. To use your own artwork, replace one of these files with a square, transparent, 32-bit TGA and restart the game. A 64×64 texture works well.
