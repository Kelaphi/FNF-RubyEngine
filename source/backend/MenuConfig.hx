package backend;

/**
 * Stuff for the main menu layout from EngineSettingsState
 *
 * Custom buttons are saved as "image|action|target":
 * image is a file in images/mainmenu (no .png),
 * action is "state" (story_mode, freeplay, mods, credits, options) or "url".
 *
 * Their id is "custom:<image>". Can be a PNG, or PNG + XML with "<image> basic" and "<image> white",
 * "menu_<image>" works too
**/
typedef CustomButton =
{
	var image:String;
	var action:String;
	var target:String;
}

/**
 * Logo from mods/images/logos
 * scale makes it as big as logoBumpin, content* is the visible part of the image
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

	// Alphabet only has letters and numbers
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
		var action:String = (parts[1] == 'url') ? 'url' : 'state';
		var target:String = parts.length > 2 ? parts.slice(2).join('|') : '';
		return {image: parts[0], action: action, target: target};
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

	// enabled built-ins first, then custom ones
	public static function getActiveButtons():Array<String>
	{
		var list:Array<String> = [];
		for(id in builtinButtons)
			if(!ClientPrefs.data.disabledMenuButtons.contains(id))
				list.push(id);
		for(b in getCustomButtons())
			list.push('custom:' + b.image);

		// don't leave the menu empty, you couldn't get back to Engine Settings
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

	// logoBumpin's size, other logos get scaled to this
	public static inline var LOGO_BOX_W:Float = 939;
	public static inline var LOGO_BOX_H:Float = 703;
	public static inline var LOGO_REST_W:Float = 905;

	static var logoCache:Map<String, LogoInfo> = new Map();

	public static function scanLogos():Array<String>
	{
		logoCache.clear(); //files might have changed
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

	// How to scale a custom logo, null for the default or a missing one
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
						var r = bmp.getColorBoundsRect(0xFF000000, 0x00000000, false); //visible part only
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
