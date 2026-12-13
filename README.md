# PIDZX Ultimate - ADB Pixel Mode

## Build
Upload the contents of this folder to the root of your GitHub repository. Run Actions > Build PIDZX ADB Pixel APK. Download artifact `PIDZX-ADB-Pixel-APK`.

## Required phone setup
1. Install Shizuku from https://shizuku.rikka.app/
2. Android 11+: enable Developer options and Wireless debugging.
3. Pair and start Shizuku using the instructions inside Shizuku.
4. Open PIDZX, tap Connect / Request Access, then grant permission.
5. Choose a resolution percentage and tap Apply Pixel Mode.
6. Use Restore Original Resolution to undo.

## Important
`wm size` changes the logical resolution of the entire Android display, not only Free Fire. It may cause UI/layout changes. It does not modify Free Fire textures, shaders, or internal rendering settings. Pixelated results depend on the game and device scaling. If PIDZX is removed while override is active, run `wm size reset` through Shizuku/ADB.
