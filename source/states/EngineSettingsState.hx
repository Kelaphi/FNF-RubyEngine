package states;

import backend.MenuConfig;
import backend.CustomMenu;
import objects.EnginePreview;
import states.editors.CustomMenuEditorState;

/**
 * Engine Settings, press 8 on the main menu
 *
 * General - window title, app icon, intro text
 * Title Screen - logo anim, GF and Press Enter position/rotation/size
 * Main Menu - alignment, scrolling, spacing, select anim, buttons
 * Story Mode - lock difficulty, scroll direction
 *
 * Everything saves in ClientPrefs
**/
class EngineSettingsState extends MusicBeatState
{
	// set this before opening to start in a sub menu like 'cmenus' (the Custom Menu Editor does it when you leave)
	public static var startMode:String = 'main';

	// which menu you're in: main / general / title / menu / story / buttons / pickImage / pickAction / pickTarget / cmenus / cmenuopts
	var mode:String = 'main';
	var curMenu:String = ''; // custom menu that's open in cmenuopts
	var deleteArmed:Bool = false;
	var keys:Array<String> = [];
	var labels:Array<String> = [];
	var curSelected:Int = 0;

	var grpTexts:FlxTypedGroup<Alphabet>;
	var barBG:FlxSprite;
	var crumbTxt:FlxText;
	var hintTxt:FlxText;
	var titleTxt:FlxText;
	var descTxt:FlxText;
	var preview:EnginePreview;

	// temporary message that covers the description
	var msg:String = '';
	var msgTimer:Float = 0;

	// text typing crap
	var typing:Bool = false;
	var typeBuffer:String = '';
	var typeLabel:String = '';
	var typeCallback:String->Void = null;
	var typeLive:String->Void = null; // for the live preview
	var typeCancel:Void->Void = null;
	var typeBlink:Float = 0;
	var holdBack:Float = 0;

	// the custom button you're making right now
	var newImage:String = '';
	var newAction:String = 'state';

	// title screen entries: [label, SaveVariables field, type, min, max, step]
	static var titleEntries:Array<Array<Dynamic>> = [
		['Logo Image', 'logoImage', 'logo'],
		['Logo Animation', 'logoAnim', 'anim'],
		['Logo X', 'logoX', 'num', -1280, 1280, 5],
		['Logo Y', 'logoY', 'num', -720, 720, 5],
		['Logo Angle', 'logoAngle', 'num', -360, 360, 5],
		['Logo Size', 'logoScale', 'num', 10, 300, 5],
		['GF Dance', 'gfEnabled', 'bool'],
		['GF X', 'gfX', 'num', -1280, 1280, 5],
		['GF Y', 'gfY', 'num', -720, 720, 5],
		['GF Angle', 'gfAngle', 'num', -360, 360, 5],
		['GF Size', 'gfScale', 'num', 10, 300, 5],
		['Press Enter Text', 'enterEnabled', 'bool'],
		['Enter X', 'enterX', 'num', -1280, 1280, 5],
		['Enter Y', 'enterY', 'num', -720, 720, 5],
		['Enter Angle', 'enterAngle', 'num', -360, 360, 5],
		['Enter Size', 'enterScale', 'num', 10, 300, 5]
	];
	var holdTimer:Float = 0;
	var holdRepeat:Float = 0;

	override function create()
	{
		// camera first or MusicBeatState.create() eats the preview camera, learned that the hard way
		initPsychCamera();

		FlxG.camera.bgColor = FlxColor.BLACK;
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Engine Settings", null);
		#end

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.scrollFactor.set();
		bg.color = 0xFF353535;
		add(bg);

		preview = new EnginePreview(700, 130, 560, 315);
		add(preview);

		grpTexts = new FlxTypedGroup<Alphabet>();
		add(grpTexts);

		hintTxt = new FlxText(20, 8, FlxG.width - 40, 'UP / DOWN: select     LEFT / RIGHT: change     ENTER: open / edit     BACKSPACE: back', 18);
		hintTxt.setFormat(Paths.font("vcr.ttf"), 18, 0xFF999999, LEFT);
		hintTxt.scrollFactor.set();
		add(hintTxt);

		crumbTxt = new FlxText(20, 38, FlxG.width - 40, '', 36);
		crumbTxt.setFormat(Paths.font("vcr.ttf"), 36, FlxColor.WHITE, LEFT);
		crumbTxt.scrollFactor.set();
		add(crumbTxt);

		barBG = new FlxSprite(0, FlxG.height - 96).makeGraphic(FlxG.width, 96, 0xFF000000);
		barBG.alpha = 0.6;
		add(barBG);

		titleTxt = new FlxText(0, barBG.y + 6, FlxG.width, '', 32);
		titleTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER);
		titleTxt.scrollFactor.set();
		add(titleTxt);

