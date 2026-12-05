# Custom ID6 Apps: quick start

Nine native apps for the BMW NBT Evo ID6 head unit, installed with the **ID6 App Installer** for Windows x64
(it needs Microsoft WebView2, which Windows 10 and 11 already have).

| App | What it does |
| --- | --- |
| MBoost | Nine live engine gauges, bar or dial style, metric or imperial units, optional alerts. |
| MShift | Rev bar with a shift light (5,500-7,000 rpm), speed, current gear (1-8, P, R, N) and gear-change point. |
| MHDLive | MHD map, exhaust and cooling controls on one full-screen page, with what the engine reports back. |
| MCodes | Engine (DME) fault codes: read and clear (fault titles only in release builds; a source build shows "Description unavailable"). Battery voltage and exhaust-flap control. |
| MStrobe | Exterior light patterns and lamp tests. No Park or speed check in this build: off-road use only. |
| MTemps | Oil, coolant and gearbox temperatures with a warm-up guide. |
| MLaunch | Acceleration timer, mph or km/h modes, with a start tree, split, peak speed, gap to best and saved records. |
| MTools | Snow, rain or meteor effects over iDrive, your own car picture in My Vehicle, Restart iDrive. |
| Airplay | Your iPhone's screen with sound on iDrive (Screen Mirroring). Needs wireless CarPlay and an iPhone on the car's CarPlay Wi-Fi. |

## Airplay

1. Your iPhone must be on the car's **CarPlay Wi-Fi** (wireless CarPlay is required).
2. iDrive: **My Vehicle → Airplay** (the car only shows up while this page is open).
3. iPhone: **Control Centre → Screen Mirroring → BMW iDrive**.

Tested on `NBTevo_V20153I` with one iPhone; wireless CarPlay is needed. If CarPlay's picture is frozen the first
time you open it after mirroring, press **MENU**, then open **CarPlay** again. On `NBTevo_V20153I` the app does
this for you (four other iDrive builds are recognised but not yet car-tested).

## Language

After SSH inspection, the installer checks the head unit's read-only QNX locale/environment settings. If the unit
reports a supported locale, the Windows installer UI switches to that language and saves it as the preferred UI
language. If the head unit does not expose a locale, the installer keeps its saved language (or the Windows/browser
language on first launch). This probe does not change the vehicle's iDrive language.

This locale signal is not guaranteed to match the language selected in the iDrive menus: some BMW firmware builds
do not expose that user setting through QNX locale files. The nine native in-car apps are separately built payloads;
this installer-side change does not translate hard-coded text inside those binaries. Their full localization
requires app-specific source/resource support and testing on the target head unit.

## Connect and install

1. Park, switch on the ignition and let iDrive start. Connect the computer to the OBD port with a wired ENET
   cable.
2. Enable temporary SSH on the head unit.
3. Open `ID6 App Installer.exe` and press **Find car**. Enter the SSH password and check the SSH fingerprint
   before you trust it.
4. Type the **iDrive version** exactly as iDrive shows it (for example `NBTevo_N18092I`; it ends in a letter) and
   pick the **iDrive display resolution**. Both are required. Then press **Check compatibility**.
5. Tick the apps you want and press **Install**. Keep iDrive on and the cable connected until it finishes, and
   note the backup path it reports.
6. When the installer says the files are verified, restart iDrive with the volume knob (or MTools > Restart iDrive
   later) and open the apps from **My Vehicle**.

**Uninstall** removes the selected apps (or all of them) and keeps a backup on the car. **Delete backups** clears
old backups when you no longer need them.

## When something does not work

- **A gauge shows "--":** that reading is not available on this car, the engine is off, or the car could not be
  reached. Most apps read the engine through the ENET cable; with no cable they try the car's internal MOST
  network instead.
- **Pull diagnostics** collects read-only reports (system, app logs, transport events, MCodes replies, MStrobe
  lighting module checks) into a folder on the computer. Nothing on the car is changed.
- If an install stops part-way, run it again: the installer recovers from its own backup. Use **Clear lock and
  install** only when it offers it and no other installer is open.

## Safety

Install and test parked. MStrobe, MHDLive and the MCodes flap control change how the car behaves; check your local
rules before using them on the road. You use this software at your own risk.

## Building

Build and packaging steps are in [docs/BUILD.md](docs/BUILD.md). Licence: [MIT](LICENSE).


### Root SSH password handling

When **Remember connection** is enabled, the installer restores the saved Root SSH password into the password-type field on the next launch. The field remains masked by the WebView password control (the actual password is used for SSH; the mask is display-only). The saved password is protected with Windows DPAPI for the current Windows user and is not stored in plaintext or embedded in the GitHub source. Uncheck **Remember connection** to clear the saved connection credentials. If no password has been saved, enter it once and keep **Remember connection** enabled when running an installer action.
