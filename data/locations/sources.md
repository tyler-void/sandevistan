# Teleport locations for the benchmark suite: sources

Compiled 2026-11-26.

**None of these coordinates has been tested in-game on this machine yet.**
- They are copied exactly from mod data files, with no estimates and no hand-typed numbers.
- A script generated the table below and `locations.txt` from the parsed source files. Values are rounded to 4 decimals.
- Treat a row as verified only after the benchmark mod has teleported there hands-free and logged the player position and the ground under it.

## Sources used

### 1. AMM (Appearance Menu Mod)

AMM, by MaximiliumM, is the most-used CET mod. Its built-in location list is the `locations` table in `db.sqlite3` (121 rows).
- Repo commit: `54272353d7e4` (2025-07-08).
- Last commit touching `db.sqlite3`: `c620e0fdff88` (2025-06-11, the AMM 2.12.5 release).
- File: https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3
- Read with `bun:sqlite`: `select loc_name,x,y,z,w,yaw from locations`.

**The yaw convention is confirmed from AMM's own source.**
- `Modules/tools.lua` line 1785, in `Tools:TeleportToLocation`, runs `Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), Vector4.new(loc.x, loc.y, loc.z, loc.w), EulerAngles.new(0, 0, loc.yaw))`.
- Saved yaw comes from `Game.GetPlayer():GetWorldYaw()` (line 1822).
- The yaw here is therefore exactly what our `Teleport(player, Vector4(x,y,z,1), EulerAngles(0,0,yaw))` call expects.

**Some AMM rows date from 1.x.**
- Many match the CET wiki's pre-2.0 teleport table digit for digit, for example "JigJig St - Hotel Room" and the "Arasaka Tower - *" rows.
- Rows for 2.0 content (Dogtown Apartment, Black Sapphire Stage, Cynosure Core) are 2.x by definition.

### 2. UALC (Ultimate AMM Locations Collection)

"Ultimate AMM Locations Collection (over 700)" is Nexus mod 11996, by Dinz.
- Uploaded 2024-01-02, in the game 2.1 era after Phantom Liberty. Last updated 2025-01-19 (v1.1).
- Each file is an AMM user-location JSON with fields `loc_name, x, y, z, w, yaw`.
- Nexus page: https://www.nexusmods.com/cyberpunk2077/mods/11996
- Contents were read from rfuzzo's Nexus script dump (rfuzzo is a WolvenKit developer), commit `c481633c7f9a`: https://github.com/rfuzzo/cyberpunk-nexus-script-dump/tree/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996
- 712 files were parsed. Two have invalid JSON and two have names too long for a Windows checkout; none of those four is used.

**Naming in UALC files:**
- `FT` marks a fast-travel terminal spot. These sit on public sidewalks by design, so they are the best candidates for "standing spot on walkable ground".
- `EXT` means exterior and `INT` means interior.
- Text in parentheses names the related quest. `(LOGCL)` is a credit to the source the location came from.

**District prefixes:**
- CC = City Center
- WB = Westbrook (JT = Japantown)
- WA = Watson (KB = Kabuki, LC = Little China, NS = Northside)
- PC-DG = Pacifica / Dogtown
- BL = Badlands
- HW = Heywood

### 3. Cross-check only (no rows taken from these)

- **CET wiki, "How To Teleport (Deprecated)" table**, 1.x era: https://wiki.redmodding.org/cyber-engine-tweaks/teleportation-locations-deprecated.md
  - It lists interiors only, and AMM has copies of its rows.
- **KhelNow console-command list** (article for patch 2.5): https://khelnow.com/gaming/cyberpunk-2077-cheat-codes-console-commands-list-update-2-5-202610
  - Its Afterlife entry is (-1455.068, 1010.975, 17.824).
- **Simple Location Manager preset**, by spuddeh: https://github.com/spuddeh/simple-location-manager/blob/HEAD/presets/apartments/files/SLM_AllApartments.txt
  - "V's Dogtown Apartment" is (-2237.869, -2555.823, 80.301, yaw -136.65).

