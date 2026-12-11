package objects;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import backend.MenuConfig;
import backend.WeekData;

/**
 * Live preview for EngineSettingsState
 *
 * Drawn at 1280x720 on a zoomed out camera so it uses the same numbers as the real screens.
 * Kinds: none / title / menu / story / window / intro / button
**/
class EnginePreview extends FlxGroup
{
	public var cam:FlxCamera;

	var border:FlxSprite;
	var label:FlxText;
	var content:FlxGroup;

	var kind:String = '';
	var arg:String = '';
	var lastSig:String = '';
	var t:Float = 0;

	// title
	var logo:TitleLogo;
	var gf:FlxSprite;
	var enter:FlxSprite;
	var jx:Array<Float> = [];
	var bpm:Float = 102;
	var beatT:Float = 0;
	var danceLeft:Bool = false;

	// menu
	var menuItems:Array<FlxSprite> = [];
	var menuStatic:Array<Bool> = [];
	var sel:Int = 0;
	var demoT:Float = 0;
	var demoX:Float = 0;
	var demoY:Float = 0;
	var demoScale:Float = 1;

	// story
	var weekItems:Array<MenuItem> = [];
	var curWeek:Int = 0;

	// intro
	var introWords:Array<Alphabet> = [];

	public function new(x:Float, y:Float, w:Int, h:Int)
	{
		super();

		// zoom shrinks the whole 1280x720 screen into w x h
		var zoom:Float = w / 1280;
		cam = new FlxCamera(Std.int(x), Std.int(y), 1280, 720, zoom);
		cam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(cam, false);

		border = new FlxSprite(x - 4, y - 4).makeGraphic(w + 8, h + 8, FlxColor.WHITE);
		border.alpha = 0.35;
		add(border);

		label = new FlxText(x, y - 34, w, 'PREVIEW', 22);
		label.setFormat(Paths.font("vcr.ttf"), 22, 0xFFCCCCCC, LEFT);
		add(label);

		content = new FlxGroup();
		add(content);

		setKind('none');
	}

	override function destroy()
	{
		clearContent();
		if(cam != null) FlxG.cameras.remove(cam);
		super.destroy();
	}

	// public

	public function setKind(newKind:String, newArg:String = '')
	{
		if(newKind == kind && newArg == arg) return;
		kind = newKind;
		arg = newArg;
		rebuild();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(kind == 'none') return;

		var s:String = signature();
		if(s != lastSig) rebuild();

		t += elapsed;
		switch(kind)
		{
			case 'title': updateTitle(elapsed);
			case 'menu': updateMenu(elapsed);
			case 'story': updateStory();
			case 'intro': updateIntro();
		}
	}

	// helpers

	function addp<T:FlxBasic>(o:T):T
	{
		o.cameras = [cam];
		content.add(o);
		return o;
	}

	function clearContent()
	{
		for(m in content.members)
			if(m != null) m.destroy();
		content.clear();
		menuItems = [];
		menuStatic = [];
		weekItems = [];
		introWords = [];
		logo = null;
		gf = null;
		enter = null;
	}

	function signature():String
	{
		var d = ClientPrefs.data;
		return switch(kind)
		{
			case 'title': d.logoImage;
			case 'menu': d.menuSpacing + d.menuAlign + d.menuScrollDir + d.disabledMenuButtons.join(',') + d.customMenuButtons.join(',') + arg + d.menuSelectAnim;
			case 'story': d.storyScrollDir + d.storyLockDifficulty;
			case 'window': d.windowTitle + '|' + d.appIcon;
			case 'intro': d.introWords;
			default: '';
		}
	}

	function rebuild()
	{
		clearContent();
		lastSig = signature();
		t = 0;
		beatT = 0;
		sel = 0;
		demoT = 0;
		curWeek = 0;

		border.visible = label.visible = (kind != 'none');
		if(kind == 'none') return;

		var bg:FlxSprite = addp(new FlxSprite().makeGraphic(1280, 720, (kind == 'window' || kind == 'button') ? 0xFF202020 : FlxColor.BLACK));
		bg.scrollFactor.set();

		try
		{
			switch(kind)
			{
				case 'title': buildTitle();
				case 'menu': buildMenu();
				case 'story': buildStory();
				case 'window': buildWindow();
				case 'intro': buildIntro();
				case 'button': buildButton();
			}
		}
		catch(e:Dynamic)
		{
			trace('Preview failed: $e');
			var err:FlxText = addp(new FlxText(40, 300, 1200, 'Preview not available', 60));
			err.alignment = CENTER;
		}
	}

