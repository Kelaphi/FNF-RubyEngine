package states;

import backend.CustomMenu;
import backend.MenuConfig;
import objects.CustomMenuItem;
import states.editors.CustomMenuEditorState;
import flixel.addons.transition.FlxTransitionableState;
import flixel.graphics.FlxGraphic;

/**
 * Shows a menu made in the Custom Menu Editor (Engine Settings > Custom Menus).
 *
 * Mouse: hover + click the buttons. Keyboard: arrows pick whichever button is closest that way,
 * ACCEPT presses it, BACK leaves (title screen if it is the main menu, otherwise the main menu).
 * If it's the main menu, 8 opens Engine Settings and 7 the editors, same as the normal one.
**/
class CustomMenuState extends MusicBeatState
{
	var menuName:String;
	var file:CustomMenuFile;
	var fromEditor:Bool;
	var isMain:Bool = false;
	var missingFile:Bool = false;

	var items:Array<CustomMenuItem> = [];
	var buttons:Array<CustomMenuItem> = [];
	var curButton:Int = -1;
	var busy:Bool = false;

	var msgTxt:FlxText;
	var msgTimer:Float = 0;

	/**
	 * `file` gets used instead of the saved one if you pass it (the editor's Test button),
	 * `fromEditor` makes buttons only show what they would do and BACK return to the editor.
	**/
	public function new(name:String, ?file:CustomMenuFile, fromEditor:Bool = false)
	{
		super();
		this.menuName = name;
		this.file = file;
		this.fromEditor = fromEditor;
	}

	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		transIn = FlxTransitionableState.defaultTransIn;
		transOut = FlxTransitionableState.defaultTransOut;
		persistentUpdate = persistentDraw = true;

		if(file == null) file = CustomMenu.load(menuName);
		if(file == null)
		{
			missingFile = true;
			file = CustomMenu.defaults();
		}
		isMain = (CustomMenu.safeName(menuName) == CustomMenu.safeName(ClientPrefs.data.customMainMenu));

