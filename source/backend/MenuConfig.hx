package backend;

import backend.FreeplayLayout.FreeplayLayoutFile;

/**
 * Main menu layout stuff from EngineSettingsState, all the button bullshit lives here
 *
 * Custom buttons get saved as "image|action|target":
 * image is a file in images/mainmenu (no .png),
 * action is state / song / week / category / menu / url (see actionTypes), target depends on the action.
 *
 * Their id is "custom:<image>". Can be a PNG, or PNG + XML (any animation names work, "<image> basic" and
 * "<image> white" or idle / selected are picked first), "menu_<image>" works too
**/
typedef CustomButton =
{
	var image:String;
	var action:String;
	var target:String;
}

/**
 * Logo from mods/images/logos
 * scale makes it as big as logoBumpin, content* is the part of the image you can actually see
**/
typedef LogoInfo =
{
	var key:String;
	var sheet:Bool;
	var prefix:String;
	var scale:Float;
	var contentX:Float;
	var contentY:Float;
	var contentW:Float;
	var contentH:Float;
}

class MenuConfig
{
	public static var builtinButtons:Array<String> = [
		'story_mode',
		'freeplay',
		#if MODS_ALLOWED 'mods', #end
		'credits',
		#if !switch 'donate', #end
		'options'
	];

	public static var stateTargets:Array<String> = [
		'story_mode',
		'freeplay',
		#if MODS_ALLOWED 'mods', #end
		'credits',
		'options'
	];

	public static function prettyName(id:String):String
	{
		if(isCustom(id)) return 'Custom ' + sanitize(id.substr(7));
		return switch(id)
		{
			case 'story_mode': 'Story Mode';
			case 'freeplay': 'Freeplay';
			case 'mods': 'Mods';
			case 'credits': 'Credits';
			case 'donate': 'Donate';
			case 'options': 'Options';
			default: sanitize(id);
		}
	}

	// Alphabet only does letters and numbers, no fancy characters, sorry
	public static function sanitize(s:String):String
	{
		var out:String = ~/[^A-Za-z0-9 ]/g.replace(s, ' ');
		return out.trim();
	}

	inline public static function isCustom(id:String):Bool
		return id.startsWith('custom:');

	public static function encode(b:CustomButton):String
		return b.image + '|' + b.action + '|' + b.target;

	public static function decode(s:String):CustomButton
	{
		var parts:Array<String> = s.split('|');
		if(parts.length < 2 || parts[0].length < 1) return null;
		var action:String = actionTypes.contains(parts[1]) ? parts[1] : 'state';
		var target:String = parts.length > 2 ? parts.slice(2).join('|') : '';
		return {image: parts[0], action: action, target: target};
	}

	// shit a button can do (works in custom menus too)
	// state = any state from stateIds, song = "name" or "name|Difficulty", week = week file name,
	// category = Freeplay category name, menu = custom menu name, url = web link
	public static var actionTypes:Array<String> = ['state', 'song', 'week', 'category', 'menu', 'url'];

	public static function actionName(a:String):String
	{
		return switch(a)
		{
			case 'state': 'Open A Menu / State';
			case 'song': 'Play A Song';
			case 'week': 'Play A Week';
			case 'category': 'Open A Freeplay Category';
			case 'menu': 'Open A Custom Menu';
			case 'url': 'Open A Link';
			default: a;
		}
	}

	// every state a button can open, name -> label
	public static var stateIds:Array<String> = [
		'story_mode', 'freeplay', #if MODS_ALLOWED 'mods', #end #if ACHIEVEMENTS_ALLOWED 'awards', #end
		'credits', 'options', 'main_menu', 'title', 'engine_settings',
		'master_editor', 'week_editor', 'stage_editor', 'freeplay_editor'
	];

	public static function stateLabel(id:String):String
	{
		return switch(id)
		{
			case 'story_mode': 'Story Mode';
			case 'freeplay': 'Freeplay';
			case 'mods': 'Mods';
			case 'awards': 'Awards';
			case 'credits': 'Credits';
			case 'options': 'Options';
			case 'main_menu': 'Main Menu';
			case 'title': 'Title Screen';
			case 'engine_settings': 'Engine Settings';
			case 'master_editor': 'Editors Menu';
			case 'week_editor': 'Week Editor';
			case 'stage_editor': 'Stage Editor';
			case 'freeplay_editor': 'Freeplay Editor';
			default: sanitize(id);
		}
	}

