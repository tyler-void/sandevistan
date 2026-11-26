# Partly invalid run: read this before using the data

- **Location 1 (`start_save`) is valid**: 10 variants × 2 passes at the save spot, with VRAM telemetry.
- **Location 2 (`jp_jigjig_street`) is INVALID**: the long single teleport triggered a blocking "PRESS SPACE TO CONTINUE" loading screen. Its blocks measured that black screen at about 50 fps (proof: `logs/sweeps/sweep-20261126-021132/p0_002_world_jp_jigjig_street.png`; the user also sent a photo).
- The run was stopped deliberately at 02:23 once this was seen (game closed, UserSettings restored by the runner).
- Fix (directive 38): hop travel with a loading-screen guard in `sweep.lua`. Never measure while a loading screen is up.