	function jf(j:Dynamic, name:String, def:Float):Float
	{
		if(j != null && Reflect.hasField(j, name))
		{
			var v:Dynamic = Reflect.field(j, name);
			if(v != null) return v;
		}
		return def;
	}

	// title screen

	function buildTitle()
	{
		var j:Dynamic = null;
		try { j = tjson.TJSON.parse(Paths.getTextFromFile('images/gfDanceTitle.json')); } catch(e:Dynamic) {}
		// gf x/y, logo x/y, enter x/y
		jx = [jf(j, 'gfx', 512), jf(j, 'gfy', 40), jf(j, 'titlex', -150), jf(j, 'titley', -100), jf(j, 'startx', 100), jf(j, 'starty', 576)];
		bpm = jf(j, 'bpm', 102);

		gf = addp(new FlxSprite());
		gf.antialiasing = ClientPrefs.data.antialiasing;
		gf.frames = Paths.getSparrowAtlas('gfDanceTitle');
		gf.animation.addByIndices('danceLeft', 'gfDance', [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], "", 24, false);
		gf.animation.addByIndices('danceRight', 'gfDance', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], "", 24, false);
		gf.animation.play('danceRight');

		logo = addp(new TitleLogo(jx[2], jx[3]));

		enter = addp(new FlxSprite());
		enter.antialiasing = ClientPrefs.data.antialiasing;
		enter.frames = Paths.getSparrowAtlas('titleEnter');
		enter.animation.addByPrefix('idle', "ENTER IDLE", 24);
		if(enter.animation.getByName('idle') == null)
			enter.animation.addByPrefix('idle', "Press Enter to Begin", 24);
		enter.animation.play('idle');
		enter.updateHitbox();
	}

	function updateTitle(elapsed:Float)
	{
		if(logo == null) return;
		var d = ClientPrefs.data;

		gf.setPosition(jx[0] + d.gfX, jx[1] + d.gfY);
		gf.scale.set(d.gfScale / 100, d.gfScale / 100);
		gf.angle = d.gfAngle;
		gf.visible = d.gfEnabled;

		enter.setPosition(jx[4] + d.enterX, jx[5] + d.enterY);
		enter.scale.set(d.enterScale / 100, d.enterScale / 100);
		enter.angle = d.enterAngle;
		enter.visible = d.enterEnabled;

		var crochet:Float = 60 / bpm;
		beatT += elapsed;
		if(beatT >= crochet)
		{
			beatT -= crochet;
			logo.beat();
			danceLeft = !danceLeft;
			if(d.gfEnabled) gf.animation.play(danceLeft ? 'danceRight' : 'danceLeft');
		}
	}

	// main menu

	function buildMenu()
	{
		var bg:FlxSprite = addp(new FlxSprite(-80).loadGraphic(Paths.image('menuBG')));
		bg.setGraphicSize(Std.int(bg.width * 1.175));
		bg.updateHitbox();
		bg.screenCenter();

		for(id in MenuConfig.getActiveButtons())
		{
			var item:FlxSprite = new FlxSprite();
			item.antialiasing = ClientPrefs.data.antialiasing;
			var isStatic:Bool = false;

			if(MenuConfig.isCustom(id))
			{
				var name:String = id.substr(7);
				var key:String = MenuConfig.getCustomTexture(name);
				if(key == null)
				{
					item.makeGraphic(400, 90, 0xFF990000);
					isStatic = true;
				}
				else if(MenuConfig.hasSpritesheet(key))
				{
					item.frames = Paths.getSparrowAtlas(key);
					item.animation.addByPrefix('idle', name + " basic", 24);
					item.animation.addByPrefix('selected', name + " white", 24);
					if(item.animation.getByName('idle') == null)
					{
						item.animation.add('idle', [0], 24);
						isStatic = true;
					}
					if(item.animation.getByName('selected') == null) item.animation.add('selected', [0], 24);
				}
				else
				{
					item.loadGraphic(Paths.image(key));
					isStatic = true;
				}
			}
			else
			{
				item.frames = Paths.getSparrowAtlas('mainmenu/menu_' + id);
				item.animation.addByPrefix('idle', id + " basic", 24);
				item.animation.addByPrefix('selected', id + " white", 24);
			}
			if(item.animation.getByName('idle') != null) item.animation.play('idle');
			item.updateHitbox();
			addp(item);
			menuItems.push(item);
			menuStatic.push(isStatic);
		}
		applySel();
	}

	function applySel()
	{
		for(i in 0...menuItems.length)
		{
			var item:FlxSprite = menuItems[i];
			item.alpha = 1;
			item.visible = true;
			item.angle = 0;
			item.scale.set(1, 1);
			if(i == sel)
			{
				if(item.animation.getByName('selected') != null) item.animation.play('selected');
				item.centerOffsets();
				if(menuStatic[i]) item.scale.set(1.08, 1.08);
			}
			else
			{
				if(item.animation.getByName('idle') != null) item.animation.play('idle');
				item.updateHitbox();
			}
		}
		layoutMenu();
		if(menuItems.length > 0)
		{
			demoX = menuItems[sel].x;
			demoY = menuItems[sel].y;
			demoScale = menuItems[sel].scale.x;
		}
	}

	function layoutMenu()
	{
		var d = ClientPrefs.data;
		var n:Int = menuItems.length;
		if(n < 1) return;
		var horizontal:Bool = (d.menuScrollDir == 'horizontal');
		var spacing:Float = d.menuSpacing;

		if(horizontal)
		{
			var gap:Float = Math.max(spacing - 100, 0);
			var xs:Array<Float> = [];
			var cursor:Float = 0;
			for(item in menuItems)
			{
				xs.push(cursor);
				cursor += item.width + gap;
			}
			var shift:Float = (1280 - menuItems[sel].width) / 2 - xs[sel];
			for(i in 0...n)
			{
				var item:FlxSprite = menuItems[i];
				item.x = xs[i] + shift;
				item.y = switch(d.menuAlign)
				{
					case 'left': 90;
					case 'right': 720 - item.height - 90;
					default: (720 - item.height) / 2;
				}
			}
		}
		else
		{
			var offset:Float = 108 - (Math.max(n, 4) - 4) * (spacing * 0.57);
			var dy:Float = 0;
			var selY:Float = sel * spacing + offset;
			if(selY > 480) dy = 480 - selY;
			for(i in 0...n)
			{
				var item:FlxSprite = menuItems[i];
				item.y = i * spacing + offset + dy;
				item.x = switch(d.menuAlign)
				{
					case 'left': 60;
					case 'right': 1280 - item.width - 60;
					default: (1280 - item.width) / 2;
				}
			}
		}
	}

	function updateMenu(elapsed:Float)
	{
		if(menuItems.length < 1) return;

		if(arg == 'select')
		{
			// preview the select anim on loop
			demoT += elapsed;
			if(demoT >= 2.4)
			{
				demoT = 0;
				applySel();
			}
			else if(demoT < 1)
				demoStep(demoT);
		}
		else if(t > 1.1)
		{
			t = 0;
			sel = (sel + 1) % menuItems.length;
			applySel();
		}
	}

	function demoStep(p:Float)
	{
		var item:FlxSprite = menuItems[sel];
		var horizontal:Bool = (ClientPrefs.data.menuScrollDir == 'horizontal');
		switch(ClientPrefs.data.menuSelectAnim)
		{
			case 'flicker':
				item.visible = (Math.floor(p / 0.06) % 2 == 0);
			case 'zoom':
				var e:Float = FlxEase.quadIn(p);
				item.scale.set(demoScale * (1 + 0.7 * e), demoScale * (1 + 0.7 * e));
				item.alpha = 1 - e;
			case 'slide':
				var e:Float = FlxEase.backIn(p);
				if(horizontal) item.y = demoY + (800 - demoY) * e;
				else if(ClientPrefs.data.menuAlign == 'left') item.x = demoX + (-item.width - 80 - demoX) * e;
				else item.x = demoX + (1360 - demoX) * e;
			case 'spin':
				var e:Float = FlxEase.quadIn(p);
				item.angle = 720 * e;
				item.scale.set(demoScale * (1 - e), demoScale * (1 - e));
			case 'shake':
				item.x = demoX + FlxG.random.float(-14, 14) * (1 - p);
				item.y = demoY + FlxG.random.float(-14, 14) * (1 - p);
			case 'pulse':
				var k:Float = 1 + 0.3 * (0.5 - 0.5 * Math.cos(p * Math.PI * 2 * 3));
				item.scale.set(demoScale * k, demoScale * k);
			default: // none
		}
	}

	// story mode

	function buildStory()
	{
		var horizontal:Bool = (ClientPrefs.data.storyScrollDir == 'horizontal');
		var lock:Bool = ClientPrefs.data.storyLockDifficulty;

		addp(new FlxSprite(0, 56).makeGraphic(1280, 386, 0xFFF9CF51));

		WeekData.reloadWeekFiles(true);
		var count:Int = Std.int(Math.min(4, WeekData.weeksList.length));
		for(i in 0...count)
		{
			try
			{
				var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
				WeekData.setDirectoryFromWeek(weekFile);
				var item:MenuItem = new MenuItem(0, 480, WeekData.weeksList[i]);
				item.horizontal = horizontal;
				item.targetY = i;
				addp(item);
				weekItems.push(item);
			}
			catch(e:Dynamic) {}
		}
		placeWeeks(true);

		addp(new FlxSprite().makeGraphic(1280, 56, FlxColor.BLACK));
		var score:FlxText = addp(new FlxText(10, 10, 0, 'WEEK SCORE:0', 32));
		score.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE);

		var hint:FlxText = addp(new FlxText(0, 650, 1280, horizontal
			? 'LEFT / RIGHT: week     UP / DOWN: difficulty'
			: 'UP / DOWN: week     LEFT / RIGHT: difficulty', 28));
		hint.setFormat(Paths.font("vcr.ttf"), 28, 0xFFCCCCCC, CENTER);

		// difficulty selector
		var ui = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		var ax:Float = horizontal ? 640 - 188 : 640 + 300;
		var ay:Float = horizontal ? 480 + 130 : 490;
		var left:FlxSprite = new FlxSprite(ax, ay);
		left.frames = ui;
		left.animation.addByPrefix('idle', 'arrow left');
		left.animation.play('idle');
		var right:FlxSprite = new FlxSprite(ax + 376, ay);
		right.frames = ui;
		right.animation.addByPrefix('idle', 'arrow right');
		right.animation.play('idle');
		if(horizontal)
		{
			left.angle = 90;
			right.angle = 90;
		}
		left.visible = right.visible = !lock;
		addp(left);
		addp(right);

		if(lock)
		{
			var lockTxt:FlxText = addp(new FlxText(ax, ay + 6, 376, 'DIFFICULTY LOCKED', 28));
			lockTxt.setFormat(Paths.font("vcr.ttf"), 28, 0xFFFF6666, CENTER);
		}
	}

	function placeWeeks(snap:Bool)
	{
		if(weekItems.length < 1) return;
		var horizontal:Bool = (ClientPrefs.data.storyScrollDir == 'horizontal');
		for(i in 0...weekItems.length)
			weekItems[i].targetY = i - curWeek;

		if(horizontal)
		{
			var gap:Float = 40;
			weekItems[curWeek].targetX = (1280 - weekItems[curWeek].width) / 2;
			for(i in curWeek + 1...weekItems.length)
				weekItems[i].targetX = weekItems[i - 1].targetX + weekItems[i - 1].width + gap;
			var j:Int = curWeek - 1;
			while(j >= 0)
			{
				weekItems[j].targetX = weekItems[j + 1].targetX - gap - weekItems[j].width;
				j--;
			}
		}
		for(item in weekItems)
		{
			if(snap)
			{
				if(horizontal)
				{
					item.x = item.targetX;
					item.y = 480;
				}
				else
				{
					item.screenCenter(X);
					item.y = item.targetY * 120 + 480;
				}
			}
			else if(!horizontal) item.screenCenter(X);
			item.alpha = (item.targetY == 0) ? 1 : 0.6;
		}
	}

	function updateStory()
	{
		if(weekItems.length < 2) return;
		if(t > 1.5)
		{
			t = 0;
			curWeek = (curWeek + 1) % weekItems.length;
			placeWeeks(false);
		}
	}

	// window title + icon

	function buildWindow()
	{
		var d = ClientPrefs.data;
		var custom:String = (d.windowTitle != null) ? d.windowTitle.trim() : '';
		var title:String = (custom.length > 0) ? custom : ClientPrefs.defaultWindowTitle;

		addp(new FlxSprite(140, 230).makeGraphic(1000, 70, 0xFF2D2D2D));
		addp(new FlxSprite(140, 300).makeGraphic(1000, 200, 0xFF111111));

		var icon:FlxSprite = new FlxSprite(160, 241);
		var loaded:Bool = false;
		#if (desktop && MODS_ALLOWED)
		if(d.appIcon != null && d.appIcon.length > 0)
		{
			var path:String = Paths.modFolders('images/appicon/' + d.appIcon + '.png');
			if(FileSystem.exists(path))
			{
				try
				{
					icon.loadGraphic(openfl.display.BitmapData.fromFile(path));
					icon.setGraphicSize(48, 48);
					icon.updateHitbox();
					loaded = true;
				}
				catch(e:Dynamic) {}
			}
		}
		#end
		if(!loaded) icon.makeGraphic(48, 48, 0xFF888888);
		addp(icon);

		var txt:FlxText = addp(new FlxText(230, 244, 880, title, 38));
		txt.setFormat(Paths.font("vcr.ttf"), 38, FlxColor.WHITE, LEFT);

		var note:FlxText = addp(new FlxText(140, 380, 1000, loaded ? 'custom icon' : 'default icon (the built-in one)', 34));
		note.setFormat(Paths.font("vcr.ttf"), 34, 0xFF888888, CENTER);
	}

	// intro text

	function buildIntro()
	{
		var raw:String = ClientPrefs.data.introWords;
		if(raw == null) raw = '';
		var words:Array<String> = [for(w in raw.split(' ')) if(w.trim().length > 0) w.trim()];
		if(words.length > 6) words = words.slice(0, 6);

		for(i in 0...words.length)
		{
			var a:Alphabet = new Alphabet(0, 200 + i * 60, words[i], true);
			a.screenCenter(X);
			a.visible = false;
			addp(a);
			introWords.push(a);
		}
		if(words.length < 1)
		{
			var none:FlxText = addp(new FlxText(0, 330, 1280, '(no text)', 48));
			none.setFormat(Paths.font("vcr.ttf"), 48, 0xFF666666, CENTER);
		}
	}

	function updateIntro()
	{
		if(introWords.length < 1) return;
		var shown:Int = Std.int(t / 0.7);
		if(shown > introWords.length + 2)
		{
			t = 0;
			shown = 0;
		}
		for(i in 0...introWords.length)
			introWords[i].visible = (i < shown);
	}

	// custom button image

	function buildButton()
	{
		var key:String = MenuConfig.getCustomTexture(arg);
		var item:FlxSprite = new FlxSprite();
		item.antialiasing = ClientPrefs.data.antialiasing;
		if(key == null)
		{
			var txt:FlxText = addp(new FlxText(0, 320, 1280, 'image not found', 56));
			txt.setFormat(Paths.font("vcr.ttf"), 56, 0xFFFF6666, CENTER);
			return;
		}
		if(MenuConfig.hasSpritesheet(key))
		{
			item.frames = Paths.getSparrowAtlas(key);
			item.animation.addByPrefix('idle', arg + " basic", 24);
			if(item.animation.getByName('idle') == null) item.animation.add('idle', [0], 24);
			item.animation.play('idle');
		}
		else item.loadGraphic(Paths.image(key));
		item.updateHitbox();
		item.screenCenter();
		addp(item);
	}
}