	// Makes the state from an id in stateIds. A class name (states.MyState) works too if
	// the class has an empty constructor and actually got compiled in, otherwise it's not happening
	public static function makeState(id:String):flixel.FlxState
	{
		switch(id)
		{
			case 'story_mode': return new states.StoryMenuState();
			case 'freeplay': return new states.FreeplayState();
			#if MODS_ALLOWED
			case 'mods': return new states.ModsMenuState();
			#end
			#if ACHIEVEMENTS_ALLOWED
			case 'awards': return new states.AchievementsMenuState();
			#end
			case 'credits': return new states.CreditsState();
			case 'options':
				options.OptionsState.onPlayState = false;
				if(PlayState.SONG != null)
				{
					PlayState.SONG.arrowSkin = null;
					PlayState.SONG.splashSkin = null;
					PlayState.stageUI = 'normal';
				}
				return new options.OptionsState();
			case 'main_menu': return new states.MainMenuState();
			case 'title': return new states.TitleState();
			case 'engine_settings': return new states.EngineSettingsState();
			case 'master_editor': return new states.editors.MasterEditorMenu();
			case 'week_editor': return new states.editors.WeekEditorState();
			case 'stage_editor': return new states.editors.StageEditorState();
			case 'freeplay_editor': return new states.editors.FreeplayEditorState();
			default:
		}

		for(name in [id, 'states.' + id])
		{
			var cls:Class<Dynamic> = Type.resolveClass(name);
			if(cls != null)
			{
				try
				{
					var inst:Dynamic = Type.createInstance(cls, []);
					if(Std.isOfType(inst, flixel.FlxState)) return cast inst;
				}
				catch(e:Dynamic) { trace('Could not create state $name: $e'); }
			}
		}
		return null;
	}

	// whatever the last run() error was, so menus can yell about it
	public static var lastError:String = '';

	/**
	 * Does whatever the button says. Returns true if something got opened (url counts too)
	 * `fromMenu` is the custom menu it started from, so "Back" in a sub menu actually goes back
	**/
	public static function run(action:String, target:String):Bool
	{
		lastError = '';
		target = (target == null) ? '' : target.trim();
		switch(action)
		{
			case 'url':
				if(target.length < 1) { lastError = 'This button has no link.'; return false; }
				CoolUtil.browserLoad(target);
				return true;

			case 'song':
				return playSong(target);

			case 'week':
				return playWeek(target);

			case 'category':
				if(target.length < 1) { lastError = 'This button has no category.'; return false; }
				states.FreeplayState.startCategory = target;
				MusicBeatState.switchState(new states.FreeplayState());
				return true;

			case 'menu':
				if(target.length < 1 || !CustomMenu.exists(target))
				{
					lastError = 'Could not find the custom menu "' + target + '".';
					return false;
				}
				MusicBeatState.switchState(new states.CustomMenuState(target));
				return true;

			default: // state
				var state:flixel.FlxState = target.length > 0 ? makeState(target) : null;
				if(state == null)
				{
					lastError = 'Could not open "' + target + '".';
					return false;
				}
				MusicBeatState.switchState(state);
				return true;
		}
	}

	// splits "song-name" or "song-name|Hard", whichever you gave it
	public static function playSong(target:String):Bool
	{
		var parts:Array<String> = target.split('|');
		var song:String = parts[0].trim();
		var diff:String = parts.length > 1 ? parts[1].trim() : '';
		if(song.length < 1) { lastError = 'This button has no song.'; return false; }

		var found:WeekData = null;
		WeekData.reloadWeekFiles(false);
		for(wn in WeekData.weeksList)
		{
			var w:WeekData = WeekData.weeksLoaded.get(wn);
			if(w == null) continue;
			for(s in w.songs)
				if(FreeplayLayout.sameSong(s[0], song)) { found = w; break; }
			if(found != null) break;
		}

		if(found != null)
		{
			WeekData.setDirectoryFromWeek(found);
			Difficulty.loadFromWeek(found);
		}
		else Difficulty.resetList();

		var idx:Int = -1;
		for(i in 0...Difficulty.list.length)
			if(Difficulty.list[i].toLowerCase() == diff.toLowerCase()) { idx = i; break; }
		if(idx < 0) idx = Difficulty.list.indexOf(Difficulty.getDefault());
		if(idx < 0) idx = 0;

		var songPath:String = Paths.formatToSongPath(song);
		try
		{
			PlayState.SONG = Song.loadFromJson(Highscore.formatSong(songPath, idx), songPath);
			PlayState.isStoryMode = false;
			PlayState.storyDifficulty = idx;
		}
		catch(e:Dynamic)
		{
			lastError = 'Could not load the chart for "' + song + '".';
			trace('Menu button song error: $e');
			return false;
		}

		LoadingState.loadAndSwitchState(new PlayState());
		if(FlxG.sound.music != null) FlxG.sound.music.volume = 0;
		states.FreeplayState.destroyFreeplayVocals();
		#if (MODS_ALLOWED && DISCORD_ALLOWED)
		DiscordClient.loadModRPC();
		#end
		return true;
	}

