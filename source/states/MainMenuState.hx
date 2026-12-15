package states;

import flixel.FlxObject;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import lime.app.Application;
import states.editors.MasterEditorMenu;
import options.OptionsState;
import backend.MenuConfig;

class MainMenuState extends MusicBeatState
{
	// Version is RUBY_ENGINE_VERSION in Project.xml, change it THERE not here!
	// (<app version> is the FNF version, dont mix them up)
	public static var rubyEngineVersion(get, never):String;
	static inline function get_rubyEngineVersion():String return backend.RubyVersion.get();
	public static inline var rubyEngineRepo:String = 'https://github.com/Kelaphi/FNF-RubyEngine'; // used for update checks
	public static var psychEngineVersion:String = '0.7.3'; // Psych version this is based on, Lua `version` uses it
	public static var curSelected:Int = 0;

	var menuItems:FlxTypedGroup<FlxSprite>;

	// from Engine Settings
	var optionShit:Array<String> = [];
	var staticItem:Array<Bool> = [];
	var baseX:Array<Float> = [];
	var baseY:Array<Float> = [];

	var horizontal:Bool = false;
	var align:String = 'center';

	var magenta:FlxSprite;
	var camFollow:FlxObject;

	// a custom menu (Engine Settings > Custom Menus) can replace this whole thing
	var redirectTo:String = null;

	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		var customMain:String = ClientPrefs.data.customMainMenu;
		if(customMain != null && customMain.length > 0 && backend.CustomMenu.exists(customMain))
		{
			redirectTo = customMain;
			super.create();
			return;
		}

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;

		persistentUpdate = persistentDraw = true;

		optionShit = MenuConfig.getActiveButtons();
		horizontal = (ClientPrefs.data.menuScrollDir == 'horizontal');
		align = ClientPrefs.data.menuAlign;
		if(curSelected >= optionShit.length || curSelected < 0) curSelected = 0;

		var spacing:Float = ClientPrefs.data.menuSpacing;
		var count:Int = optionShit.length;