## Cross-checks between independent sources

| Place | Source A | Source B | Agreement |
|---|---|---|---|
| Lizzie's Bar interior | AMM -1188.9163, 1566.1930, 22.9151 | UALC -1188.9163, 1566.1930, 22.9097 | identical x/y; z within 6 mm |
| Afterlife interior | AMM -1453.0498, 1016.6589, 16.5000 | UALC -1453.7111, 1016.4030, 16.5000; KhelNow -1455.068, 1010.975, 17.824 | 0.7 m (UALC); ~6 m (KhelNow) |
| Totentanz dancefloor | AMM -1720.9764, 2199.1025, 86.2116 | UALC -1732.2654, 2208.6218, 86.2116 | same floor height; spots 15 m apart |
| Jig-Jig Street joytoy (street level) | AMM -652.9160, 842.5656, 19.2744 | UALC "WB-JT JJ Female Joytoy" -653.4979, 842.7445, 19.2738 | 0.6 m |
| Corpo Plaza apartment street entrance | AMM -1599.9253, 345.7024, 8.1663 | UALC FT -1593.7523, 341.6348, 8.1848; UALC lobby -1601.3036, 351.0878, 8.2000 | same z; within ~7 m |
| Yucca (Badlands) | AMM -3922.4270, -6514.3799, 75.2952 | UALC "BL-SB-YC Yucca town" -3922.4270, -6514.3799, 75.2921 | identical x/y |
| Dogtown apartment (interior) | AMM -2240.0400, -2553.2844, 80.3010 | SLM -2237.869, -2555.823, 80.301 | 3.3 m |

Every other row has a **single source**: one UALC file. Those values are captured player positions, not estimates, but no second source confirms them.

## Candidate table

**Units:** yaw is in degrees, as returned by `GetWorldYaw()`.

**Patch:**
- "2.1-era" means the UALC files were captured before they were uploaded on 2024-01-02.
- The game is now on 2.5, and no source re-checked these rows after 2.1.
- 2.0 changed the city: Dogtown was walled off and Pacifica was reworked. The Pacifica/Dogtown rows were captured on 2.1, which is after that change.