	public static function playWeek(weekName:String):Bool
	{
		if(weekName.length < 1) { lastError = 'This button has no week.'; return false; }

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		var w:WeekData = WeekData.weeksLoaded.get(weekName);
		if(w == null)
		{
			PlayState.isStoryMode = false;
			lastError = 'Could not find the week "' + weekName + '".';
			return false;
		}

		var songArray:Array<String> = [for(s in w.songs) s[0]];
		if(songArray.length < 1) { lastError = 'This week has no songs.'; return false; }

		WeekData.setDirectoryFromWeek(w);
		Difficulty.loadFromWeek(w);
		var idx:Int = ClientPrefs.data.storyLockDifficulty ? 0 : Difficulty.list.indexOf(Difficulty.getDefault());
		if(idx < 0) idx = 0;
		var diffic:String = Difficulty.getFilePath(idx);
		if(diffic == null) diffic = '';

		try
		{
			PlayState.storyPlaylist = songArray;
			PlayState.storyDifficulty = idx;
			PlayState.SONG = Song.loadFromJson(songArray[0].toLowerCase() + diffic, songArray[0].toLowerCase());
			PlayState.campaignScore = 0;
			PlayState.campaignMisses = 0;
		}
		catch(e:Dynamic)
		{
			PlayState.isStoryMode = false;
			lastError = 'Could not load the chart for "' + songArray[0] + '".';
			trace('Menu button week error: $e');
			return false;
		}

		LoadingState.loadAndSwitchState(new PlayState(), true);
		states.FreeplayState.destroyFreeplayVocals();
		#if (MODS_ALLOWED && DISCORD_ALLOWED)
		DiscordClient.loadModRPC();
		#end
		return true;
	}

	// names for the target pickers (Engine Settings + menu editor)

	public static function listSongs():Array<String>
	{
		var out:Array<String> = [];
		WeekData.reloadWeekFiles(false);
		for(wn in WeekData.weeksList)
		{
			var w:WeekData = WeekData.weeksLoaded.get(wn);
			if(w == null) continue;
			for(s in w.songs)
				if(!out.contains(s[0])) out.push(s[0]);
		}
		Mods.loadTopMod();
		return out;
	}