		if(FlxG.sound.music == null || !FlxG.sound.music.playing)
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0.8);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.fromInt(0xFF000000 | file.bgColor));
		add(bg);

		if(file.bgImage != null && file.bgImage.length > 0)
		{
			var g:FlxGraphic = null;
			try { g = Paths.image(file.bgImage); }
			catch(e:Dynamic) { g = null; }
			if(g != null)
			{
				var img:FlxSprite = new FlxSprite().loadGraphic(g);
				img.antialiasing = ClientPrefs.data.antialiasing;
				// cover the whole damn screen
				var s:Float = Math.max(FlxG.width / img.frameWidth, FlxG.height / img.frameHeight);
				img.scale.set(s, s);
				img.updateHitbox();
				img.screenCenter();
				add(img);
			}
		}

		for(e in file.elements)
		{
			var item:CustomMenuItem = new CustomMenuItem(e);
			add(item);
			items.push(item);
			if(item.interactive) buttons.push(item);
		}

		msgTxt = new FlxText(40, FlxG.height - 50, FlxG.width - 80, '', 24);
		msgTxt.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(msgTxt);

		if(missingFile) showMessage('Could not find the custom menu "' + menuName + '". Press BACK.');
		else if(fromEditor) showMessage('TEST: buttons only show what they would do. BACK returns to the editor.', 6);

		if(buttons.length > 0) select(0, false);

		FlxG.mouse.visible = true;
		super.create();
	}

	override function destroy()
	{
		FlxG.mouse.visible = false;
		super.destroy();
	}

	function showMessage(text:String, time:Float = 3):Void
	{
		msgTxt.text = text;
		msgTimer = time;
	}

	function select(i:Int, sound:Bool = true):Void
	{
		if(i == curButton || i < 0 || i >= buttons.length) return;
		if(curButton >= 0 && curButton < buttons.length) buttons[curButton].selected = false;
		curButton = i;
		buttons[curButton].selected = true;
		if(sound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
	}

	// closest button in a direction, wraps to the other side if there isn't one
	function move(dx:Int, dy:Int):Void
	{
		if(buttons.length < 1) return;
		if(curButton < 0)
		{
			select(0);
			return;
		}

		var cb:Array<Float> = buttons[curButton].getBounds();
		var cx:Float = cb[0] + cb[2] / 2;
		var cy:Float = cb[1] + cb[3] / 2;

		var best:Int = -1;
		var bestScore:Float = Math.POSITIVE_INFINITY;
		var far:Int = -1;
		var farScore:Float = Math.POSITIVE_INFINITY;

		for(i in 0...buttons.length)
		{
			if(i == curButton) continue;
			var b:Array<Float> = buttons[i].getBounds();
			var vx:Float = (b[0] + b[2] / 2) - cx;
			var vy:Float = (b[1] + b[3] / 2) - cy;
			var along:Float = vx * dx + vy * dy;
			var across:Float = Math.abs(vx * dy) + Math.abs(vy * dx);

			if(along > 1)
			{
				var score:Float = along + across * 2;
				if(score < bestScore)
				{
					bestScore = score;
					best = i;
				}
			}
			else
			{
				// other side: whichever one is furthest back wins
				var wrap:Float = along + across * 2;
				if(wrap < farScore)
				{
					farScore = wrap;
					far = i;
				}
			}
		}

		if(best != -1) select(best);
		else if(far != -1) select(far);
	}

	function activate():Void
	{
		if(curButton < 0 || curButton >= buttons.length) return;
		var e = buttons[curButton].e;
		FlxG.sound.play(Paths.sound('confirmMenu'));

		if(fromEditor)
		{
			var what:String = MenuConfig.actionName(e.action);
			var to:String = MenuConfig.targetLabel(e.action, e.target);
			showMessage('TEST: ' + what + (to.length > 0 ? ' > ' + to : ' (nothing chosen yet)'), 4);
			return;
		}

		if(e.action == 'url')
		{
			if(!MenuConfig.run(e.action, e.target)) showMessage(MenuConfig.lastError);
			return;
		}

		busy = true;
		if(!MenuConfig.run(e.action, e.target))
		{
			busy = false;
			showMessage(MenuConfig.lastError);
			FlxG.sound.play(Paths.sound('cancelMenu'));
		}
	}

	function leave():Void
	{
		busy = true;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		if(fromEditor) MusicBeatState.switchState(new CustomMenuEditorState(menuName, file));
		else if(isMain || missingFile) MusicBeatState.switchState(new TitleState());
		else MusicBeatState.switchState(new MainMenuState());
	}

	function buttonAt(x:Float, y:Float):Int
	{
		var i:Int = buttons.length - 1; // the one on top
		while(i >= 0)
		{
			if(buttons[i].hits(x, y)) return i;
			i--;
		}
		return -1;
	}

	override function update(elapsed:Float)
	{
		if(FlxG.sound.music != null && FlxG.sound.music.volume < 0.8)
			FlxG.sound.music.volume += 0.5 * elapsed;

		if(msgTimer > 0)
		{
			msgTimer -= elapsed;
			if(msgTimer <= 0) msgTxt.text = '';
		}

		if(!busy)
		{
			if(FlxG.mouse.justMoved)
			{
				var over:Int = buttonAt(FlxG.mouse.x, FlxG.mouse.y);
				if(over != -1) select(over);
			}

			if(FlxG.mouse.justPressed)
			{
				var hit:Int = buttonAt(FlxG.mouse.x, FlxG.mouse.y);
				if(hit != -1)
				{
					select(hit, false);
					activate();
				}
			}

			if(!busy)
			{
				if(controls.UI_UP_P) move(0, -1);
				if(controls.UI_DOWN_P) move(0, 1);
				if(controls.UI_LEFT_P) move(-1, 0);
				if(controls.UI_RIGHT_P) move(1, 0);

				if(controls.ACCEPT) activate();
			}

			if(!busy && controls.BACK) leave();

			#if desktop
			if(!busy && isMain && !fromEditor)
			{
				if(controls.justPressed('debug_1'))
				{
					busy = true;
					MusicBeatState.switchState(new states.editors.MasterEditorMenu());
				}
				else if(controls.justPressed('debug_2'))
				{
					busy = true;
					MusicBeatState.switchState(new EngineSettingsState());
				}
			}
			#end
		}

		super.update(elapsed);
	}
}
