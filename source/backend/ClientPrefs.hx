package backend;

import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import states.TitleState;

// Add a variable here and it will get automatically saved
@:structInit class SaveVariables {
	public var downScroll:Bool = false;
	public var middleScroll:Bool = false;
	public var opponentStrums:Bool = true;
	public var showFPS:Bool = true;
	public var flashing:Bool = true;
	public var autoPause:Bool = true;
	public var antialiasing:Bool = true;
	public var noteSkin:String = 'Default';
	public var splashSkin:String = 'Psych';
	public var splashAlpha:Float = 0.6;
	public var lowQuality:Bool = false;
	public var shaders:Bool = true;
	public var cacheOnGPU:Bool = #if !switch false #else true #end; //From Stilic
	public var framerate:Int = 60;
	public var camZooms:Bool = true;
	public var hideHud:Bool = false;
	public var noteOffset:Int = 0;
	public var arrowRGB:Array<Array<FlxColor>> = [
		[0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56],
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7],
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447],
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038]];
	// Extra Keys note colors, "<keys>" or "<keys>p" for pixel
	public var arrowRGBEK:Map<String, Array<Array<FlxColor>>> = [];
	public var arrowRGBPixel:Array<Array<FlxColor>> = [
		[0xFFE276FF, 0xFFFFF9FF, 0xFF60008D],
		[0xFF3DCAFF, 0xFFF4FFFF, 0xFF003060],
		[0xFF71E300, 0xFFF6FFE6, 0xFF003100],
		[0xFFFF884E, 0xFFFFFAF5, 0xFF6C0000]];

	public var ghostTapping:Bool = true;
	public var timeBarType:String = 'Time Left';
	public var scoreZoom:Bool = true;
	public var showScoreStat:Bool = true;
	public var showComboStat:Bool = false;
	public var showMissesStat:Bool = true;
	public var showAccuracyStat:Bool = true;
	public var showRatingStat:Bool = true;
	public var showNotesHitStat:Bool = true;
	public var noReset:Bool = false;
	public var healthBarAlpha:Float = 1;
	public var hitsoundVolume:Float = 0;
	public var pauseMusic:String = 'Tea Time';
	public var checkForUpdates:Bool = true;
	public var comboStacking:Bool = true;
	public var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', 
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		// -kade
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public var comboOffset:Array<Int> = [0, 0, 0, 0];
	public var ratingOffset:Int = 0;
	public var sickWindow:Int = 45;
	public var goodWindow:Int = 90;
	public var badWindow:Int = 135;
	public var safeFrames:Float = 10;
	public var guitarHeroSustains:Bool = true;
	public var discordRPC:Bool = true;

	// Engine Settings stuff (press 8 on the main menu)
	public var windowTitle:String = "Friday Night Funkin': Ruby Engine"; // empty = default
	public var introWords:String = 'Friday Night Funkin'; // last words of the title intro, split by spaces

	// title screen offsets
	public var logoAnim:String = 'bump';
	public var logoImage:String = ''; // from mods/images/logos, empty = logoBumpin
	public var logoX:Int = 0;
	public var logoY:Int = 0;
	public var logoAngle:Int = 0;
	public var logoScale:Int = 100; // percent, 100 = normal size
	public var gfEnabled:Bool = true;
	public var gfX:Int = 0;
	public var gfY:Int = 0;
	public var gfAngle:Int = 0;
	public var gfScale:Int = 100;
	public var enterEnabled:Bool = true;
	public var enterX:Int = 0;
	public var enterY:Int = 0;
	public var enterAngle:Int = 0;
	public var enterScale:Int = 100;
	public var menuAlign:String = 'center';
	public var menuScrollDir:String = 'vertical';
	public var menuSpacing:Int = 140;
	public var menuSelectAnim:String = 'flicker'; // flicker / none / zoom / slide / spin / shake / pulse
	public var appIcon:String = ''; // from mods/images/appicon, empty = default
	public var storyLockDifficulty:Bool = false;
	public var storyScrollDir:String = 'vertical';
	public var disabledMenuButtons:Array<String> = [];
	public var customMenuButtons:Array<String> = []; // image|action|target (see MenuConfig.hx)
	public var customMainMenu:String = ''; // name of a menu from the Custom Menu Editor that replaces the main menu, empty = the normal one
}