| Category | id (locations.txt) | Name in source | x | y | z | yaw | Source + file/row | Patch | Notes |
|---|---|---|---|---|---|---|---|---|---|
| 1 Japantown | jp_jigjig_ft | WB FT Jig-Jig Street | -643.5856 | 889.1672 | 19.8031 | -166.1600 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB%20FT%20Jig-Jig%20Street.json) (UALC `WB FT Jig-Jig Street.json`) | 2.1-era (uploaded 2024-01-02) | Fast-travel terminal spot on Jig-Jig Street. Street level (z~19-20 agrees with the other Jig-Jig entries). |
| 1 Japantown | jp_jigjig_street | WB-JT Jig-Jig Street | -641.3923 | 858.1155 | 18.8521 | 97.2047 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB-JT%20Jig-Jig%20Street.json) (UALC `WB-JT Jig-Jig Street.json`) | 2.1-era (uploaded 2024-01-02) | Mid-street on Jig-Jig. Within ~3 m of the AMM 'JigJig St - Joytoy' row at the same height. |
| 1 Japantown | jp_jigjig_joytoy | JigJig St - Joytoy | -652.9160 | 842.5656 | 19.2744 | -111.6500 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `JigJig St - Joytoy`) | AMM db at 2.12.5 (2025-06); row age unknown | Street-level joytoy spot on Jig-Jig. Cross-checks UALC 'WB-JT JJ Female Joytoy' (-653.498, 842.745, 19.274), within 0.6 m. |
| 1 Japantown | jp_cherry_blossom_ft | WB FT Cherry Blossom Market | -705.3610 | 954.4720 | 12.0267 | -119.8652 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB%20FT%20Cherry%20Blossom%20Market.json) (UALC `WB FT Cherry Blossom Market.json`) | 2.1-era (uploaded 2024-01-02) | Cherry Blossom Market fast-travel spot. The market vendors (next row) are at z 11.4, ~1 m lower. |
| 1 Japantown | jp_cbm_junk_vendor | WB-JT CBM junk vendor | -674.2242 | 916.6514 | 11.4000 | 82.9186 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB-JT%20CBM%20junk%20vendor.json) (UALC `WB-JT CBM junk vendor.json`) | 2.1-era (uploaded 2024-01-02) | Inside the Cherry Blossom Market stalls (covered, open-air). |
| 1 Japantown | jp_sagan_diamond_ft | WB FT Sagan & Diamond | -716.2933 | 1280.1610 | 29.5855 | -129.0628 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB%20FT%20Sagan%20%26%20Diamond.json) (UALC `WB FT Sagan & Diamond.json`) | 2.1-era (uploaded 2024-01-02) | Japantown street FT point (north Japantown). |
| 1 Japantown | jp_west_ft | WB FT Japantown West | -837.0143 | 1338.4380 | 22.4513 | -179.7492 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB%20FT%20Japantown%20West.json) (UALC `WB FT Japantown West.json`) | 2.1-era (uploaded 2024-01-02) | Japantown street FT point. |
| 2 Corpo Plaza | cc_arasaka_tower_ft | CC FT Arasaka Tower | -1444.5825 | 36.3240 | 16.1331 | 1.0928 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Arasaka%20Tower.json) (UALC `CC FT Arasaka Tower.json`) | 2.1-era (uploaded 2024-01-02) | Fast-travel spot at street level by Arasaka Tower (z 16). |
| 2 Corpo Plaza | cc_arasaka_memorial_ext | CC-CP Arasaka Memorial EXT | -1639.5763 | 168.3776 | 7.7305 | -135.8845 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC-CP%20Arasaka%20Memorial%20EXT.json) (UALC `CC-CP Arasaka Memorial EXT.json`) | 2.1-era (uploaded 2024-01-02) | Outside the Arasaka memorial in Corpo Plaza, street level. |
| 2 Corpo Plaza | cc_corpo_plaza_ft | CC FT Corpo Plaza Apartment | -1593.7523 | 341.6348 | 8.1848 | 53.8726 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Corpo%20Plaza%20Apartment.json) (UALC `CC FT Corpo Plaza Apartment.json`) | 2.1-era (uploaded 2024-01-02) | Corpo Plaza FT point by V's Corpo Plaza apartment building. Cross-checks the AMM row (next) within ~7 m at the same z. |
| 2 Corpo Plaza | cc_corpo_plaza_apt_street | Corpo Plaza Apartment | -1599.9253 | 345.7024 | 8.1663 | 2.2500 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Corpo Plaza Apartment`) | AMM db at 2.12.5 (2025-06); row age unknown | AMM 'Corpo Plaza Apartment' is the street/lobby spot (z 8.17). The apartment interior is a separate row at z 49.2. |
| 2 Corpo Plaza | cc_halsey_mlk_ft | CC FT Halsey & MLK | -1755.0994 | 190.3789 | 16.6721 | -157.2119 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Halsey%20%26%20MLK.json) (UALC `CC FT Halsey & MLK.json`) | 2.1-era (uploaded 2024-01-02) | City Center street FT point near Corpo Plaza. |
| 3 City Center park | cc_memorial_park_seating | CC-CP Memorial Park seating area | -1542.0017 | -315.7942 | -4.5641 | 152.7021 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC-CP%20Memorial%20Park%20seating%20area.json) (UALC `CC-CP Memorial Park seating area.json`) | 2.1-era (uploaded 2024-01-02) | Seating area in the sunken plaza. The negative z is expected because the park sits below street grade. The source names it 'Memorial Park', but the park the game shows is Reconciliation Park (next row). |
| 3 City Center park | cc_reconciliation_park_ft | CC FT Reconciliation Park | -1623.0173 | -337.7793 | -13.8343 | -18.6893 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Reconciliation%20Park.json) (UALC `CC FT Reconciliation Park.json`) | 2.1-era (uploaded 2024-01-02) | Reconciliation Park FT point (z -13.8, sunken park). |
| 3 City Center park | cc_avante_vendor_ext | CC-CP Avante clothing vendor EXT | -1584.7605 | -289.1133 | -4.5104 | -35.9484 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC-CP%20Avante%20clothing%20vendor%20EXT.json) (UALC `CC-CP Avante clothing vendor EXT.json`) | 2.1-era (uploaded 2024-01-02) | Shop front on the park's sunken level (z -4.5), near the seating row. |
| 4 Indoor | in_lizzies_bar | WA-KB Lizzie's Bar INT | -1188.9163 | 1566.1930 | 22.9097 | -96.9100 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-KB%20Lizzie's%20Bar%20INT.json) (UALC `WA-KB Lizzie's Bar INT.json`) | 2.1-era (uploaded 2024-01-02) | Interior of Lizzie's Bar. The AMM row is the same x/y to 4 decimals, so two sources agree. |
| 4 Indoor | in_lizzies_bar_amm | Lizzie's Bar | -1188.9163 | 1566.1930 | 22.9151 | -94.3600 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Lizzie's Bar`) | AMM db at 2.12.5 (2025-06); row age unknown | Duplicate of the row above from AMM, kept as the cross-check. |
| 4 Indoor | in_afterlife | The Afterlife | -1453.0498 | 1016.6589 | 16.5000 | -138.5200 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `The Afterlife`) | AMM db at 2.12.5 (2025-06); row age unknown | Interior of the Afterlife. Three sources agree: UALC (next row) is within 0.7 m, and a KhelNow list gives (-1455.068, 1010.975, 17.824), within ~6 m. |
| 4 Indoor | in_afterlife_ualc | WA-LC Afterlife INT | -1453.7111 | 1016.4030 | 16.5000 | -126.4444 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-LC%20Afterlife%20INT.json) (UALC `WA-LC Afterlife INT.json`) | 2.1-era (uploaded 2024-01-02) | Cross-check for in_afterlife. |
| 4 Indoor | in_totentanz_dancefloor | Totentanz Club - Dancefloor | -1720.9764 | 2199.1025 | 86.2116 | -149.3100 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Totentanz Club - Dancefloor`) | AMM db at 2.12.5 (2025-06); row age unknown | Totentanz dance floor, a Maelstrom club in Northside. UALC (next row) is a different spot on the same floor (same z 86.2116, 15 m apart). The club is hostile if Maelstrom are aggressive; unknown on this save. |
| 4 Indoor | in_totentanz_dancefloor_ualc | WA-NS Totentanz dancefloor | -1732.2654 | 2208.6218 | 86.2116 | -149.2964 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-NS%20Totentanz%20dancefloor.json) (UALC `WA-NS Totentanz dancefloor.json`) | 2.1-era (uploaded 2024-01-02) | Cross-check for in_totentanz_dancefloor (same floor height). |
| 4 Indoor | in_riot_stage | Riot - Stage | -1638.7296 | 1035.2585 | 26.6514 | 171.2200 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Riot - Stage`) | AMM db at 2.12.5 (2025-06); row age unknown | Riot club stage, Little China. The interior may be closed or empty outside its quests; unverified on this save. |
| 4 Indoor | in_riot_ualc | WA-LC Riot INT (Violence) | -1600.5969 | 1050.8649 | 24.5964 | 84.6100 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-LC%20Riot%20INT%20(Violence).json) (UALC `WA-LC Riot INT (Violence).json`) | 2.1-era (uploaded 2024-01-02) | Riot interior at another spot (quest tag 'Violence'). |
| 4 Indoor | in_empathy_club | Empathy Club | -1632.2301 | 384.7499 | 7.6950 | -159.9687 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Empathy Club`) | AMM db at 2.12.5 (2025-06); row age unknown | Empathy club, Corpo Plaza (A Lack of Empathy). Whether it is open after the quest is unverified. |
| 4 Indoor | in_black_sapphire | PC-DG The Black Sapphire INT (Moxes at bar) | -1878.8926 | -2251.7500 | 439.7719 | -79.4620 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20The%20Black%20Sapphire%20INT%20(Moxes%20at%20bar).json) (UALC `PC-DG The Black Sapphire INT (Moxes at bar).json`) | 2.1-era (uploaded 2024-01-02) | Black Sapphire, Dogtown (Phantom Liberty, 2.0+ only). z 439.8 is the club atop the pyramid. Whether it is populated after the PL epilogue is unverified. |
| 5 Badlands | bl_rocky_ridge_ft | BL FT Rocky Ridge | 2529.7026 | -97.7842 | 81.6366 | -49.0644 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/BL%20FT%20Rocky%20Ridge.json) (UALC `BL FT Rocky Ridge.json`) | 2.1-era (uploaded 2024-01-02) | Badlands, Rocky Ridge FT point (open desert town). |
| 5 Badlands | bl_sunset_motel_ft | BL FT Sunset Motel | 1635.8188 | -731.4220 | 50.3534 | -166.1108 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/BL%20FT%20Sunset%20Motel.json) (UALC `BL FT Sunset Motel.json`) | 2.1-era (uploaded 2024-01-02) | Badlands, Sunset Motel FT point. |
| 5 Badlands | bl_sunset_motel_ext | BL-EW-RP Sunset Motel EXT | 1659.9304 | -769.4006 | 49.8717 | 136.3597 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/BL-EW-RP%20Sunset%20Motel%20EXT.json) (UALC `BL-EW-RP Sunset Motel EXT.json`) | 2.1-era (uploaded 2024-01-02) | Outside the Sunset Motel. |
| 5 Badlands | bl_biotechnica_protein_farm_ft | BL FT Protein Farm (Biotechnica) | -3482.4146 | -4176.8750 | 68.0042 | -126.7607 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/BL%20FT%20Protein%20Farm%20(Biotechnica).json) (UALC `BL FT Protein Farm (Biotechnica).json`) | 2.1-era (uploaded 2024-01-02) | Biotechnica Protein Farm FT point (south Badlands, Biotechnica Flats). |
| 5 Badlands | bl_yucca_desert | BL-SB-YC desert | -4200.0698 | -6664.4136 | 86.2504 | 88.5383 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/BL-SB-YC%20desert.json) (UALC `BL-SB-YC desert.json`) | 2.1-era (uploaded 2024-01-02) | Open desert near Yucca. The AMM 'Yucca' row (-3922.427, -6514.380, 75.295) matches UALC 'BL-SB-YC Yucca town' exactly, so the Yucca area has two sources. |
| 5 Badlands | bl_wind_farm | Wind Farm | 3810.4736 | -1560.9727 | 130.1068 | -11.5950 | [AMM](https://github.com/MaximiliumM/appearancemenumod/blob/54272353d7e4a5c85ab32248eff3c2d8d2541cd7/Release/bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceMenuMod/db.sqlite3) (AMM db.sqlite3 `locations` row `Wind Farm`) | AMM db at 2.12.5 (2025-06); row age unknown | Wind farm, east Badlands (AMM). |
| 6 Dogtown | dt_kress_st_ft | PC-DG FT Kress St | -2212.5017 | -2564.3638 | 16.5126 | 42.7299 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20FT%20Kress%20St.json) (UALC `PC-DG FT Kress St.json`) | 2.1-era (uploaded 2024-01-02) | Dogtown Kress Street FT point (2.0+/PL only). Near V's Dogtown apartment building (UALC 'V's Kress St hideout bldg EXT' -2240.12, -2579.32, 25.29). |
| 6 Dogtown | dt_golden_pacific_ft | PC-DG FT Golden Pacific | -1880.8705 | -2464.5625 | 35.6140 | -67.6134 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20FT%20Golden%20Pacific.json) (UALC `PC-DG FT Golden Pacific.json`) | 2.1-era (uploaded 2024-01-02) | Dogtown, Golden Pacific FT point (2.0+/PL). |
| 6 Dogtown | dt_eden_plaza | PC-DG Eden Plaza | -1693.0447 | -2513.2827 | 39.7115 | 39.7430 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20Eden%20Plaza.json) (UALC `PC-DG Eden Plaza.json`) | 2.1-era (uploaded 2024-01-02) | Dogtown Eden Plaza, the main market square: neon and crowds (2.0+/PL). |
| 6 Dogtown | dt_longshore_stacks_ft | PC-DG FT Longshore Stacks | -2401.4407 | -2695.3069 | 22.7792 | 41.3833 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20FT%20Longshore%20Stacks.json) (UALC `PC-DG FT Longshore Stacks.json`) | 2.1-era (uploaded 2024-01-02) | Dogtown Longshore Stacks FT point (2.0+/PL). |
| 6 Dogtown | dt_first_view | PC-DG Dogtown first view | -2246.0896 | -2573.0469 | 25.3119 | 168.2366 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/PC-DG%20Dogtown%20first%20view.json) (UALC `PC-DG Dogtown first view.json`) | 2.1-era (uploaded 2024-01-02) | Dogtown street spot by Kress St (2.0+/PL). |
| 7 Kabuki / Little China | kb_kabuki_market_ft | WA FT Kabuki Market | -1159.1266 | 2010.4639 | 12.0507 | 28.4883 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA%20FT%20Kabuki%20Market.json) (UALC `WA FT Kabuki Market.json`) | 2.1-era (uploaded 2024-01-02) | Kabuki market (roundabout) FT point. Dense crowd and neon. |
| 7 Kabuki / Little China | kb_roundabout_market | WA-KB Kabuki Roundabout Market | -1144.8407 | 2047.5074 | 11.9787 | 87.1971 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-KB%20Kabuki%20Roundabout%20Market.json) (UALC `WA-KB Kabuki Roundabout Market.json`) | 2.1-era (uploaded 2024-01-02) | Inside the Kabuki roundabout market, ~40 m from the FT point. |
| 7 Kabuki / Little China | kb_kabuki_central_ft | WA FT Kabuki Central | -1184.8351 | 1364.4104 | 20.3063 | -134.0491 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA%20FT%20Kabuki%20Central.json) (UALC `WA FT Kabuki Central.json`) | 2.1-era (uploaded 2024-01-02) | Kabuki Central FT point, near the No-Tell Motel and Hotel Raito. |
| 7 Kabuki / Little China | lc_bradbury_buran_ft | WA FT Bradbury & Buran | -1556.5029 | 1250.6943 | 19.0631 | -178.2475 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA%20FT%20Bradbury%20%26%20Buran.json) (UALC `WA FT Bradbury & Buran.json`) | 2.1-era (uploaded 2024-01-02) | Little China street FT point (by Misty's and Viktor's). |
| 7 Kabuki / Little China | lc_mistys_ext | WA-LC Misty's Esoterica EXT | -1553.9497 | 1186.9681 | 16.2316 | -52.0530 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WA-LC%20Misty's%20Esoterica%20EXT.json) (UALC `WA-LC Misty's Esoterica EXT.json`) | 2.1-era (uploaded 2024-01-02) | Outside Misty's Esoterica, Little China. |
| 8 Driving start | drv_downtown_central_ft | CC FT Downtown Central | -2116.7212 | 257.9753 | 7.8990 | 4.3915 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Downtown%20Central.json) (UALC `CC FT Downtown Central.json`) | 2.1-era (uploaded 2024-01-02) | City Center street FT point, used only as a road-side start. A straight route from it is NOT verified. |
| 8 Driving start | drv_skyline_republic_ft | CC FT Skyline & Republic | -2352.4424 | 436.5470 | 7.7312 | 175.2101 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/CC%20FT%20Skyline%20%26%20Republic.json) (UALC `CC FT Skyline & Republic.json`) | 2.1-era (uploaded 2024-01-02) | City Center (Downtown) road-side start. Route not verified. |
| 8 Driving start | drv_corporation_st_ft | HW FT Corporation St | -2405.7102 | -74.9399 | 8.1034 | -51.1851 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/HW%20FT%20Corporation%20St.json) (UALC `HW FT Corporation St.json`) | 2.1-era (uploaded 2024-01-02) | Corporation St (Heywood edge, west of City Center) road-side start. Route not verified. |
| 8 Driving start | drv_silk_road_west_ft | WB FT Silk Road West | -698.7438 | 402.0033 | 19.4259 | -35.5742 | [UALC](https://github.com/rfuzzo/cyberpunk-nexus-script-dump/blob/c481633c7f9a5195c77e0da59ad02f097d81df0b/mods/11996/UALC%20AMM%20Shares%20(json%20files)-11996-1-1-1704227206/WB%20FT%20Silk%20Road%20West.json) (UALC `WB FT Silk Road West.json`) | 2.1-era (uploaded 2024-01-02) | Japantown Silk Road road-side start. Route not verified. |

## Gaps and caveats

**Long straight driving road (category 8): only partly covered.**
- No source labels a route as a long straight avenue.
- The four `drv_*` rows are sourced road-side fast-travel spots in City Center, Heywood and Japantown. Nothing more.
- A fixed drive route (start, heading, end) still has to be measured in game, for example by logging positions from the mod while driving.
- Picking an end point from the map would be an estimate, so this file gives no route.

**"Memorial Park" is not a name in either source.**
- UALC "CC-CP Memorial Park seating area" sits in the sunken area next to "CC FT Reconciliation Park".
- In game, the City Center park is Reconciliation Park.

**No source names a Little China market.**
- The Little China rows are the Bradbury & Buran FT point and the outside of Misty's Esoterica.
- For a dense market crowd, use the Kabuki roundabout market rows.

**Indoor locations depend on quest state.**
- Teleporting puts V inside even if the doors are locked.
- Whether a club is open, populated and lit on this save (level-60 Corpo V, after the Phantom Liberty epilogue) is unknown until tested.
- Riot and Empathy are quest venues and may be empty after their quests.
- Totentanz depends on the player's standing with Maelstrom.
- Black Sapphire is Phantom Liberty content (2.0+).
- Lizzie's Bar and the Afterlife are normally open hub interiors after the main story.

**Dogtown exists only in Phantom Liberty (2.0+).**
- It is not in any 1.x data. Every `dt_*` row comes from the 2.1-era UALC set.
- UALC files Grand Imperial Mall under "PC" (Pacifica), not "PC-DG" (Dogtown), so it is not used as a Dogtown spot here.

**Z values are on the floor already.**
- They are recorded player positions, so teleporting to the exact z should leave V standing.
- Adding +0.5 to +1.0 m to z on teleport is a common safety habit, but no source here prescribes it.

**Other location mods found in rfuzzo's Nexus script dump:**
- Hidden Gems Locations on Map, Teleport Gateway System / V's Mansion Gateway, Gen Teleport Command, and GTA Travel.
- None has a named table of the street locations needed here, so none is used.

**Sources deliberately excluded:**
- Open2077/open77-resources and evengineer1ng/ncm-online contain Japantown coordinates, for example a street-food vendor at -651.212, 925.495, 9.390. Their origin is unclear: they are recent, generated-looking roleplay and racing projects. Not used.
- GitHub repos advertised as an "undetected cheat" or "mod menu" match the usual malware pattern, so they were not opened.
- No repository containing leaked CDPR source was used.