		var yScroll:Float = Math.max(0.25 - (0.05 * (count - 4)), 0.1);
		var bg:FlxSprite = new FlxSprite(-80).loadGraphic(Paths.image('menuBG'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.setGraphicSize(Std.int(bg.width * 1.175));
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);

		camFollow = new FlxObject(0, 0, 1, 1);
		add(camFollow);

		magenta = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		magenta.antialiasing = ClientPrefs.data.antialiasing;
		magenta.setGraphicSize(Std.int(magenta.width * 1.175));
		magenta.updateHitbox();
		magenta.screenCenter();
		magenta.visible = false;
		magenta.color = 0xFFfd719b;
		add(magenta);

		menuItems = new FlxTypedGroup<FlxSprite>();
		add(menuItems);

		var cursor:Float = 0;
		var gap:Float = Math.max(spacing - 100, 0);
		var scr:Float = (count - 4) * 0.135;
		if(count < 6) scr = 0;

		for (i in 0...count)
		{
			var menuItem:FlxSprite = new FlxSprite(0, 0);
			menuItem.antialiasing = ClientPrefs.data.antialiasing;
			staticItem.push(false);

			var id:String = optionShit[i];
			if(MenuConfig.isCustom(id))
			{
				var key:String = MenuConfig.getCustomTexture(id.substr(7));
				if(key == null)
				{
					menuItem.makeGraphic(400, 90, 0xFF990000);
					staticItem[i] = true;
				}
				else if(MenuConfig.hasSpritesheet(key))
				{
					menuItem.frames = Paths.getSparrowAtlas(key);
					staticItem[i] = MenuConfig.setupButtonAnims(menuItem, id.substr(7));
				}
				else
				{
					menuItem.loadGraphic(Paths.image(key));
					staticItem[i] = true;
				}
			}
			else
			{
				menuItem.frames = Paths.getSparrowAtlas('mainmenu/menu_' + id);
				menuItem.animation.addByPrefix('idle', id + " basic", 24);
				menuItem.animation.addByPrefix('selected', id + " white", 24);
			}

			if(!staticItem[i] || menuItem.animation.getByName('idle') != null)
				menuItem.animation.play('idle');
			menuItem.updateHitbox();
			menuItems.add(menuItem);

			if(horizontal)
			{
				baseX.push(cursor);
				cursor += menuItem.width + gap;
				baseY.push(0);
				menuItem.scrollFactor.set(1, 0);
			}
			else
			{
				var offset:Float = 108 - (Math.max(count, 4) - 4) * (spacing * 0.57);
				baseX.push(0);
				baseY.push((i * spacing) + offset);
				menuItem.scrollFactor.set(0, scr);
			}
		}

		if(horizontal)
		{
			var first:FlxSprite = menuItems.members[0];
			var startX:Float = (FlxG.width - first.width) / 2;
			for(i in 0...baseX.length) baseX[i] += startX;
			var totalWidth:Float = Math.max(cursor, FlxG.width);
			var xScroll:Float = Math.min(0.1, 100 / totalWidth);
			bg.scrollFactor.set(xScroll, 0);
			magenta.scrollFactor.set(xScroll, 0);
		}
		else
		{
			bg.scrollFactor.set(0, yScroll);
			magenta.scrollFactor.set(0, yScroll);
		}

		for(i in 0...menuItems.length) placeItem(i);

		var psychVer:FlxText = new FlxText(12, FlxG.height - 44, 0, "Ruby Engine v" + rubyEngineVersion, 12);
		psychVer.scrollFactor.set();
		psychVer.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(psychVer);
		var fnfVer:FlxText = new FlxText(12, FlxG.height - 24, 0, "Friday Night Funkin' v" + Application.current.meta.get('version'), 12);
		fnfVer.scrollFactor.set();
		fnfVer.setFormat("VCR OSD Mono", 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(fnfVer);
		changeItem();

		#if ACHIEVEMENTS_ALLOWED
		// Unlocks "Freaky on a Friday Night" achievement if it's a Friday and between 18:00 PM and 23:59 PM
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');

		#if MODS_ALLOWED
		Achievements.reloadList();
		#end
		#end

		super.create();

		FlxG.camera.follow(camFollow, null, 9);
	}

	function placeItem(i:Int)
	{
		var item:FlxSprite = menuItems.members[i];
		if(horizontal)
		{
			item.x = baseX[i];
			switch(align)
			{
				case 'left': item.y = 90; // top
				case 'right': item.y = FlxG.height - item.height - 90; // bottom
				default: item.y = (FlxG.height - item.height) / 2;
			}
		}
		else
		{
			item.y = baseY[i];
			switch(align)
			{
				case 'left': item.x = 60;
				case 'right': item.x = FlxG.width - item.width - 60;
				default: item.screenCenter(X);
			}
		}
	}

	var selectedSomethin:Bool = false;

	override function update(elapsed:Float)
	{
		if (redirectTo != null)
		{
			var target:String = redirectTo;
			redirectTo = null;
			MusicBeatState.switchState(new CustomMenuState(target));
			return;
		}

		if (FlxG.sound.music.volume < 0.8)
		{
			FlxG.sound.music.volume += 0.5 * elapsed;
			if (FreeplayState.vocals != null)
				FreeplayState.vocals.volume += 0.5 * elapsed;
		}

		if (!selectedSomethin)
		{
			if (horizontal)
			{
				if (controls.UI_LEFT_P || controls.UI_UP_P)
					changeItem(-1);

				if (controls.UI_RIGHT_P || controls.UI_DOWN_P)
					changeItem(1);
			}
			else
			{
				if (controls.UI_UP_P)
					changeItem(-1);

				if (controls.UI_DOWN_P)
					changeItem(1);
			}

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}

			if (controls.ACCEPT)
			{
				var id:String = optionShit[curSelected];
				var custom:CustomButton = MenuConfig.getCustomButton(id);
				var destination:String = id;

				if (custom != null)
				{
					if (custom.action == 'url') destination = 'donate';
					else destination = custom.target;
				}

				FlxG.sound.play(Paths.sound('confirmMenu'));
				if (destination == 'donate')
				{
					if (custom != null) CoolUtil.browserLoad(custom.target);
					else CoolUtil.browserLoad('https://ninja-muffin24.itch.io/funkin');
				}
				else
				{
					selectedSomethin = true;

					if (ClientPrefs.data.flashing)
						FlxFlicker.flicker(magenta, 1.1, 0.15, false);

					playSelectAnim(menuItems.members[curSelected], function()
					{
						// song / week / category / custom menu buttons
						if (custom != null && custom.action != 'state')
						{
							if (!MenuConfig.run(custom.action, custom.target))
							{
								trace('Custom button failed: ' + MenuConfig.lastError);
								MusicBeatState.switchState(new MainMenuState());
							}
							return;
						}

						switch (destination)
						{
							case 'story_mode':
								MusicBeatState.switchState(new StoryMenuState());
							case 'freeplay':
								MusicBeatState.switchState(new FreeplayState());

							#if MODS_ALLOWED
							case 'mods':
								MusicBeatState.switchState(new ModsMenuState());
							#end

							#if ACHIEVEMENTS_ALLOWED
							case 'awards':
								MusicBeatState.switchState(new AchievementsMenuState());
							#end

							case 'credits':
								MusicBeatState.switchState(new CreditsState());
							case 'options':
								MusicBeatState.switchState(new OptionsState());
								OptionsState.onPlayState = false;
								if (PlayState.SONG != null)
								{
									PlayState.SONG.arrowSkin = null;
									PlayState.SONG.splashSkin = null;
									PlayState.stageUI = 'normal';
								}
							default:
								var other:flixel.FlxState = MenuConfig.makeState(destination);
								MusicBeatState.switchState(other != null ? other : new MainMenuState());
						}
					});

					for (i in 0...menuItems.members.length)
					{
						if (i == curSelected)
							continue;
						FlxTween.tween(menuItems.members[i], {alpha: 0}, 0.4, {
							ease: FlxEase.quadOut,
							onComplete: function(twn:FlxTween)
							{
								menuItems.members[i].kill();
							}
						});
					}
				}
			}
			#if desktop
			if (controls.justPressed('debug_1'))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			if (controls.justPressed('debug_2'))
			{
				selectedSomethin = true;
				MusicBeatState.switchState(new EngineSettingsState());
			}
			#end
		}

		super.update(elapsed);
	}

