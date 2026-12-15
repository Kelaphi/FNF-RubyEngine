![RubyEngineBanner](docs/img/RubyEngineBanner.png)

Ruby Engine is a Friday Night Funkin' engine (fork of Psych Engine 0.7.3) that supports up to 30k charts and more editors.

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
* 1 to 30 keys per side
* Player and opponent keys count can differ (I got that idea from triple trouble)

## Engine Settings
![Engine Settings menu](docs/img/enginesettings.png)
Press **8** on the main menu to customize the engine without touching the source, with a live preview.
* Window title, application icon and intro text
* Title screen logo and logo animation, and GF and "Press Enter" positioning
* Main menu alignment, scroll direction, spacing and select animation
* Remove built-in menu buttons or add custom ones

## Custom Menu Editor
![Custom Menu Editor](docs/img/custommenueditor.png)
Create your own menus under **Engine Settings > Custom Menus**. Menus are saved in `data/custommenus/<name>.json` for your mod (or `mods/data`).
* You can add images, text, shapes and buttons and customize them (colors, fonts, outlines, round edges and more)
* Buttons can be used to enter a state, play a song/week, go into Freeplay category, launch other custom menus/web pages
* Select by clicking, move with dragging, resize by dragging the handles, select multiple objects with box selection
* Grid snapping, layers, copy-paste, undo and redo
* Press **F5** to test menu without exiting editor
* Choose one of your menus to replace main menu

## Freeplay Editor
![Freeplay Editor](docs/img/freeplayeditor.png)
* Position the song list, score box and bottom bar anywhere
* Group songs in text or image categories
* Add your own images and text

## Modchart Editor
![Modchart Editor](docs/img/modcharteditor.png)
* Move, rotate and fade strums on a timeline
* Add wave, scroll and bounce effects
* Playtest the unfinished work and save it as Lua

## Stage Editor
![Stage Editor](docs/img/stageeditor.png)
* Put characters and sprites where you want
* Load pre-existing stages, including the base game ones
* Export the stage `.json` and `.lua` files for you

## Chart and Character Editor additions
* Keycount setting for each side
* Upload `Inst.ogg`, `Voices.ogg` and character spritesheets directly from the editors
* Note Spam tool for filling a lane with equally spaced notes (thank you, Jordan Santiago)
* Copy the notes from only the player or opponent of a section, and even swap them
* Composer name, that would be displayed on screen during the song

## New note types
* **Poison Note**: hitting it will hurt you
* **Warning Note**: you have to hit it, missing it will kill you
* **Kill Note**: hitting it will kill you

## Gameplay and performance
* Notes are created when needed, and plain notes are recycled
* Decide which statistics to display on the HUD, including notes hit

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