class ClientPrefs {
	public static var data:SaveVariables = {};
	public static var defaultData:SaveVariables = {};

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = Mania.addDefaultBinds([
		//Key Bind, Name for ControlsSubState
		'note_up'		=> [W, UP],
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_right'	=> [D, RIGHT],
		
		'ui_up'			=> [W, UP],
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [BACKSPACE],
		
		'volume_mute'	=> [ZERO],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],
		
		'debug_1'		=> [SEVEN],
		'debug_2'		=> [EIGHT]
	]);
	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_up'		=> [DPAD_UP, Y],
		'note_left'		=> [DPAD_LEFT, X],
		'note_down'		=> [DPAD_DOWN, A],
		'note_right'	=> [DPAD_RIGHT, B],
		
		'ui_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		
		'accept'		=> [A, START],
		'back'			=> [B],
		'pause'			=> [START],
		'reset'			=> [BACK]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;

	public static function resetKeys(controller:Null<Bool> = null) //Null = both, False = Keyboard, True = Controller
	{
		if(controller != true)
			for (key in keyBinds.keys())
				if(defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());

		if(controller != false)
			for (button in gamepadBinds.keys())
				if(defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		while(keyBind != null && keyBind.contains(NONE)) keyBind.remove(NONE);
		while(gamepadBind != null && gamepadBind.contains(NONE)) gamepadBind.remove(NONE);
	}

	public static function loadDefaultKeys()
	{
		defaultKeys = keyBinds.copy();
		defaultButtons = gamepadBinds.copy();
	}

	public static function saveSettings() {
		for (key in Reflect.fields(data))
			Reflect.setField(FlxG.save.data, key, Reflect.field(data, key));

		#if ACHIEVEMENTS_ALLOWED Achievements.save(); #end
		FlxG.save.flush();

		//Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		save.data.keyboard = keyBinds;
		save.data.gamepad = gamepadBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs() {
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end

		for (key in Reflect.fields(data))
			if (key != 'gameplaySettings' && Reflect.hasField(FlxG.save.data, key))
				Reflect.setField(data, key, Reflect.field(FlxG.save.data, key));

		// Vanilla splash is set here since NoteSplash uses defaultData.splashSkin as the base texture
		if(!Reflect.hasField(FlxG.save.data, 'splashSkin'))
			data.splashSkin = 'Vanilla';

		// these aren't in the options menu anymore, so we force them
		data.guitarHeroSustains = true;
		data.safeFrames = 10;
		data.badWindow = 135;
		data.goodWindow = 90;
		data.sickWindow = 45;
		data.ratingOffset = 0;
		data.noReset = false;
		data.autoPause = true;
		data.ghostTapping = true;
		data.opponentStrums = true;
		data.comboStacking = true;

		if(data.menuAlign != 'left' && data.menuAlign != 'right') data.menuAlign = 'center';
		if(data.menuScrollDir != 'horizontal') data.menuScrollDir = 'vertical';
		data.menuSpacing = Std.int(FlxMath.bound(data.menuSpacing, 60, 400));
		if(data.logoImage == null) data.logoImage = '';
		if(data.windowTitle == null) data.windowTitle = '';
		if(!['flicker', 'none', 'zoom', 'slide', 'spin', 'shake', 'pulse'].contains(data.menuSelectAnim)) data.menuSelectAnim = 'flicker';
		if(data.storyScrollDir != 'horizontal') data.storyScrollDir = 'vertical';
		if(!['none', 'bump', 'squish', 'spin'].contains(data.logoAnim)) data.logoAnim = 'bump';
		data.logoX = Std.int(FlxMath.bound(data.logoX, -1280, 1280));
		data.logoY = Std.int(FlxMath.bound(data.logoY, -720, 720));
		data.gfX = Std.int(FlxMath.bound(data.gfX, -1280, 1280));
		data.gfY = Std.int(FlxMath.bound(data.gfY, -720, 720));
		data.enterX = Std.int(FlxMath.bound(data.enterX, -1280, 1280));
		data.enterY = Std.int(FlxMath.bound(data.enterY, -720, 720));
		data.logoAngle = Std.int(FlxMath.bound(data.logoAngle, -360, 360));
		data.gfAngle = Std.int(FlxMath.bound(data.gfAngle, -360, 360));
		data.enterAngle = Std.int(FlxMath.bound(data.enterAngle, -360, 360));
		data.logoScale = Std.int(FlxMath.bound(data.logoScale, 10, 300));
		data.gfScale = Std.int(FlxMath.bound(data.gfScale, 10, 300));
		data.enterScale = Std.int(FlxMath.bound(data.enterScale, 10, 300));
		if(data.introWords == null) data.introWords = 'Friday Night Funkin';
		if(data.disabledMenuButtons == null) data.disabledMenuButtons = [];
		if(data.customMenuButtons == null) data.customMenuButtons = [];
		applyWindowTitle();
		if(data.appIcon == null) data.appIcon = '';
		if(data.customMainMenu == null) data.customMainMenu = '';
		applyWindowIcon();		
		if(Main.fpsVar != null)
			Main.fpsVar.visible = data.showFPS;

		#if (!html5 && !switch)
		FlxG.autoPause = ClientPrefs.data.autoPause;

		if(FlxG.save.data.framerate == null) {
			final refreshRate:Int = FlxG.stage.application.window.displayMode.refreshRate;
			data.framerate = Std.int(FlxMath.bound(refreshRate, 60, 240));
		}
		#end

		if(data.framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = data.framerate;
			FlxG.drawFramerate = data.framerate;
		}
		else
		{
			FlxG.drawFramerate = data.framerate;
			FlxG.updateFramerate = data.framerate;
		}

		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
				data.gameplaySettings.set(name, value);
		}
		
		// flixel automatically saves your volume!
		if(FlxG.save.data.volume != null)
			FlxG.sound.volume = FlxG.save.data.volume;
		if (FlxG.save.data.mute != null)
			FlxG.sound.muted = FlxG.save.data.mute;

		#if DISCORD_ALLOWED
		DiscordClient.check();
		#end

		// controls on a separate save file
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		if(save != null)
		{
			if(save.data.keyboard != null)
			{
				var loadedControls:Map<String, Array<FlxKey>> = save.data.keyboard;
				for (control => keys in loadedControls)
					if(keyBinds.exists(control)) keyBinds.set(control, keys);
			}
			if(save.data.gamepad != null)
			{
				var loadedControls:Map<String, Array<FlxGamepadInputID>> = save.data.gamepad;
				for (control => keys in loadedControls)
					if(gamepadBinds.exists(control)) gamepadBinds.set(control, keys);
			}
			reloadVolumeKeys();
		}
	}

	// empty = use the title from Project.xml
	public static var defaultWindowTitle:String = "Friday Night Funkin': Ruby Engine";
	public static function applyWindowTitle()
	{
		#if !html5
		var window = lime.app.Application.current.window;
		if(window == null) return;

		var custom:String = (data.windowTitle != null) ? data.windowTitle.trim() : '';
		window.title = (custom.length > 0) ? custom : defaultWindowTitle;
		#end
	}

	// returns false if it couldn't set the icon
	// going back to the default icon needs a restart, sorry
	public static function applyWindowIcon():Bool
	{
		#if (desktop && MODS_ALLOWED)
		if(data.appIcon == null || data.appIcon.length < 1) return false;
		var path:String = Paths.modFolders('images/appicon/' + data.appIcon + '.png');
		if(!FileSystem.exists(path)) return false;
		try
		{
			var image = lime.graphics.Image.fromFile(path);
			var window = lime.app.Application.current.window;
			if(image == null || window == null) return false;

			// bicubic so big icons don't look like ass
			var biggest:Int = Std.int(Math.max(image.width, image.height));
			if(biggest > MAX_ICON_SIZE)
			{
				var ratio:Float = MAX_ICON_SIZE / biggest;
				image = resizeBicubic(image, Std.int(Math.max(1, Math.round(image.width * ratio))), Std.int(Math.max(1, Math.round(image.height * ratio))));
			}
			window.setIcon(image);
			return true;
		}
		catch(e:Dynamic) { trace('Could not set the app icon: $e'); }
		#end
		return false;
	}

	public static inline var MAX_ICON_SIZE:Int = 256;

	// Catmull-Rom bicubic kernel (math shit i dont know)
	static inline function cubicWeight(x:Float):Float
	{
		x = Math.abs(x);
		if(x < 1) return 1.5 * x * x * x - 2.5 * x * x + 1;
		if(x < 2) return -0.5 * x * x * x + 2.5 * x * x - 4 * x + 2;
		return 0;
	}

	/**
	 * Bicubic (Catmull-Rom) resize, weighted by alpha so the edges don't go dark
	**/
	public static function resizeBicubic(src:lime.graphics.Image, nw:Int, nh:Int):lime.graphics.Image
	{
		var sw:Int = src.width;
		var sh:Int = src.height;
		var fmt = lime.graphics.PixelFormat.RGBA32;

		var srcData = new haxe.ds.Vector<Float>(sw * sh * 4);
		for(y in 0...sh)
			for(x in 0...sw)
			{
				var c:Int = src.getPixel32(x, y, fmt);
				var a:Float = c & 0xFF;
				var k:Float = (y * sw + x) * 4;
				var i:Int = Std.int(k);
				srcData[i] = ((c >>> 24) & 0xFF) * a / 255;
				srcData[i + 1] = ((c >>> 16) & 0xFF) * a / 255;
				srcData[i + 2] = ((c >>> 8) & 0xFF) * a / 255;
				srcData[i + 3] = a;
			}

		var tmp = new haxe.ds.Vector<Float>(nw * sh * 4);
		var scaleX:Float = sw / nw;
		var filterX:Float = Math.max(scaleX, 1);
		for(x in 0...nw)
		{
			var center:Float = (x + 0.5) * scaleX;
			var first:Int = Math.floor(center - 2 * filterX);
			var last:Int = Math.ceil(center + 2 * filterX);
			for(y in 0...sh)
			{
				var r:Float = 0, g:Float = 0, b:Float = 0, a:Float = 0, total:Float = 0;
				for(s in first...last + 1)
				{
					var w:Float = cubicWeight((s + 0.5 - center) / filterX);
					if(w == 0) continue;
					var sx:Int = (s < 0) ? 0 : ((s >= sw) ? sw - 1 : s);
					var i:Int = (y * sw + sx) * 4;
					r += srcData[i] * w;
					g += srcData[i + 1] * w;
					b += srcData[i + 2] * w;
					a += srcData[i + 3] * w;
					total += w;
				}
				var o:Int = (y * nw + x) * 4;
				if(total != 0)
				{
					tmp[o] = r / total;
					tmp[o + 1] = g / total;
					tmp[o + 2] = b / total;
					tmp[o + 3] = a / total;
				}
			}
		}

		var out = new lime.graphics.Image(null, 0, 0, nw, nh, 0x00000000);
		var scaleY:Float = sh / nh;
		var filterY:Float = Math.max(scaleY, 1);
		for(y in 0...nh)
		{
			var center:Float = (y + 0.5) * scaleY;
			var first:Int = Math.floor(center - 2 * filterY);
			var last:Int = Math.ceil(center + 2 * filterY);
			for(x in 0...nw)
			{
				var r:Float = 0, g:Float = 0, b:Float = 0, a:Float = 0, total:Float = 0;
				for(s in first...last + 1)
				{
					var w:Float = cubicWeight((s + 0.5 - center) / filterY);
					if(w == 0) continue;
					var sy:Int = (s < 0) ? 0 : ((s >= sh) ? sh - 1 : s);
					var i:Int = (sy * nw + x) * 4;
					r += tmp[i] * w;
					g += tmp[i + 1] * w;
					b += tmp[i + 2] * w;
					a += tmp[i + 3] * w;
					total += w;
				}
				if(total == 0) continue;
				r /= total; g /= total; b /= total; a /= total;
				a = Math.max(0, Math.min(255, a));
				if(a > 0)
				{
					// undo the premultiplication
					r = Math.max(0, Math.min(255, r * 255 / a));
					g = Math.max(0, Math.min(255, g * 255 / a));
					b = Math.max(0, Math.min(255, b * 255 / a));
				}
				else r = g = b = 0;
				var color:Int = (Std.int(Math.round(r)) << 24) | (Std.int(Math.round(g)) << 16) | (Std.int(Math.round(b)) << 8) | Std.int(Math.round(a));
				out.setPixel32(x, y, color, fmt);
			}
		}
		return out;
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic = null, ?customDefaultValue:Bool = false):Dynamic
	{
		if(!customDefaultValue) defaultValue = defaultData.gameplaySettings.get(name);
		return /*PlayState.isStoryMode ? defaultValue : */ (data.gameplaySettings.exists(name) ? data.gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		TitleState.muteKeys = keyBinds.get('volume_mute').copy();
		TitleState.volumeDownKeys = keyBinds.get('volume_down').copy();
		TitleState.volumeUpKeys = keyBinds.get('volume_up').copy();
		toggleVolumeKeys(true);
	}
	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		FlxG.sound.muteKeys = turnOn ? TitleState.muteKeys : [];
		FlxG.sound.volumeDownKeys = turnOn ? TitleState.volumeDownKeys : [];
		FlxG.sound.volumeUpKeys = turnOn ? TitleState.volumeUpKeys : [];
	}
}
