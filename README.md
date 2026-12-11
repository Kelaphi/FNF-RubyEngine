![RubyEngineBanner](docs/img/RubyEngineBanner.png)

Ruby Engine is a Friday Night Funkin' engine (fork of Psych Engine 0.7.3), with up to 30k charts, more editors and more technical engine settings.

## Installation:

Refer to [the Build Instructions](./BUILDING.md)

## Customization:

if you wish to disable things like *Lua Scripts* or *Video Cutscenes*, you can read over to `Project.xml`

inside `Project.xml`, you will find several variables to customize Ruby Engine to your liking

to start you off, disabling Videos should be simple, simply Delete the line `"VIDEOS_ALLOWED"` or comment it out by wrapping the line in XML-like comments, like this `<!-- YOUR_LINE_HERE -->`

same goes for *Lua Scripts*, comment out or delete the line with `LUA_ALLOWED`, this and other customization options are all available within the `Project.xml` file

_____________________________________

# Features of Ruby Engine

## Extra Keys
![Extra Keys gameplay](docs/img/extrakeys.png)
* Anywhere from 1 to 30 keys per side
* The player and opponent can have different key counts (got this idea from triple trouble)

## Engine Settings
![Engine Settings menu](docs/img/enginesettings.png)

Press **8** on the main menu to customize the engine without touching the source, with a live preview.
* Window title, app icon and intro text
* Title screen logo and logo animation, plus GF and "Press Enter" placement
* Main menu alignment, scroll direction, spacing and select animation
* Hide built-in menu buttons or add your own

## Freeplay Editor
![Freeplay Editor](docs/img/freeplayeditor.png)
* Move the song list, score box and bottom bar wherever you want
* Sort songs into text or image categories
* Add your own images and text

## Modchart Editor
![Modchart Editor](docs/img/modcharteditor.png)
* Move, rotate and fade strums on a timeline
* Add wave, scroll and bounce effects
* Playtest unsaved work and export it as Lua

## Stage Editor
![Stage Editor](docs/img/stageeditor.png)
* Drag characters and sprites into place
* Load existing stages, including the base game ones
* Exports the stage `.json` and `.lua` for you

## Chart and Character Editor additions
* Set the key count for each side
* Upload `Inst.ogg`, `Voices.ogg` and character spritesheets from inside the editors
* Note spam tool for filling a lane with evenly spaced notes (special thanks to Jordan Santiago)
* Copy only the player or opponent notes of a section, or swap their sides
* Add a composer name, shown on screen during the song

## New note types
* **Poison Note:** hitting it hurts you
* **Warning Note:** you have to hit it, missing it kills you
* **Kill Note:** hitting it kills you

## Gameplay and performance
* Notes are only created right before they appear, and plain notes get reused
* Choose which stats show on the HUD, including notes hit

_____________________________________

## Credits:
* Kelaphi - Programmer

## Special Thanks:
* Shadow Mario - Psych Programmer
* Riveren - Psych Artist
* bbpanzu - Ex-Psych Programmer
* Yoshubs - Ex-Psych Programmer
* SqirraRNG - Crash Handler and Base code for Chart Editor's Waveform
* KadeDev - Fixed some cool stuff on Chart Editor and other PRs
* iFlicky - Composer of Psync and Tea Time, also made the Dialogue Sounds
* PolybiusProxy - .MP4 Video Loader Library (hxCodec)
* Keoiki - Psych Note Splash Animations
* Smokey - Sprite Atlas Support
* Nebula the Zorua - some Lua reworks
* superpowers04 - LUA JIT Fork