	function playSelectAnim(item:FlxSprite, done:Void->Void)
	{
		var sx:Float = item.scale.x;
		var sy:Float = item.scale.y;

		switch (ClientPrefs.data.menuSelectAnim)
		{
			case 'none':
				new FlxTimer().start(0.15, function(tmr:FlxTimer) done());

			case 'zoom':
				FlxTween.tween(item.scale, {x: sx * 1.7, y: sy * 1.7}, 0.8, {ease: FlxEase.quadIn});
				FlxTween.tween(item, {alpha: 0}, 0.8, {ease: FlxEase.quadIn, onComplete: function(twn:FlxTween) done()});

			case 'slide':
				var props:Dynamic = {};
				if (horizontal)
					props.y = FlxG.height + 80;
				else if (align == 'left')
					props.x = -item.width - 80;
				else
					props.x = FlxG.width + 80;
				FlxTween.tween(item, props, 0.7, {ease: FlxEase.backIn, onComplete: function(twn:FlxTween) done()});

			case 'spin':
				FlxTween.tween(item, {angle: 720}, 0.9, {ease: FlxEase.quadIn});
				FlxTween.tween(item.scale, {x: 0, y: 0}, 0.9, {ease: FlxEase.quadIn, onComplete: function(twn:FlxTween) done()});

			case 'shake':
				FlxG.camera.shake(0.012, 0.8);
				new FlxTimer().start(0.9, function(tmr:FlxTimer) done());

			case 'pulse':
				var pulse:FlxTween = FlxTween.tween(item.scale, {x: sx * 1.3, y: sy * 1.3}, 0.15, {type: FlxTweenType.PINGPONG, ease: FlxEase.sineInOut});
				new FlxTimer().start(0.9, function(tmr:FlxTimer)
				{
					pulse.cancel();
					item.scale.set(sx, sy);
					done();
				});

			default: // flicker
				FlxFlicker.flicker(item, 1, 0.06, false, false, function(flick:FlxFlicker) done());
		}
	}

	function setSelectedLook(i:Int, selected:Bool)
	{
		var item:FlxSprite = menuItems.members[i];
		if(selected)
		{
			if(item.animation.getByName('selected') != null) item.animation.play('selected');
			item.centerOffsets();
			if(staticItem[i]) item.scale.set(1.08, 1.08);
		}
		else
		{
			if(item.animation.getByName('idle') != null) item.animation.play('idle');
			item.scale.set(1, 1);
			item.updateHitbox();
		}
		placeItem(i);
	}

	function changeItem(huh:Int = 0)
	{
		FlxG.sound.play(Paths.sound('scrollMenu'));
		setSelectedLook(curSelected, false);

		curSelected += huh;

		if (curSelected >= menuItems.length)
			curSelected = 0;
		if (curSelected < 0)
			curSelected = menuItems.length - 1;

		setSelectedLook(curSelected, true);

		var mid:FlxPoint = menuItems.members[curSelected].getGraphicMidpoint();
		if(horizontal)
			camFollow.setPosition(mid.x, FlxG.height / 2);
		else
			camFollow.setPosition(mid.x, mid.y - (menuItems.length > 4 ? menuItems.length * 8 : 0));
		mid.put();
	}
}