	public static function listWeeks():Array<String>
	{
		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		var out:Array<String> = [for(wn in WeekData.weeksList) wn];
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);
		Mods.loadTopMod();
		return out;
	}

	public static function listCategories():Array<String>
	{
		var out:Array<String> = [];
		var layout:FreeplayLayoutFile = FreeplayLayout.load();
		if(layout != null)
			for(c in layout.categories)
				if(!out.contains(c.name)) out.push(c.name);
		return out;
	}

	// what you can pick as a target, depends on the action
	public static function listTargets(action:String):Array<String>
	{
		return switch(action)
		{
			case 'song': listSongs();
			case 'week': listWeeks();
			case 'category': listCategories();
			case 'menu': CustomMenu.list();
			case 'state': stateIds.copy();
			default: [];
		}
	}

	public static function targetLabel(action:String, target:String):String
	{
		return switch(action)
		{
			case 'state': stateLabel(target);
			case 'song': target.split('|')[0];
			default: target;
		}
	}

	/**
	 * Sets up the idle / selected anims of a button spritesheet.
	 * Uses "<name> basic" / "<name> white" (the vanilla names) if they exist, otherwise looks at the
	 * names that are really in the XML (idle, basic, selected, white, hover...), so any spritesheet works.
	 * Returns true if the button has no animation to show (one frame).
	**/
	public static function setupButtonAnims(item:FlxSprite, name:String, fps:Int = 24):Bool
	{
		var prefixes:Array<String> = [];
		if(item.frames != null)
		{
			for(f in item.frames.frames)
			{
				if(f == null || f.name == null) continue;
				var p:String = ~/[0-9]+$/.replace(f.name, '');
				if(!prefixes.contains(p)) prefixes.push(p);
			}
		}

		var low:Array<String> = [for(p in prefixes) p.toLowerCase().trim()];
		var n:String = name.toLowerCase();
		function find(names:Array<String>):String
		{
			for(c in names)
			{
				var i:Int = low.indexOf(c);
				if(i >= 0) return prefixes[i];
			}
			return null;
		}

		var idle:String = find([n + ' basic', n + ' idle', n + ' normal', n, 'idle', 'basic', 'normal', 'static', 'off']);
		var sel:String = find([n + ' white', n + ' selected', n + ' hover', n + ' select', 'selected', 'white', 'hover', 'select', 'highlight', 'on']);

		// weird names: first one is idle, second one is selected, good enough
		if(idle == null && prefixes.length > 0) idle = prefixes[0];
		if(sel == null)
		{
			for(p in prefixes)
				if(p != idle) { sel = p; break; }
		}
		if(sel == null) sel = idle;

		if(idle == null)
		{
			item.animation.add('idle', [0], fps);
			item.animation.add('selected', [0], fps);
			return true;
		}

		item.animation.addByPrefix('idle', idle, fps, true);
		item.animation.addByPrefix('selected', sel, fps, true);
		if(item.animation.getByName('idle') == null) item.animation.add('idle', [0], fps);
		if(item.animation.getByName('selected') == null) item.animation.add('selected', [0], fps);

		// one frame total = nothing to animate, so the menu just zooms it instead
		var idleFrames:Int = item.animation.getByName('idle').frames.length;
		var selFrames:Int = item.animation.getByName('selected').frames.length;
		return (idle == sel && idleFrames <= 1) || (idleFrames <= 1 && selFrames <= 1 && prefixes.length < 2);
	}

	public static function getCustomButtons():Array<CustomButton>
	{
		var list:Array<CustomButton> = [];
		for(s in ClientPrefs.data.customMenuButtons)
		{
			var b:CustomButton = decode(s);
			if(b != null) list.push(b);
		}
		return list;
	}

	public static function getCustomButton(id:String):CustomButton
	{
		if(!isCustom(id)) return null;
		var image:String = id.substr(7);
		for(b in getCustomButtons())
			if(b.image == image) return b;
		return null;
	}

	// built-in buttons first, then the custom ones
	public static function getActiveButtons():Array<String>
	{
		var list:Array<String> = [];
		for(id in builtinButtons)
			if(!ClientPrefs.data.disabledMenuButtons.contains(id))
				list.push(id);
		for(b in getCustomButtons())
			list.push('custom:' + b.image);

		// never leave the menu empty, you'd be stuck and couldn't get back to Engine Settings
		if(list.length < 1) list.push('options');
		return list;
	}

	public static function getCustomTexture(image:String):String
	{
		for(key in ['mainmenu/' + image, 'mainmenu/menu_' + image])
			if(Paths.fileExists('images/' + key + '.png', IMAGE))
				return key;
		return null;
	}

	public static function hasSpritesheet(key:String):Bool
		return Paths.fileExists('images/' + key + '.xml', TEXT);

	// title logos

	// logoBumpin's size, every other logo gets scaled to match
	public static inline var LOGO_BOX_W:Float = 939;
	public static inline var LOGO_BOX_H:Float = 703;
	public static inline var LOGO_REST_W:Float = 905;

	static var logoCache:Map<String, LogoInfo> = new Map();

	public static function scanLogos():Array<String>
	{
		logoCache.clear(); // files could've changed so nuke it
		var found:Array<String> = [];
		#if MODS_ALLOWED
		var folders:Array<String> = [Paths.mods('images/logos')];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			folders.push(Paths.mods(Mods.currentModDirectory + '/images/logos'));
		for(mod in Mods.getGlobalMods())
			folders.push(Paths.mods(mod + '/images/logos'));

		for(folder in folders)
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.png')) continue;
				var name:String = file.substr(0, file.length - 4);
				if(!found.contains(name)) found.push(name);
			}
		}
		found.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		#end
		return found;
	}

	// how to scale a custom logo, null = default or a missing one
	public static function getLogoInfo(name:String):LogoInfo
	{
		if(name == null || name.length < 1) return null;
		if(logoCache.exists(name)) return logoCache.get(name);

		var key:String = 'logos/' + name;
		var info:LogoInfo = null;
		if(Paths.fileExists('images/' + key + '.png', IMAGE))
		{
			if(hasSpritesheet(key))
			{
				var prefix:String = '';
				var frameW:Float = LOGO_BOX_W;
				var frameH:Float = LOGO_BOX_H;
				try
				{
					var txt:String = Paths.getTextFromFile('images/' + key + '.xml');
					if(txt.charCodeAt(0) == 0xFEFF) txt = txt.substr(1);
					var root = new haxe.xml.Access(Xml.parse(txt).firstElement());
					for(st in root.nodes.SubTexture)
					{
						prefix = ~/[0-9]+$/.replace(st.att.name, '');
						frameW = Std.parseFloat(st.has.frameWidth ? st.att.frameWidth : st.att.width);
						frameH = Std.parseFloat(st.has.frameHeight ? st.att.frameHeight : st.att.height);
						break;
					}
				}
				catch(e:Dynamic) { trace('Could not read the logo spritesheet $name: $e'); }
				info = {key: key, sheet: true, prefix: prefix, scale: LOGO_BOX_W / Math.max(frameW, 1),
					contentX: 0, contentY: 0, contentW: frameW, contentH: frameH};
			}
			else
			{
				// single image, match the visible width
				var w:Float = 0, h:Float = 0, bx:Float = 0, by:Float = 0, bw:Float = 0, bh:Float = 0;
				#if MODS_ALLOWED
				try
				{
					var path:String = Paths.modFolders('images/' + key + '.png');
					if(FileSystem.exists(path))
					{
						var bmp = openfl.display.BitmapData.fromFile(path);
						w = bmp.width;
						h = bmp.height;
						var r = bmp.getColorBoundsRect(0xFF000000, 0x00000000, false); // only the visible part, ignore the empty crap
						bx = r.x;
						by = r.y;
						bw = r.width;
						bh = r.height;
						bmp.dispose();
					}
				}
				catch(e:Dynamic) {}
				#end
				if(bw <= 0 || bh <= 0)
				{
					var graphic = Paths.image(key);
					w = bw = graphic.width;
					h = bh = graphic.height;
					bx = by = 0;
				}
				info = {key: key, sheet: false, prefix: '', scale: LOGO_REST_W / bw, contentX: bx, contentY: by, contentW: bw, contentH: bh};
			}
		}
		logoCache.set(name, info);
		return info;
	}

	public static function scanIcons():Array<String>
	{
		var found:Array<String> = [];
		#if MODS_ALLOWED
		var folders:Array<String> = [Paths.mods('images/appicon')];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			folders.push(Paths.mods(Mods.currentModDirectory + '/images/appicon'));
		for(mod in Mods.getGlobalMods())
			folders.push(Paths.mods(mod + '/images/appicon'));

		for(folder in folders)
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.png')) continue;
				var name:String = file.substr(0, file.length - 4);
				if(!found.contains(name)) found.push(name);
			}
		}
		found.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		#end
		return found;
	}

	public static function scanCustomImages():Array<String>
	{
		var found:Array<String> = [];
		#if MODS_ALLOWED
		var folders:Array<String> = [Paths.mods('images/mainmenu')];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			folders.push(Paths.mods(Mods.currentModDirectory + '/images/mainmenu'));
		for(mod in Mods.getGlobalMods())
			folders.push(Paths.mods(mod + '/images/mainmenu'));

		var builtin:Array<String> = [for(id in builtinButtons) 'menu_' + id];
		for(folder in folders)
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.png')) continue;
				var name:String = file.substr(0, file.length - 4);
				if(builtin.contains(name)) continue;
				if(name.startsWith('menu_')) name = name.substr(5);
				if(name.length > 0 && !found.contains(name)) found.push(name);
			}
		}
		found.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		#end
		return found;
	}
}