		descTxt = new FlxText(20, barBG.y + 46, FlxG.width - 40, '', 22);
		descTxt.setFormat(Paths.font("vcr.ttf"), 22, 0xFFCCCCCC, CENTER);
		descTxt.scrollFactor.set();
		add(descTxt);

		mode = startMode;
		startMode = 'main';
		rebuild();

		FlxG.mouse.visible = false;
		super.create();
	}

	override function destroy()
	{
		stopTyping();
		super.destroy();
	}

	// names

	function getTitleEntry(label:String):Array<Dynamic>
	{
		for(e in titleEntries)
			if(e[0] == label) return e;
		return null;
	}

	function selectAnimName(id:String):String
	{
		return switch(id)
		{
			case 'none': 'None (instant)';
			case 'zoom': 'Zoom';
			case 'slide': 'Slide Out';
			case 'spin': 'Spin';
			case 'shake': 'Shake';
			case 'pulse': 'Pulse';
			default: 'Flicker (Default)';
		}
	}

	function animName(id:String):String
	{
		return switch(id)
		{
			case 'none': 'None';
			case 'squish': 'Squish';
			case 'spin': 'Spin';
			default: 'Bumpin (Default)';
		}
	}

	// spritesheet logos bring their own anim
	function logoIsSheet():Bool
	{
		var info = MenuConfig.getLogoInfo(ClientPrefs.data.logoImage);
		return info != null && info.sheet;
	}

	function titleValueText(e:Array<Dynamic>):String
	{
		var field:String = e[1];
		var type:String = e[2];
		var v:Dynamic = Reflect.field(ClientPrefs.data, field);
		if(type == 'logo') return (Std.string(v).length > 0) ? Std.string(v) : 'DEFAULT';
		if(type == 'anim') return logoIsSheet() ? 'SPRITESHEET (plays its own)' : animName(Std.string(v));
		if(type == 'bool') return (v == true) ? 'ON' : 'OFF';

		var s:String = Std.string(v);
		if(field.endsWith('Scale')) s += '%';
		else if(field.endsWith('Angle')) s += ' degrees';
		return s;
	}

	function crumb():String
	{
		var part:String = switch(mode)
		{
			case 'general': 'GENERAL';
			case 'title': 'TITLE SCREEN';
			case 'menu': 'MAIN MENU';
			case 'story': 'STORY MODE';
			case 'buttons': 'MAIN MENU > BUTTONS';
			case 'pickImage' | 'pickAction' | 'pickTarget': 'MAIN MENU > BUTTONS > NEW BUTTON';
			case 'cmenus': 'CUSTOM MENUS';
			case 'cmenuopts': 'CUSTOM MENUS > ' + curMenu.toUpperCase();
			default: '';
		}
		return 'ENGINE SETTINGS' + (part.length > 0 ? ' > ' + part : '');
	}

	inline function isSettingsMode():Bool
		return mode == 'general' || mode == 'menu' || mode == 'story';

	inline function isDisabled(id:String):Bool
		return ClientPrefs.data.disabledMenuButtons.contains(id);

	function isMainMenu(name:String):Bool
		return name != null && name.length > 0 && CustomMenu.safeName(ClientPrefs.data.customMainMenu) == CustomMenu.safeName(name);

	// the lists

	function rebuild(?select:Int)
	{
		keys = [];
		labels = [];

		switch(mode)
		{
			case 'main':
				for(k in ['General', 'Title Screen', 'Main Menu', 'Story Mode', 'Custom Menus', 'Reset To Defaults'])
				{
					keys.push(k);
					labels.push(k);
				}
			case 'general':
				for(k in ['Window Title', 'Intro Text', 'Application Icon'])
				{
					keys.push(k);
					labels.push(k);
				}
				addBack();
			case 'menu':
				for(k in ['Button Alignment', 'Scroll Direction', 'Button Spacing', 'Select Animation', 'Edit Buttons'])
				{
					keys.push(k);
					labels.push(k);
				}
				addBack();
			case 'story':
				for(k in ['Story Lock Difficulty', 'Story Scroll Direction'])
				{
					keys.push(k);
					labels.push(k);
				}
				addBack();
			case 'title':
				for(e in titleEntries)
				{
					keys.push(e[0]);
					labels.push(e[0]);
				}
				keys.push('__resettitle');
				labels.push('Reset Title Screen');
				addBack();
			case 'buttons':
				for(id in MenuConfig.builtinButtons)
				{
					keys.push(id);
					labels.push(MenuConfig.prettyName(id) + (isDisabled(id) ? ' OFF' : ' ON'));
				}
				for(b in MenuConfig.getCustomButtons())
				{
					keys.push('custom:' + b.image);
					labels.push(MenuConfig.prettyName('custom:' + b.image));
				}
				keys.push('__add');
				labels.push('Add Custom Button');
				addBack();
			case 'pickImage':
				for(name in MenuConfig.scanCustomImages())
				{
					keys.push(name);
					labels.push(MenuConfig.sanitize(name));
				}
				keys.push('__type');
				labels.push('Type Image Name');
			case 'pickAction':
				for(a in MenuConfig.actionTypes)
				{
					keys.push(a);
					labels.push(MenuConfig.actionName(a));
				}
			case 'pickTarget':
				for(t in MenuConfig.listTargets(newAction))
				{
					keys.push(t);
					var nice:String = (newAction == 'state') ? MenuConfig.stateLabel(t) : MenuConfig.sanitize(t);
					labels.push(nice.length > 0 ? nice : t);
				}
				if(keys.length < 1)
				{
					keys.push('__back');
					labels.push('Nothing here yet (Back)');
				}
			case 'cmenus':
				for(name in CustomMenu.list())
				{
					keys.push(name);
					var shown:String = MenuConfig.sanitize(name);
					labels.push((shown.length > 0 ? shown : name) + (isMainMenu(name) ? ' (main)' : ''));
				}
				keys.push('__new');
				labels.push('Create New Menu');
				addBack();
			case 'cmenuopts':
				keys.push('__edit');
				labels.push('Edit Menu');
				keys.push('__main');
				labels.push('Main Menu ' + (isMainMenu(curMenu) ? 'ON' : 'OFF'));
				keys.push('__delete');
				labels.push(deleteArmed ? 'Really Delete? Press Enter' : 'Delete Menu');
				addBack();
		}

		for(m in grpTexts.members)
			if(m != null) m.destroy();
		grpTexts.clear();

		for(i in 0...labels.length)
		{
			var leText:Alphabet = new Alphabet(60, 300, labels[i], true);
			leText.setScale(0.6);
			leText.isMenuItem = true;
			leText.distancePerItem.set(12, 62);
			leText.targetY = i;
			grpTexts.add(leText);
			leText.snapToPosition();
		}

		if(select != null) curSelected = select;
		if(curSelected >= keys.length) curSelected = keys.length - 1;
		if(curSelected < 0) curSelected = 0;
		updateInfo();
	}

	function addBack()
	{
		keys.push('__back');
		labels.push('Back');
	}

	function updatePreview(key:String)
	{
		var kind:String = 'none';
		var arg:String = '';
		switch(mode)
		{
			case 'main':
				kind = switch(key)
				{
					case 'General': 'window';
					case 'Title Screen': 'title';
					case 'Main Menu': 'menu';
					case 'Story Mode': 'story';
					default: 'none';
				}
			case 'general':
				if(key == 'Window Title' || key == 'Application Icon') kind = 'window';
				else if(key == 'Intro Text') kind = 'intro';
			case 'title':
				kind = 'title';
			case 'menu':
				if(key != '__back') kind = 'menu';
				if(key == 'Select Animation') arg = 'select';
			case 'story':
				if(key != '__back') kind = 'story';
			case 'buttons':
				kind = 'menu';
			case 'pickImage':
				if(key != '__type')
				{
					kind = 'button';
					arg = key;
				}
			default:
		}
		preview.setKind(kind, arg);
	}

	function updateInfo()
	{
		if(typing) return;
		var key:String = keys[curSelected];
		var title:String = '';
		var desc:String = '';
		crumbTxt.text = crumb();

		if(key == '__back')
		{
			title = 'Back';
			desc = 'ENTER or BACKSPACE to go back.';
		}
		else switch(mode)
		{
			case 'main':
				switch(key)
				{
					case 'General':
						title = 'General';
						desc = 'Window title, application icon and the intro text.';
					case 'Title Screen':
						title = 'Title Screen';
						desc = 'Logo animation, GF and the "Press Enter" text: position, rotation and size.';
					case 'Main Menu':
						title = 'Main Menu';
						desc = 'Button alignment, scrolling, spacing, select animation and the buttons themselves.';
					case 'Story Mode':
						title = 'Story Mode';
						desc = 'Lock the difficulty and change how the weeks scroll.';
					case 'Custom Menus':
						title = 'Custom Menus';
						desc = 'Design your own menus with the editor: images, text, shapes and buttons that open anything. Pick one as your main menu.';
					case 'Reset To Defaults':
						title = 'Reset To Defaults';
						desc = 'ENTER to reset every setting in Engine Settings (custom buttons are removed too).';
				}
			case 'general' | 'menu' | 'story':
				switch(key)
				{
					case 'Window Title':
						var t:String = ClientPrefs.data.windowTitle.trim();
						title = 'Window Title: ' + (t.length > 0 ? t : '(default) ' + ClientPrefs.defaultWindowTitle);
						desc = 'ENTER to type a new title. Leave it empty to go back to the default.';
					case 'Intro Text':
						var t:String = ClientPrefs.data.introWords.trim();
						title = 'Intro Text: ' + (t.length > 0 ? t : '(nothing)');
						desc = 'The words shown one by one at the end of the title intro. Separate them with spaces (max 6).';
					case 'Application Icon':
						var ic:String = ClientPrefs.data.appIcon;
						title = 'Application Icon: < ' + (ic.length > 0 ? ic : 'DEFAULT') + ' >';
						desc = 'LEFT / RIGHT to pick a PNG from mods/images/appicon (ENTER = next one). Going back to DEFAULT applies after a restart.';
					case 'Button Alignment':
						title = 'Button Alignment: < ' + ClientPrefs.data.menuAlign.toUpperCase() + ' >';
						desc = (ClientPrefs.data.menuScrollDir == 'horizontal')
							? 'LEFT / RIGHT to change. Horizontal menu: left = top, center = middle, right = bottom.'
							: 'LEFT / RIGHT to change. Where the main menu buttons sit on the screen.';
					case 'Scroll Direction':
						title = 'Scroll Direction: < ' + ClientPrefs.data.menuScrollDir.toUpperCase() + ' >';
						desc = 'LEFT / RIGHT to change. Vertical scrolls with UP / DOWN, horizontal with LEFT / RIGHT.';
					case 'Button Spacing':
						title = 'Button Spacing: < ' + ClientPrefs.data.menuSpacing + ' >';
						desc = 'LEFT / RIGHT to change by 10, hold to go faster (default 140, range 60 - 400).';
					case 'Select Animation':
						title = 'Select Animation: < ' + selectAnimName(ClientPrefs.data.menuSelectAnim) + ' >';
						desc = 'LEFT / RIGHT to change. What the main menu button does when you accept it (see the preview).';
					case 'Edit Buttons':
						title = 'Main Menu Buttons';
						desc = 'ENTER to enable / disable buttons and create custom ones.';
					case 'Story Lock Difficulty':
						title = 'Lock Difficulty: < ' + (ClientPrefs.data.storyLockDifficulty ? 'ON' : 'OFF') + ' >';
						desc = 'LEFT / RIGHT or ENTER to toggle. When ON, story mode can not change difficulty and always uses the first one.';
					case 'Story Scroll Direction':
						title = 'Story Scroll Direction: < ' + ClientPrefs.data.storyScrollDir.toUpperCase() + ' >';
						desc = 'LEFT / RIGHT to change. Horizontal: LEFT / RIGHT pick the week, UP / DOWN pick the difficulty.';
				}
			case 'title':
				title = 'TITLE SCREEN';
				var te = getTitleEntry(key);
				if(te != null)
				{
					title = key + ': < ' + titleValueText(te) + ' >';
					desc = switch(te[2])
					{
						case 'logo': 'LEFT / RIGHT to pick a PNG (or PNG + XML spritesheet) from mods/images/logos. It is scaled to the size of the original logo automatically; Logo Size is applied on top.';
						case 'anim': logoIsSheet()
							? 'This logo is a spritesheet, so it plays its own animation on every beat and the coded ones are turned off. Pick a single PNG to use them.'
							: 'LEFT / RIGHT: None, Bumpin (default), Squish (grows up from flat, like the squish gif) or Spin (slow, not on the beat).';
						case 'bool': 'LEFT / RIGHT or ENTER to turn it on or off.';
						default: 'LEFT / RIGHT to change by ' + te[5] + ' (hold to go faster). Positions are added to the title json values.';
					}
				}
				else if(key == '__resettitle')
				{
					title = 'Reset Title Screen';
					desc = 'ENTER to reset every title screen setting.';
				}
			case 'buttons':
				title = 'MAIN MENU BUTTONS';
				if(key == '__add')
					desc = 'ENTER to create a button from an image in mods/images/mainmenu.';
				else if(MenuConfig.isCustom(key))
				{
					var b = MenuConfig.getCustomButton(key);
					title = 'Custom Button: ' + key.substr(7);
					desc = (b != null ? MenuConfig.actionName(b.action) + ': ' + MenuConfig.targetLabel(b.action, b.target) : '')
						+ '. Press DELETE to remove it.';
				}
				else
				{
					title = MenuConfig.prettyName(key) + ': ' + (isDisabled(key) ? 'DISABLED' : 'ENABLED');
					desc = 'ENTER or LEFT / RIGHT to turn this button on or off.';
				}
			case 'pickImage':
				title = 'NEW BUTTON: PICK A TEXTURE';
				desc = (keys.length > 1)
					? 'Images found in mods/images/mainmenu. ENTER to select.'
					: 'No images found in mods/images/mainmenu. Add a PNG there, or type its name.';
			case 'pickAction':
				title = 'NEW BUTTON: WHAT DOES IT DO?';
				desc = 'Choose what happens when the button is selected.';
			case 'pickTarget':
				title = 'NEW BUTTON: ' + MenuConfig.actionName(newAction).toUpperCase();
				desc = switch(newAction)
				{
					case 'song': 'The song it plays. Each button plays the default difficulty.';
					case 'week': 'The story week it starts.';
					case 'category': 'The Freeplay category it opens (made in the Freeplay Editor).';
					case 'menu': 'The custom menu it opens (made in Engine Settings > Custom Menus).';
					default: 'The menu it opens.';
				}
			case 'cmenus':
				title = 'CUSTOM MENUS';
				if(key == '__new') desc = 'ENTER to type a name and open the editor with an empty menu.';
				else desc = 'ENTER to edit, delete or use "' + key + '" as your main menu. Buttons can open it with "Open A Custom Menu".';
			case 'cmenuopts':
				title = curMenu.toUpperCase();
				desc = switch(key)
				{
					case '__edit': 'ENTER to open the editor.';
					case '__main': 'ENTER to turn this on or off. When on, it replaces the normal main menu (BACK goes to the title screen).';
					case '__delete': deleteArmed ? 'ENTER again to delete the file for good, any other key cancels.' : 'ENTER to delete this menu file.';
					default: '';
				}
		}

		titleTxt.text = title;
		descTxt.text = (msgTimer > 0) ? msg : desc;
		updatePreview(key);
	}

	function showMessage(text:String)
	{
		msg = text;
		msgTimer = 3;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		if(!typing) descTxt.text = text;
	}

	// typing

	function startTyping(label:String, start:String, callback:String->Void, ?live:String->Void, ?cancel:Void->Void)
	{
		typing = true;
		typeLabel = label;
		typeBuffer = start;
		typeCallback = callback;
		typeLive = live;
		typeCancel = cancel;
		typeBlink = 0;

		ClientPrefs.toggleVolumeKeys(false); // so typing 0/+/- doesn't mess with the volume
		#if !html5
		var window = FlxG.stage.application.window;
		window.onTextInput.add(onTextInput);
		window.textInputEnabled = true;
		#end
		updateTyping();
	}

	function stopTyping()
	{
		if(!typing) return;
		typing = false;
		#if !html5
		var window = FlxG.stage.application.window;
		window.onTextInput.remove(onTextInput);
		window.textInputEnabled = false;
		#end
		ClientPrefs.toggleVolumeKeys(true);
	}

	function onTextInput(text:String)
	{
		if(!typing) return;
		for(i in 0...text.length)
		{
			var code:Int = text.charCodeAt(i);
			if(code < 32 || code == 127 || text.charAt(i) == '|') continue;
			if(typeBuffer.length < 80) typeBuffer += text.charAt(i);
		}
		if(typeLive != null) typeLive(typeBuffer);
		updateTyping();
	}

	function updateTyping()
	{
		titleTxt.text = typeLabel + ': ' + typeBuffer + ((Math.floor(typeBlink * 2) % 2 == 0) ? '_' : ' ');
		descTxt.text = 'Type with your keyboard. ENTER to confirm, ESCAPE to cancel.';
	}

	function updateTypingInput(elapsed:Float)
	{
		typeBlink += elapsed;

		if(FlxG.keys.justPressed.BACKSPACE || (FlxG.keys.pressed.BACKSPACE && (holdBack += elapsed) > 0.5))
		{
			if(typeBuffer.length > 0) typeBuffer = typeBuffer.substr(0, typeBuffer.length - 1);
			if(FlxG.keys.pressed.BACKSPACE && holdBack > 0.5) holdBack = 0.45;
			if(typeLive != null) typeLive(typeBuffer);
		}
		if(!FlxG.keys.pressed.BACKSPACE) holdBack = 0;

		if(FlxG.keys.justPressed.ESCAPE)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			var cancel:Void->Void = typeCancel;
			stopTyping();
			if(cancel != null) cancel();
			updateInfo();
			return;
		}
		if(FlxG.keys.justPressed.ENTER)
		{
			FlxG.sound.play(Paths.sound('confirmMenu'));
			var value:String = typeBuffer;
			var cb:String->Void = typeCallback;
			stopTyping();
			updateInfo();
			if(cb != null) cb(value);
			return;
		}
		updateTyping();
	}

	// main loop

	override function update(elapsed:Float)
	{
		if(msgTimer > 0)
		{
			msgTimer -= elapsed;
			if(msgTimer <= 0 && !typing) updateInfo();
		}

		if(typing)
		{
			updateTypingInput(elapsed);
			updateList();
			super.update(elapsed);
			return;
		}

		if(controls.UI_UP_P) changeSelection(-1);
		if(controls.UI_DOWN_P) changeSelection(1);

		if(controls.UI_LEFT_P) changeValue(-1);
		if(controls.UI_RIGHT_P) changeValue(1);

		if(controls.UI_LEFT || controls.UI_RIGHT)
		{
			holdTimer += elapsed;
			if(holdTimer > 0.5)
			{
				holdRepeat += elapsed;
				while(holdRepeat > 0.04)
				{
					holdRepeat -= 0.04;
					changeValue(controls.UI_LEFT ? -1 : 1, true);
				}
			}
		}
		else
		{
			holdTimer = 0;
			holdRepeat = 0;
		}

		if(controls.BACK) goBack();
		else if(controls.ACCEPT) accept();
		else if(FlxG.keys.justPressed.DELETE && mode == 'buttons') deleteCustom();

		updateList();
		super.update(elapsed);
	}

	function updateList()
	{
		var bullShit:Int = 0;
		for(item in grpTexts.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;
			var dist:Int = Std.int(Math.abs(item.targetY));
			item.alpha = (dist == 0) ? 1 : Math.max(0.6 - dist * 0.12, 0.15);
			item.visible = (dist <= 4);
		}
	}

	function changeSelection(change:Int)
	{
		if(deleteArmed)
		{
			deleteArmed = false;
			rebuild();
		}
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		curSelected += change;
		if(curSelected < 0) curSelected = keys.length - 1;
		if(curSelected >= keys.length) curSelected = 0;
		updateInfo();
	}

	function goBack()
	{
		FlxG.sound.play(Paths.sound('cancelMenu'));
		switch(mode)
		{
			case 'main':
				ClientPrefs.saveSettings();
				MusicBeatState.switchState(new MainMenuState());
			case 'general':
				mode = 'main';
				rebuild(0);
			case 'title':
				mode = 'main';
				rebuild(1);
			case 'menu':
				mode = 'main';
				rebuild(2);
			case 'story':
				mode = 'main';
				rebuild(3);
			case 'buttons':
				mode = 'menu';
				rebuild(4);
			case 'pickImage':
				mode = 'buttons';
				rebuild(0);
				curSelected = MenuConfig.builtinButtons.length + MenuConfig.getCustomButtons().length; // "Add Custom Button" is the last one
				updateInfo();
			case 'pickAction':
				mode = 'pickImage';
				rebuild(0);
			case 'pickTarget':
				mode = 'pickAction';
				rebuild(0);
			case 'cmenus':
				mode = 'main';
				rebuild(4);
			case 'cmenuopts':
				deleteArmed = false;
				mode = 'cmenus';
				rebuild(0);
				var at:Int = keys.indexOf(curMenu);
				if(at >= 0) curSelected = at;
				updateInfo();
		}
	}

	// LEFT / RIGHT
	function changeValue(dir:Int, repeating:Bool = false)
	{
		var key:String = keys[curSelected];
		if(mode == 'title')
		{
			var e = getTitleEntry(key);
			if(e == null) return;
			var field:String = e[1];
			var type:String = e[2];
			if(type == 'num')
			{
				var cur:Int = Reflect.field(ClientPrefs.data, field);
				var step:Int = e[5];
				var next:Int = Std.int(FlxMath.bound(cur + dir * step, e[3], e[4]));
				if(next == cur) return;
				Reflect.setProperty(ClientPrefs.data, field, next);
			}
			else if(repeating) return;
			else if(type == 'bool')
				Reflect.setProperty(ClientPrefs.data, field, !(Reflect.field(ClientPrefs.data, field) == true));
			else if(type == 'logo')
			{
				var logos:Array<String> = [''].concat(MenuConfig.scanLogos());
				var li:Int = logos.indexOf(ClientPrefs.data.logoImage);
				if(li < 0) li = 0;
				ClientPrefs.data.logoImage = logos[(li + dir + logos.length) % logos.length];
			}
			else if(type == 'anim')
			{
				if(logoIsSheet())
				{
					showMessage('This logo is a spritesheet and plays its own animation.');
					return;
				}
				var order:Array<String> = ['none', 'bump', 'squish', 'spin'];
				var idx:Int = order.indexOf(ClientPrefs.data.logoAnim);
				ClientPrefs.data.logoAnim = order[(idx + dir + order.length) % order.length];
			}
			if(!repeating) FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			updateInfo();
			return;
		}
		if(repeating && key != 'Button Spacing') return;
		if(isSettingsMode())
		{
			switch(key)
			{
				case 'Button Alignment':
					var order:Array<String> = ['left', 'center', 'right'];
					var idx:Int = order.indexOf(ClientPrefs.data.menuAlign);
					idx = (idx + dir + order.length) % order.length;
					ClientPrefs.data.menuAlign = order[idx];
				case 'Scroll Direction':
					ClientPrefs.data.menuScrollDir = (ClientPrefs.data.menuScrollDir == 'vertical') ? 'horizontal' : 'vertical';
				case 'Button Spacing':
					ClientPrefs.data.menuSpacing = Std.int(FlxMath.bound(ClientPrefs.data.menuSpacing + dir * 10, 60, 400));
				case 'Select Animation':
					var anims:Array<String> = ['flicker', 'none', 'zoom', 'slide', 'spin', 'shake', 'pulse'];
					var ai:Int = anims.indexOf(ClientPrefs.data.menuSelectAnim);
					ClientPrefs.data.menuSelectAnim = anims[(ai + dir + anims.length) % anims.length];
				case 'Application Icon':
					var icons:Array<String> = [''].concat(MenuConfig.scanIcons());
					var ii:Int = icons.indexOf(ClientPrefs.data.appIcon);
					if(ii < 0) ii = 0;
					ClientPrefs.data.appIcon = icons[(ii + dir + icons.length) % icons.length];
					if(ClientPrefs.data.appIcon.length > 0)
					{
						if(!ClientPrefs.applyWindowIcon()) showMessage('Could not load that icon (it needs to be a valid PNG).');
					}
					else showMessage('Default icon selected, it comes back the next time you start the game.');
				case 'Story Lock Difficulty':
					ClientPrefs.data.storyLockDifficulty = !ClientPrefs.data.storyLockDifficulty;
				case 'Story Scroll Direction':
					ClientPrefs.data.storyScrollDir = (ClientPrefs.data.storyScrollDir == 'vertical') ? 'horizontal' : 'vertical';
				default:
					return;
			}
			if(!repeating) FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			updateInfo();
		}
		else if(mode == 'buttons' && MenuConfig.builtinButtons.contains(key))
			toggleButton(key);
	}

	function toggleButton(id:String)
	{
		var list:Array<String> = ClientPrefs.data.disabledMenuButtons;
		if(list.contains(id)) list.remove(id);
		else list.push(id);
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
		rebuild();
	}

	function deleteCustom()
	{
		var key:String = keys[curSelected];
		if(!MenuConfig.isCustom(key)) return;
		var image:String = key.substr(7);
		var kept:Array<String> = [];
		for(s in ClientPrefs.data.customMenuButtons)
		{
			var b = MenuConfig.decode(s);
			if(b == null || b.image != image) kept.push(s);
		}
		ClientPrefs.data.customMenuButtons = kept;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		rebuild();
	}

	function openMode(newMode:String)
	{
		FlxG.sound.play(Paths.sound('confirmMenu'));
		mode = newMode;
		rebuild(0);
	}

	// ENTER, do the thing
	function accept()
	{
		var key:String = keys[curSelected];
		if(key == '__back')
		{
			goBack();
			return;
		}

		switch(mode)
		{
			case 'main':
				switch(key)
				{
					case 'General': openMode('general');
					case 'Title Screen': openMode('title');
					case 'Main Menu': openMode('menu');
					case 'Story Mode': openMode('story');
					case 'Custom Menus': openMode('cmenus');
					case 'Reset To Defaults': resetEverything();
				}
			case 'general' | 'menu' | 'story':
				switch(key)
				{
					case 'Window Title':
						FlxG.sound.play(Paths.sound('scrollMenu'));
						var oldTitle:String = ClientPrefs.data.windowTitle;
						startTyping('Window Title', oldTitle, function(value:String)
						{
							ClientPrefs.data.windowTitle = value.trim();
							ClientPrefs.applyWindowTitle();
							updateInfo();
						},
						function(live:String) ClientPrefs.data.windowTitle = live,
						function() ClientPrefs.data.windowTitle = oldTitle);
					case 'Intro Text':
						FlxG.sound.play(Paths.sound('scrollMenu'));
						var oldIntro:String = ClientPrefs.data.introWords;
						startTyping('Intro Text', oldIntro, function(value:String)
						{
							ClientPrefs.data.introWords = value.trim();
							updateInfo();
						},
						function(live:String) ClientPrefs.data.introWords = live,
						function() ClientPrefs.data.introWords = oldIntro);
					case 'Edit Buttons':
						openMode('buttons');
					default:
						changeValue(1);
				}
			case 'title':
				if(key == '__resettitle')
				{
					FlxG.sound.play(Paths.sound('confirmMenu'));
					resetTitleSettings();
					updateInfo();
					showMessage('Title screen settings were reset.');
				}
				else changeValue(1);
			case 'buttons':
				if(key == '__add') openMode('pickImage');
				else if(MenuConfig.builtinButtons.contains(key))
					toggleButton(key);
			case 'pickImage':
				FlxG.sound.play(Paths.sound('confirmMenu'));
				if(key == '__type')
				{
					startTyping('Image name', '', function(value:String)
					{
						value = value.trim();
						if(value.length < 1) return;
						chooseImage(value);
					});
				}
				else chooseImage(key);
			case 'pickAction':
				FlxG.sound.play(Paths.sound('confirmMenu'));
				newAction = key;
				if(key == 'url')
				{
					startTyping('Link', 'https://', function(value:String)
					{
						value = value.trim();
						if(value.length < 1 || value == 'https://') return;
						finishAdd('url', value);
					});
				}
				else
				{
					if(MenuConfig.listTargets(key).length < 1)
					{
						showMessage(switch(key)
						{
							case 'song': 'No songs were found.';
							case 'week': 'No weeks were found.';
							case 'category': 'No Freeplay categories yet. Make some in the Freeplay Editor first.';
							case 'menu': 'No custom menus yet. Make one in Engine Settings > Custom Menus first.';
							default: 'Nothing to pick here.';
						});
						return;
					}
					mode = 'pickTarget';
					rebuild(0);
				}
			case 'pickTarget':
				FlxG.sound.play(Paths.sound('confirmMenu'));
				finishAdd(newAction, key);
			case 'cmenus':
				if(key == '__new')
				{
					FlxG.sound.play(Paths.sound('scrollMenu'));
					startTyping('Menu name', '', function(value:String)
					{
						var name:String = CustomMenu.safeName(value);
						if(name.length < 1)
						{
							showMessage('Use letters, numbers, spaces, - or _ in the name.');
							return;
						}
						if(CustomMenu.exists(name))
						{
							showMessage('A menu called "' + name + '" already exists.');
							return;
						}
						try
						{
							CustomMenu.save(name, CustomMenu.defaults());
						}
						catch(e:Dynamic)
						{
							showMessage('Could not create the file: ' + Std.string(e));
							return;
						}
						MusicBeatState.switchState(new CustomMenuEditorState(name));
					});
				}
				else
				{
					FlxG.sound.play(Paths.sound('confirmMenu'));
					curMenu = key;
					deleteArmed = false;
					mode = 'cmenuopts';
					rebuild(0);
				}
			case 'cmenuopts':
				switch(key)
				{
					case '__edit':
						FlxG.sound.play(Paths.sound('confirmMenu'));
						ClientPrefs.saveSettings();
						MusicBeatState.switchState(new CustomMenuEditorState(curMenu));
					case '__main':
						FlxG.sound.play(Paths.sound('confirmMenu'));
						ClientPrefs.data.customMainMenu = isMainMenu(curMenu) ? '' : curMenu;
						ClientPrefs.saveSettings();
						rebuild();
						showMessage(isMainMenu(curMenu) ? 'This menu is now the main menu.' : 'The normal main menu is back.');
					case '__delete':
						if(!deleteArmed)
						{
							deleteArmed = true;
							FlxG.sound.play(Paths.sound('scrollMenu'));
							rebuild();
						}
						else
						{
							deleteArmed = false;
							if(isMainMenu(curMenu)) ClientPrefs.data.customMainMenu = '';
							var gone:Bool = CustomMenu.delete(curMenu);
							var name:String = curMenu;
							goBack();
							showMessage(gone ? 'Deleted "' + name + '".' : 'Could not delete "' + name + '".');
						}
				}
		}
	}

	function resetEverything()
	{
		FlxG.sound.play(Paths.sound('confirmMenu'));
		var d = ClientPrefs.defaultData;
		ClientPrefs.data.windowTitle = d.windowTitle;
		ClientPrefs.data.introWords = d.introWords;
		ClientPrefs.data.menuAlign = d.menuAlign;
		ClientPrefs.data.menuScrollDir = d.menuScrollDir;
		ClientPrefs.data.menuSpacing = d.menuSpacing;
		ClientPrefs.data.menuSelectAnim = d.menuSelectAnim;
		ClientPrefs.data.appIcon = d.appIcon;
		ClientPrefs.data.storyLockDifficulty = d.storyLockDifficulty;
		ClientPrefs.data.storyScrollDir = d.storyScrollDir;
		resetTitleSettings();
		ClientPrefs.data.disabledMenuButtons = [];
		ClientPrefs.data.customMenuButtons = [];
		ClientPrefs.data.customMainMenu = '';
		ClientPrefs.applyWindowTitle();
		showMessage('Everything was reset to the defaults.');
	}

	function resetTitleSettings()
	{
		for(e in titleEntries)
		{
			var field:String = e[1];
			Reflect.setProperty(ClientPrefs.data, field, Reflect.field(ClientPrefs.defaultData, field));
		}
	}

	function chooseImage(name:String)
	{
		if(MenuConfig.getCustomTexture(name) == null)
		{
			showMessage('Could not find mainmenu/' + name + '.png in your mods images folder.');
			return;
		}
		newImage = name;
		mode = 'pickAction';
		rebuild(0);
	}

	function finishAdd(action:String, target:String)
	{
		var kept:Array<String> = [];
		for(s in ClientPrefs.data.customMenuButtons) // same image = replace the old one
		{
			var b = MenuConfig.decode(s);
			if(b == null || b.image != newImage) kept.push(s);
		}
		kept.push(MenuConfig.encode({image: newImage, action: action, target: target}));
		ClientPrefs.data.customMenuButtons = kept;

		mode = 'buttons';
		rebuild(0);
		curSelected = MenuConfig.builtinButtons.length + MenuConfig.getCustomButtons().length; // "Add Custom Button" is the last one
		updateInfo();
		showMessage('Button added! It shows up in the main menu now.');
		FlxG.sound.play(Paths.sound('confirmMenu'));
	}
}
