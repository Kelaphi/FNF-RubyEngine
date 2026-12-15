package states.editors;

import flixel.FlxBasic;
import flixel.group.FlxGroup;
import flixel.addons.ui.FlxUI;
import flixel.addons.ui.FlxUICheckBox;
import flixel.addons.ui.FlxUIInputText;
import flixel.addons.ui.FlxUINumericStepper;
import flixel.addons.ui.FlxUITabMenu;
import flixel.addons.ui.FlxUIButton;
import flixel.ui.FlxButton;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import haxe.Json;

import backend.CustomMenu;
import backend.MenuConfig;
import objects.CustomMenuItem;

/**
 * Custom Menu Editor (Engine Settings > Custom Menus)
 *
 * Click = select, drag = move, drag a handle = resize (SHIFT keeps the ratio)
 * Drag on empty space = selection box (SHIFT adds), SHIFT+click = toggle
 * Wheel = zoom, right drag = pan, HOME = reset view
 * Arrows = nudge 1px (SHIFT = a grid step), G = grid snap (hold ALT to ignore it), SHIFT+G = show grid
 * T / I / R / B = add text / image / shape / button
 * CTRL+C / X / V / D = copy / cut / paste / duplicate, CTRL+A = select all, DELETE = remove
 * PAGE UP / DOWN = one layer forward / back (CTRL = to the very front / back)
 * CTRL+Z = undo, CTRL+Y or CTRL+SHIFT+Z = redo, CTRL+S = save, F5 = test, F1 = help, ESC = leave
**/
class CustomMenuEditorState extends MusicBeatState
{
	static inline var LAYER_ROWS:Int = 14;
	static inline var TARGET_ROWS:Int = 10;
	static inline var HANDLE_PX:Float = 10;
	static inline var MIN_SIZE:Float = 8;

	var menuName:String;
	var file:CustomMenuFile;
	var startFile:CustomMenuFile;
	var wantMain:Bool = false;

	// world stuff
	var camMenu:FlxCamera;
	var camUI:FlxCamera;
	var world:FlxGroup;
	var bgSprite:FlxSprite;
	var bgImg:FlxSprite;
	var bgImgKey:String = '';
	var grid:FlxSprite;
	var itemGroup:FlxGroup;
	var overlay:FlxGroup;
	var items:Array<CustomMenuItem> = [];
	var linePool:Array<FlxSprite> = [];
	var lineUsed:Int = 0;
	var handles:Array<FlxSprite> = [];
	var marqueeFill:FlxSprite;

	var sel:Array<Int> = [];

	// mouse
	var pressX:Float = 0;
	var pressY:Float = 0;
	var dragging:Bool = false;
	var dragMoved:Bool = false;
	var dragIdx:Array<Int> = [];
	var dragStart:Array<Array<Float>> = [];
	var dragPrimary:Int = -1;
	var dragPressWX:Float = 0;
	var dragPressWY:Float = 0;
	var resizing:Bool = false;
	var rsHandle:Int = -1;
	var rsStart:Array<Float> = [];
	var rsSize:Int = 32;
	var boxing:Bool = false;
	var boxMoved:Bool = false;
	var boxAdd:Bool = false;
	var boxStartX:Float = 0;
	var boxStartY:Float = 0;
	var boxEndX:Float = 0;
	var boxEndY:Float = 0;
	var boxBase:Array<Int> = [];
	var panning:Bool = false;
	var panAnchorX:Float = 0;
	var panAnchorY:Float = 0;

	// history, json snapshots of the file
	var clipboard:Array<MenuElement> = [];
	var pasteCount:Int = 0;
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];
	var committedState:String = null;
	var watchedState:String = null;
	var currentState:String = null;
	var savedState:String = null;
	var changeTimer:Float = 0;
	var historyResync:Bool = true;
	var escTimer:Float = 0;

	// ui
	var UI_box:FlxUITabMenu;
	var infoTxt:FlxText;
	var msgTxt:FlxText;
	var msgTimer:Float = 0;
	var syncing:Bool = false;
	var helpShown:Bool = false;
	var helpBG:FlxSprite;
	var helpTxt:FlxText;
	var inputs:Array<FlxUIInputText> = [];
	var steppers:Array<FlxUINumericStepper> = [];

	var fontList:Array<String> = [];
	var imageList:Array<String> = null;
	var targetCache:Map<String, Array<String>> = new Map<String, Array<String>>();

	// Menu tab
	var nameTxt:FlxText;
	var bgColorInput:FlxUIInputText;
	var bgImageInput:FlxUIInputText;
	var stepGrid:FlxUINumericStepper;
	var checkSnap:FlxUICheckBox;
	var checkGrid:FlxUICheckBox;
	var checkMain:FlxUICheckBox;

	// Layers tab
	var layerBtns:Array<FlxUIButton> = [];
	var layerPage:Int = 0;
	var layerPageTxt:FlxText;

	// Element tab
	var elInfo:FlxText;
	var idInput:FlxUIInputText;
	var stepX:FlxUINumericStepper;
	var stepY:FlxUINumericStepper;
	var stepAngle:FlxUINumericStepper;
	var stepW:FlxUINumericStepper;
	var stepH:FlxUINumericStepper;
	var stepAlpha:FlxUINumericStepper;
	var colorLabel:FlxText;
	var colorInput:FlxUIInputText;
	var checkFlip:FlxUICheckBox;
	var checkAA:FlxUICheckBox;
	var imageInput:FlxUIInputText;
	var textInput:FlxUIInputText;
	var fontInput:FlxUIInputText;
	var stepSize:FlxUINumericStepper;
	var checkBorder:FlxUICheckBox;
	var stepRadius:FlxUINumericStepper;
	var stepOutline:FlxUINumericStepper;
	var outlineColorInput:FlxUIInputText;
	var hoverInput:FlxUIInputText;
	var textColorInput:FlxUIInputText;

	// widgets that only some kinds use
	var imgSlot:Array<FlxSprite> = [];
	var shapeSlot:Array<FlxSprite> = [];
	var textSlot:Array<FlxSprite> = [];
	var fontSlot:Array<FlxSprite> = [];
	var sizeSlot:Array<FlxSprite> = [];
	var alignSlot:Array<FlxSprite> = [];
	var buttonSlot:Array<FlxSprite> = [];
	var flipSlot:Array<FlxSprite> = [];

	// Action tab
	var actionInfo:FlxText;
	var actionNameTxt:FlxText;
	var targetInput:FlxUIInputText;
	var targetNote:FlxText;
	var targetBtns:Array<FlxUIButton> = [];
	var targetPage:Int = 0;
	var targetPageTxt:FlxText;
	var actionSlot:Array<FlxSprite> = [];

	public function new(name:String, ?file:CustomMenuFile)
	{
		super();
		this.menuName = name;
		this.startFile = file;
	}

	override function create()
	{
		FlxG.mouse.visible = true;
		persistentUpdate = true;

		if(startFile != null) file = startFile;
		else
		{
			file = CustomMenu.load(menuName);
			if(file == null) file = CustomMenu.defaults();
		}
		wantMain = (CustomMenu.safeName(ClientPrefs.data.customMainMenu) == CustomMenu.safeName(menuName));

		camMenu = initPsychCamera(); // must be first or it fucking destroys camUI
		camMenu.bgColor = 0xFF2A2A2E;

		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.add(camUI, false);

		world = new FlxGroup();
		add(world);

		bgSprite = new FlxSprite();
		world.add(bgSprite);
		bgImg = new FlxSprite();
		bgImg.visible = false;
		world.add(bgImg);
		grid = new FlxSprite();
		world.add(grid);
		itemGroup = new FlxGroup();
		world.add(itemGroup);
		overlay = new FlxGroup();
		world.add(overlay);

		for(i in 0...8)
		{
			var h:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			h.visible = false;
			handles.push(h);
			overlay.add(h);
		}
		marqueeFill = new FlxSprite().makeGraphic(1, 1, 0xFF3DA5FF);
		marqueeFill.alpha = 0.2;
		marqueeFill.visible = false;
		overlay.add(marqueeFill);

		fontList = CustomMenu.scanFonts();

		addEditorBox();

		infoTxt = new FlxText(10, FlxG.height - 52, FlxG.width - 360, '', 18);
		infoTxt.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		infoTxt.cameras = [camUI];
		add(infoTxt);

		msgTxt = new FlxText(10, FlxG.height - 28, FlxG.width - 360, '', 16);
		msgTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		msgTxt.cameras = [camUI];
		add(msgTxt);

		var helpBtn:FlxButton = new FlxButton(UI_box.x, UI_box.y + UI_box.height + 8, 'Help (F1)', toggleHelp);
		helpBtn.cameras = [camUI];
		add(helpBtn);
		var testBtn:FlxButton = new FlxButton(UI_box.x + 90, UI_box.y + UI_box.height + 8, 'Test (F5)', testMenu);
		testBtn.cameras = [camUI];
		add(testBtn);
		var saveBtn:FlxButton = new FlxButton(UI_box.x + 180, UI_box.y + UI_box.height + 8, 'Save', save);
		saveBtn.cameras = [camUI];
		add(saveBtn);

		helpBG = new FlxSprite().makeGraphic(FlxG.width - 380, FlxG.height - 60, 0xFF000000);
		helpBG.alpha = 0.9;
		helpBG.setPosition(20, 30);
		helpBG.cameras = [camUI];
		helpBG.visible = false;
		add(helpBG);

		helpTxt = new FlxText(40, 44, FlxG.width - 420, helpText(), 18);
		helpTxt.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		helpTxt.cameras = [camUI];
		helpTxt.visible = false;
		add(helpTxt);

		resetView();
		updateBg();
		updateGrid();
		buildItems();

		savedState = captureState();
		if(startFile != null && testSavedState != null) savedState = testSavedState; // came back from Test
		testSavedState = null;
		syncAll();
		message('Editing "' + menuName + '". Press F1 for help.');

		super.create();
	}

	function helpText():String
	{
		return 'CUSTOM MENU EDITOR\n\n'
			+ 'MOUSE\n'
			+ '  Click = select      SHIFT+click = add / remove from the selection\n'
			+ '  Drag = move         Drag a square handle = resize (SHIFT keeps the ratio)\n'
			+ '  Drag on empty space = selection box (SHIFT adds to the selection)\n'
			+ '  Wheel = zoom        Right mouse drag = pan        HOME = reset the view\n\n'
			+ 'KEYBOARD\n'
			+ '  T / I / R / B = add text / image / shape / button\n'
			+ '  Arrows = nudge 1px (SHIFT = one grid step)\n'
			+ '  G = grid snap on / off (hold ALT while dragging to ignore it), SHIFT+G = show the grid\n'
			+ '  CTRL+C / X / V = copy / cut / paste     CTRL+D = duplicate     CTRL+A = select all\n'
			+ '  DELETE = remove      PAGE UP / DOWN = layer forward / back (CTRL = front / back)\n'
			+ '  CTRL+Z = undo      CTRL+Y or CTRL+SHIFT+Z = redo      CTRL+S = save\n'
			+ '  F5 = test the menu (BACK returns here)      ESC = leave\n\n'
			+ 'BUTTONS can open any menu or state, play a song or a week, open a Freeplay category,\n'
			+ 'another custom menu or a link. Pick it in the Action tab.\n'
			+ 'In the menu itself the mouse works, and the arrows move between buttons.\n\n'
			+ 'Images come from images/ of your mod (PNG, or PNG + XML spritesheet that loops),\n'
			+ 'fonts from fonts/ (.ttf / .otf). Use \\n in a text for a new line.\n\n'
			+ 'Menus are saved to data/custommenus/' + menuName + '.json';
	}

	function toggleHelp():Void
	{
		helpShown = !helpShown;
		helpBG.visible = helpShown;
		helpTxt.visible = helpShown;
	}

	// view

	inline function worldX(sx:Float):Float
		return camMenu.scroll.x + camMenu.width / 2 + (sx - camMenu.width / 2) / camMenu.zoom;

	inline function worldY(sy:Float):Float
		return camMenu.scroll.y + camMenu.height / 2 + (sy - camMenu.height / 2) / camMenu.zoom;

	// puts world (wx, wy) at screen (sx, sy)
	function setScrollSoWorldAt(wx:Float, wy:Float, sx:Float, sy:Float):Void
	{
		camMenu.scroll.x = wx - camMenu.width / 2 - (sx - camMenu.width / 2) / camMenu.zoom;
		camMenu.scroll.y = wy - camMenu.height / 2 - (sy - camMenu.height / 2) / camMenu.zoom;
	}

	function resetView():Void
	{
		camMenu.zoom = 0.62;
		setScrollSoWorldAt(FlxG.width / 2, FlxG.height / 2, 470, 340);
	}

	function updateBg():Void
	{
		bgSprite.makeGraphic(FlxG.width, FlxG.height, FlxColor.fromInt(0xFF000000 | file.bgColor));
		bgSprite.setPosition(0, 0);

		var key:String = (file.bgImage == null) ? '' : file.bgImage;
		if(key == bgImgKey) return;
		bgImgKey = key;
		bgImg.visible = false;
		if(key.length < 1) return;

		var g:FlxGraphic = null;
		try { g = Paths.image(key); }
		catch(e:Dynamic) { g = null; }
		if(g == null) return;

		bgImg.loadGraphic(g);
		var s:Float = Math.max(FlxG.width / bgImg.frameWidth, FlxG.height / bgImg.frameHeight);
		bgImg.scale.set(s, s);
		bgImg.updateHitbox();
		bgImg.screenCenter();
		bgImg.antialiasing = ClientPrefs.data.antialiasing;
		bgImg.visible = true;
	}

	function updateGrid():Void
	{
		grid.visible = file.showGrid;
		var size:Int = Std.int(Math.max(2, file.gridSize));
		var bd:BitmapData = new BitmapData(FlxG.width, FlxG.height, true, 0x00000000);
		var x:Int = 0;
		var n:Int = 0;
		while(x < FlxG.width)
		{
			bd.fillRect(new Rectangle(x, 0, 1, FlxG.height), (n % 5 == 0) ? 0x40FFFFFF : 0x22FFFFFF);
			x += size;
			n++;
		}
		var y:Int = 0;
		n = 0;
		while(y < FlxG.height)
		{
			bd.fillRect(new Rectangle(0, y, FlxG.width, 1), (n % 5 == 0) ? 0x40FFFFFF : 0x22FFFFFF);
			y += size;
			n++;
		}
		grid.loadGraphic(FlxGraphic.fromBitmapData(bd, false, 'custommenugrid' + size));
		grid.setPosition(0, 0);
	}

	// items

	function buildItems():Void
	{
		for(it in items)
		{
			itemGroup.remove(it, true);
			it.destroy();
		}
		items = [];
		for(e in file.elements) items.push(makeItem(e));
	}

	function makeItem(e:MenuElement):CustomMenuItem
	{
		var it:CustomMenuItem = new CustomMenuItem(e);
		itemGroup.add(it);
		return it;
	}

	// keeps items in the same order as the elements, or the layers go nuts
	function reorderItems():Void
	{
		for(it in items) itemGroup.remove(it, true);
		for(it in items) itemGroup.add(it);
	}

	inline function primaryIdx():Int
		return sel.length > 0 ? sel[sel.length - 1] : -1;

	inline function primary():MenuElement
		return sel.length > 0 ? file.elements[sel[sel.length - 1]] : null;

	function setSelection(list:Array<Int>):Void
	{
		var out:Array<Int> = [];
		for(i in list)
			if(i >= 0 && i < file.elements.length && !out.contains(i)) out.push(i);
		sel = out;
	}

	function message(text:String):Void
	{
		msgTxt.text = text;
		msgTimer = 8;
	}

	// ui shell

	function addEditorBox():Void
	{
		var tabs = [
			{name: 'Menu', label: 'Menu'},
			{name: 'Add', label: 'Add'},
			{name: 'Layers', label: 'Layers'},
			{name: 'Element', label: 'Element'},
			{name: 'Action', label: 'Action'}
		];
		UI_box = new FlxUITabMenu(null, tabs, true);
		UI_box.resize(330, 640);
		UI_box.x = FlxG.width - UI_box.width - 10;
		UI_box.y = 10;
		UI_box.scrollFactor.set();
		add(UI_box);

		addMenuTab();
		addAddTab();
		addLayersTab();
		addElementTab();
		addActionTab();

		// do this after the tabs or it crashes
		UI_box.cameras = [camUI];
		setCamerasRecursive(UI_box, camUI);
	}

	function setCamerasRecursive(obj:FlxBasic, cam:FlxCamera):Void
	{
		obj.cameras = [cam];
		if(Std.isOfType(obj, FlxTypedGroup))
		{
			var group:FlxTypedGroup<FlxBasic> = cast obj;
			for(member in group.members)
				if(member != null) setCamerasRecursive(member, cam);
		}
		else if(Std.isOfType(obj, FlxTypedSpriteGroup))
		{
			var group:FlxTypedSpriteGroup<FlxSprite> = cast obj;
			for(member in group.members)
				if(member != null) setCamerasRecursive(member, cam);
		}
	}

	function stepper(x:Float, y:Float, step:Float, min:Float, max:Float, decimals:Int = 0):FlxUINumericStepper
	{
		var s:FlxUINumericStepper = new FlxUINumericStepper(x, y, step, 0, min, max, decimals);
		steppers.push(s);
		return s;
	}

	function input(x:Float, y:Float, w:Int):FlxUIInputText
	{
		var i:FlxUIInputText = new FlxUIInputText(x, y, w, '', 8);
		inputs.push(i);
		return i;
	}

	function label(x:Float, y:Float, text:String, ?w:Int):FlxText
	{
		var t:FlxText = new FlxText(x, y, w == null ? 0 : w, text);
		return t;
	}

	function smallBtn(x:Float, y:Float, w:Int, text:String, cb:Void->Void):FlxUIButton
	{
		var b:FlxUIButton = new FlxUIButton(x, y, text);
		b.broadcastToFlxUI = false;
		b.onUp.callback = cb;
		b.resize(w, 20);
		return b;
	}

	function addMenuTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Menu';

		nameTxt = new FlxText(10, 10, 310, '');
		tab.add(nameTxt);
		tab.add(new FlxButton(10, 45, 'Save', save));
		tab.add(new FlxButton(100, 45, 'Reload', reloadFile));
		tab.add(new FlxButton(190, 45, 'Test (F5)', testMenu));

		bgColorInput = input(10, 100, 70);
		bgImageInput = input(10, 145, 220);
		stepGrid = stepper(10, 195, 5, 2, 400);
		checkSnap = new FlxUICheckBox(10, 225, null, null, 'Snap to grid (G)', 250);
		checkGrid = new FlxUICheckBox(10, 250, null, null, 'Show grid (SHIFT+G)', 250);
		checkMain = new FlxUICheckBox(10, 295, null, null, 'Use as the main menu', 250);

		tab.add(label(10, 85, 'Background color (hex):'));
		tab.add(bgColorInput);
		tab.add(label(10, 130, 'Background image (images/<name>.png):'));
		tab.add(bgImageInput);
		tab.add(label(stepGrid.x, stepGrid.y - 15, 'Grid size (pixels):'));
		tab.add(stepGrid);
		tab.add(checkSnap);
		tab.add(checkGrid);
		tab.add(checkMain);
		tab.add(label(10, 325, 'The main menu replaces the normal one. BACK on it goes to the title screen, 7 and 8 still open the editors and Engine Settings.', 310));
		tab.add(label(10, 400, 'Tip: use the Element tab for exact numbers, the canvas for quick layouts. Everything can be undone with CTRL+Z.', 310));

		UI_box.addGroup(tab);
	}

	function addAddTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Add';

		tab.add(label(10, 10, 'Add something (it appears in the middle of the view):'));
		tab.add(new FlxButton(10, 35, 'Image (I)', function() addElement('image')));
		tab.add(new FlxButton(100, 35, 'Text (T)', function() addElement('text')));
		tab.add(new FlxButton(190, 35, 'Button (B)', function() addElement('button')));
		tab.add(new FlxButton(10, 60, 'Rectangle (R)', function() addElement('shape', 'rect')));
		tab.add(new FlxButton(100, 60, 'Rounded', function() addElement('shape', 'round')));
		tab.add(new FlxButton(190, 60, 'Ellipse', function() addElement('shape', 'ellipse')));

		tab.add(label(10, 105, 'Selected:'));
		tab.add(new FlxButton(10, 125, 'Duplicate', duplicateSel));
		tab.add(new FlxButton(100, 125, 'Delete', deleteSel));
		tab.add(new FlxButton(190, 125, 'Select all', selectAll));
		tab.add(new FlxButton(10, 150, 'Forward', function() reorderSel(1)));
		tab.add(new FlxButton(100, 150, 'Backward', function() reorderSel(-1)));
		tab.add(new FlxButton(10, 175, 'To front', function() reorderSel(2)));
		tab.add(new FlxButton(100, 175, 'To back', function() reorderSel(-2)));

		tab.add(label(10, 220, 'History:'));
		tab.add(new FlxButton(10, 240, 'Undo', undo));
		tab.add(new FlxButton(100, 240, 'Redo', redo));

		tab.add(label(10, 285, 'Align the selection:'));
		tab.add(new FlxButton(10, 305, 'Left', function() alignSel('l')));
		tab.add(new FlxButton(100, 305, 'Center', function() alignSel('c')));
		tab.add(new FlxButton(190, 305, 'Right', function() alignSel('r')));
		tab.add(new FlxButton(10, 330, 'Top', function() alignSel('t')));
		tab.add(new FlxButton(100, 330, 'Middle', function() alignSel('m')));
		tab.add(new FlxButton(190, 330, 'Bottom', function() alignSel('b')));
		tab.add(new FlxButton(10, 355, 'Center on screen X', function() alignSel('sx')));
		tab.add(new FlxButton(130, 355, 'Center on screen Y', function() alignSel('sy')));

		UI_box.addGroup(tab);
	}

	// please help me i've been writing this menu for 2 days at the time of this comment
	function addLayersTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Layers';

		tab.add(label(10, 8, 'Top of the list = in front. Click to select, SHIFT+click adds.', 310));
		for(i in 0...LAYER_ROWS)
		{
			var b:FlxUIButton = new FlxUIButton(10, 40 + i * 21, '');
			b.broadcastToFlxUI = false;
			var row:Int = i;
			b.onUp.callback = function() clickLayer(row);
			b.resize(300, 19);
			b.label.alignment = "left";
			b.autoCenterLabel();
			layerBtns.push(b);
			tab.add(b);
		}
		var end:Int = 40 + LAYER_ROWS * 21 + 6;
		tab.add(new FlxButton(10, end, '< Page', function() changeLayerPage(-1)));
		tab.add(new FlxButton(100, end, 'Page >', function() changeLayerPage(1)));
		layerPageTxt = new FlxText(190, end + 4, 130, '');
		tab.add(layerPageTxt);

		UI_box.addGroup(tab);
	}

	function addElementTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Element';

		elInfo = new FlxText(10, 8, 310, '');
		tab.add(elInfo);

		idInput = input(10, 45, 160);
		tab.add(label(10, 30, 'Name:'));
		tab.add(idInput);

		stepX = stepper(10, 95, 10, -8000, 8000);
		stepY = stepper(110, 95, 10, -8000, 8000);
		stepAngle = stepper(210, 95, 5, -360, 360);
		stepW = stepper(10, 140, 10, 0, 8000);
		stepH = stepper(110, 140, 10, 0, 8000);
		stepAlpha = stepper(210, 140, 0.05, 0, 1, 2);
		tab.add(label(stepX.x, stepX.y - 15, 'X:'));
		tab.add(label(stepY.x, stepY.y - 15, 'Y:'));
		tab.add(label(stepAngle.x, stepAngle.y - 15, 'Angle:'));
		tab.add(label(stepW.x, stepW.y - 15, 'Width:'));
		tab.add(label(stepH.x, stepH.y - 15, 'Height:'));
		tab.add(label(stepAlpha.x, stepAlpha.y - 15, 'Alpha:'));
		for(s in [stepX, stepY, stepAngle, stepW, stepH, stepAlpha]) tab.add(s);

		colorLabel = label(10, 170, 'Color (hex):');
		colorInput = input(10, 185, 70);
		checkFlip = new FlxUICheckBox(110, 183, null, null, 'Flip X', 80);
		checkAA = new FlxUICheckBox(210, 183, null, null, 'Smooth', 100);
		tab.add(colorLabel);
		tab.add(colorInput);
		tab.add(checkFlip);
		tab.add(checkAA);
		flipSlot.push(checkFlip);

		// image
		var imgLabel:FlxText = label(10, 215, 'Image (images/<name>.png):');
		imageInput = input(10, 230, 180);
		var imgPrev:FlxUIButton = smallBtn(195, 226, 30, '<', function() cycleImage(-1));
		var imgNext:FlxUIButton = smallBtn(228, 226, 30, '>', function() cycleImage(1));
		var imgClear:FlxUIButton = smallBtn(261, 226, 30, 'X', clearImage);
		for(w in [imgLabel, imageInput, imgPrev, imgNext, imgClear]) { tab.add(w); imgSlot.push(w); }

		// shape
		var shapeLabel:FlxText = label(10, 285, 'Shape:');
		var rectBtn:FlxButton = new FlxButton(10, 300, 'Rectangle', function() setShape('rect'));
		var roundBtn:FlxButton = new FlxButton(100, 300, 'Rounded', function() setShape('round'));
		var ellBtn:FlxButton = new FlxButton(190, 300, 'Ellipse', function() setShape('ellipse'));
		stepRadius = stepper(10, 345, 2, 0, 1000);
		stepOutline = stepper(110, 345, 1, 0, 200);
		outlineColorInput = input(210, 345, 70);
		var radLabel:FlxText = label(stepRadius.x, stepRadius.y - 15, 'Corner:');
		var outLabel:FlxText = label(stepOutline.x, stepOutline.y - 15, 'Outline:');
		var outColLabel:FlxText = label(outlineColorInput.x, outlineColorInput.y - 15, 'Outline color:');
		for(w in [shapeLabel, rectBtn, roundBtn, ellBtn, stepRadius, stepOutline, outlineColorInput, radLabel, outLabel, outColLabel])
		{
			tab.add(w);
			shapeSlot.push(w);
		}

		// text
		var textLabel:FlxText = label(10, 385, 'Text (\\n = new line):');
		textInput = input(10, 400, 300);
		for(w in [textLabel, textInput]) { tab.add(w); textSlot.push(w); }

		// font
		var fontLabel:FlxText = label(10, 430, 'Font (file in fonts/):');
		fontInput = input(10, 445, 180);
		var fontPrev:FlxUIButton = smallBtn(195, 441, 30, '<', function() cycleFont(-1));
		var fontNext:FlxUIButton = smallBtn(228, 441, 30, '>', function() cycleFont(1));
		var fontReset:FlxUIButton = smallBtn(261, 441, 30, 'X', function() setFont(''));
		for(w in [fontLabel, fontInput, fontPrev, fontNext, fontReset]) { tab.add(w); fontSlot.push(w); }

		// size + align + border
		var sizeLabel:FlxText = label(10, 480, 'Text size:');
		stepSize = stepper(10, 495, 2, 4, 400);
		checkBorder = new FlxUICheckBox(215, 493, null, null, 'Border', 90);
		for(w in [sizeLabel, stepSize, checkBorder]) { tab.add(w); sizeSlot.push(w); }
		var alignLabel:FlxText = label(100, 480, 'Align:');
		var aL:FlxUIButton = smallBtn(100, 495, 32, 'L', function() setAlign('left'));
		var aC:FlxUIButton = smallBtn(135, 495, 32, 'C', function() setAlign('center'));
		var aR:FlxUIButton = smallBtn(170, 495, 32, 'R', function() setAlign('right'));
		for(w in [alignLabel, aL, aC, aR]) { tab.add(w); alignSlot.push(w); }

		// button colors
		hoverInput = input(10, 550, 70);
		textColorInput = input(110, 550, 70);
		var hoverLabel:FlxText = label(10, 535, 'Selected color:');
		var tcLabel:FlxText = label(110, 535, 'Label color:');
		for(w in [hoverLabel, hoverInput, tcLabel, textColorInput]) { tab.add(w); buttonSlot.push(w); }

		UI_box.addGroup(tab);
	}

	function addActionTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Action';

		actionInfo = new FlxText(10, 8, 310, '');
		tab.add(actionInfo);

		var l1:FlxText = label(10, 40, 'What does the button do?');
		var prev:FlxUIButton = smallBtn(10, 58, 30, '<', function() cycleAction(-1));
		var next:FlxUIButton = smallBtn(45, 58, 30, '>', function() cycleAction(1));
		actionNameTxt = new FlxText(85, 62, 235, '');
		var l2:FlxText = label(10, 90, 'Target (you can type it too):');
		targetInput = input(10, 105, 300);
		targetNote = new FlxText(10, 128, 310, '');
		for(w in [l1, prev, next, actionNameTxt, l2, targetInput, targetNote]) { tab.add(w); actionSlot.push(w); }

		for(i in 0...TARGET_ROWS)
		{
			var b:FlxUIButton = new FlxUIButton(10, 165 + i * 21, '');
			b.broadcastToFlxUI = false;
			var row:Int = i;
			b.onUp.callback = function() clickTarget(row);
			b.resize(300, 19);
			b.label.alignment = "left";
			b.autoCenterLabel();
			targetBtns.push(b);
			tab.add(b);
			actionSlot.push(b);
		}
		var end:Int = 165 + TARGET_ROWS * 21 + 6;
		var pPrev:FlxButton = new FlxButton(10, end, '< Page', function() changeTargetPage(-1));
		var pNext:FlxButton = new FlxButton(100, end, 'Page >', function() changeTargetPage(1));
		var refresh:FlxButton = new FlxButton(10, end + 28, 'Refresh list', function() { targetCache.clear(); targetPage = 0; syncAll(); });
		targetPageTxt = new FlxText(190, end + 4, 130, '');
		for(w in [pPrev, pNext, refresh, targetPageTxt]) { tab.add(w); actionSlot.push(w); }
		var note:FlxText = label(10, end + 58, 'Songs: add |Hard (or another difficulty) after the name to pick one, like  bopeebo|Hard', 310);
		tab.add(note);
		actionSlot.push(note);

		UI_box.addGroup(tab);
	}

	// ---------- elements ----------

	inline function snapOn():Bool
		return file.snap && !FlxG.keys.pressed.ALT;

	function snapV(v:Float):Float
	{
		if(!snapOn()) return v;
		var g:Float = Math.max(2, file.gridSize);
		return Math.round(v / g) * g;
	}

	function uniqueId(base:String, ?pending:Array<MenuElement>):String
	{
		var n:Int = 1;
		var id:String = base;
		var taken:Bool = true;
		while(taken)
		{
			taken = false;
			for(e in file.elements)
				if(e.id == id) { taken = true; break; }
			if(!taken && pending != null)
				for(e in pending)
					if(e.id == id) { taken = true; break; }
			if(taken) id = base + (++n);
		}
		return id;
	}

	function appendElements(list:Array<MenuElement>):Void
	{
		var added:Array<Int> = [];
		for(e in list)
		{
			if(file.elements.length >= CustomMenu.MAX_ELEMENTS)
			{
				message('Too many elements (max ' + CustomMenu.MAX_ELEMENTS + ').');
				break;
			}
			file.elements.push(e);
			items.push(makeItem(e));
			added.push(file.elements.length - 1);
		}
		setSelection(added);
	}

	function addElement(kind:String, shape:String = 'rect'):Void
	{
		var e:MenuElement = CustomMenu.newElement(kind, file.elements.length + 1);
		if(kind == 'shape') e.shape = shape;
		e.id = uniqueId(e.id);

		var cx:Float = worldX(470);
		var cy:Float = worldY(340);
		e.x = snapV(cx - (e.w > 0 ? e.w : 100) / 2);
		e.y = snapV(cy - (e.h > 0 ? e.h : 30) / 2);

		appendElements([e]);
		syncAll();
	}

	function sortedSel():Array<Int>
	{
		var s:Array<Int> = sel.copy();
		s.sort(function(a, b) return a - b);
		return s;
	}

	function copySel():Void
	{
		if(sel.length < 1) return;
		clipboard = [for(i in sortedSel()) CustomMenu.copyElement(file.elements[i])];
		pasteCount = 0;
		message('Copied ' + clipboard.length + ' element(s).');
	}

	function paste():Void
	{
		if(clipboard.length < 1) return;
		pasteCount++;
		var off:Float = pasteCount * (file.snap ? file.gridSize : 20);
		var list:Array<MenuElement> = [];
		for(c in clipboard)
		{
			var e:MenuElement = CustomMenu.copyElement(c);
			e.x += off;
			e.y += off;
			e.id = uniqueId(c.id, list);
			list.push(e);
		}
		appendElements(list);
		syncAll();
	}

	function duplicateSel():Void
	{
		if(sel.length < 1) return;
		var off:Float = file.snap ? file.gridSize : 20;
		var list:Array<MenuElement> = [];
		for(i in sortedSel())
		{
			var e:MenuElement = CustomMenu.copyElement(file.elements[i]);
			e.x += off;
			e.y += off;
			e.id = uniqueId(e.id, list);
			list.push(e);
		}
		appendElements(list);
		syncAll();
	}

	function deleteSel():Void
	{
		if(sel.length < 1) return;
		var s:Array<Int> = sortedSel();
		s.reverse();
		for(i in s)
		{
			file.elements.splice(i, 1);
			var it:CustomMenuItem = items.splice(i, 1)[0];
			itemGroup.remove(it, true);
			it.destroy();
		}
		sel = [];
		syncAll();
	}

	function selectAll():Void
	{
		setSelection([for(i in 0...file.elements.length) i]);
		syncAll();
	}

	// 1 = forward, -1 = backward, 2 = all the way front, -2 = all the way back
	function reorderSel(mode:Int):Void
	{
		if(sel.length < 1) return;
		var n:Int = file.elements.length;
		var flags:Array<Bool> = [for(i in 0...n) sel.contains(i)];
		var els:Array<MenuElement> = file.elements.copy();
		var its:Array<CustomMenuItem> = items.copy();

		inline function swap(a:Int, b:Int)
		{
			var te:MenuElement = els[a]; els[a] = els[b]; els[b] = te;
			var ti:CustomMenuItem = its[a]; its[a] = its[b]; its[b] = ti;
			var tf:Bool = flags[a]; flags[a] = flags[b]; flags[b] = tf;
		}

		if(mode == 1)
		{
			var i:Int = n - 2;
			while(i >= 0) { if(flags[i] && !flags[i + 1]) swap(i, i + 1); i--; }
		}
		else if(mode == -1)
		{
			for(i in 1...n) if(flags[i] && !flags[i - 1]) swap(i, i - 1);
		}
		else
		{
			var keepE:Array<MenuElement> = [];
			var keepI:Array<CustomMenuItem> = [];
			var moveE:Array<MenuElement> = [];
			var moveI:Array<CustomMenuItem> = [];
			for(i in 0...n)
			{
				if(flags[i]) { moveE.push(els[i]); moveI.push(its[i]); }
				else { keepE.push(els[i]); keepI.push(its[i]); }
			}
			els = (mode == 2) ? keepE.concat(moveE) : moveE.concat(keepE);
			its = (mode == 2) ? keepI.concat(moveI) : moveI.concat(keepI);
			flags = (mode == 2)
				? [for(i in 0...n) i >= keepE.length]
				: [for(i in 0...n) i < moveE.length];
		}

		file.elements = els;
		items = its;
		reorderItems();
		setSelection([for(i in 0...n) if(flags[i]) i]);
		syncAll();
	}

	function alignSel(mode:String):Void
	{
		if(sel.length < 1) return;
		var ux:Float = Math.POSITIVE_INFINITY;
		var uy:Float = Math.POSITIVE_INFINITY;
		var ur:Float = Math.NEGATIVE_INFINITY;
		var ub:Float = Math.NEGATIVE_INFINITY;
		for(i in sel)
		{
			var b:Array<Float> = items[i].getBounds();
			ux = Math.min(ux, b[0]);
			uy = Math.min(uy, b[1]);
			ur = Math.max(ur, b[0] + b[2]);
			ub = Math.max(ub, b[1] + b[3]);
		}

		var useUnion:Bool = sel.length > 1;
		var fx:Float = useUnion ? ux : 0;
		var fy:Float = useUnion ? uy : 0;
		var fr:Float = useUnion ? ur : FlxG.width;
		var fb:Float = useUnion ? ub : FlxG.height;

		for(i in sel)
		{
			var e:MenuElement = file.elements[i];
			var b:Array<Float> = items[i].getBounds();
			switch(mode)
			{
				case 'l': e.x += fx - b[0];
				case 'r': e.x += fr - (b[0] + b[2]);
				case 'c': e.x += (fx + fr) / 2 - (b[0] + b[2] / 2);
				case 't': e.y += fy - b[1];
				case 'b': e.y += fb - (b[1] + b[3]);
				case 'm': e.y += (fy + fb) / 2 - (b[1] + b[3] / 2);
				case 'sx': e.x += FlxG.width / 2 - (ux + ur) / 2;
				case 'sy': e.y += FlxG.height / 2 - (uy + ub) / 2;
			}
			items[i].place();
		}
		syncAll();
	}

	// ---------- history, saving ----------

	function captureState():String
		return Json.stringify(file);

	function applyState(s:String):Void
	{
		var keep:Array<Int> = sel.copy();
		file = CustomMenu.normalize(Json.parse(s));
		buildItems();
		updateBg();
		updateGrid();
		setSelection(keep);
		syncAll();
	}

	function trackHistory(elapsed:Float, mouseDown:Bool):Void
	{
		currentState = captureState();
		if(historyResync)
		{
			committedState = currentState;
			watchedState = currentState;
			historyResync = false;
			return;
		}

		if(currentState != watchedState)
		{
			watchedState = currentState;
			changeTimer = 0;
		}
		else if(watchedState != committedState)
		{
			changeTimer += elapsed;
			if(!mouseDown && changeTimer > 0.3) commitHistory();
		}
	}

	function commitHistory():Void
	{
		var now:String = captureState();
		if(now == committedState) return;
		undoStack.push(committedState);
		if(undoStack.length > 100) undoStack.shift();
		redoStack = [];
		committedState = now;
		watchedState = now;
	}

	function undo():Void
	{
		commitHistory();
		if(undoStack.length < 1) { message('Nothing to undo.'); return; }
		redoStack.push(committedState);
		var s:String = undoStack.pop();
		applyState(s);
		committedState = s;
		watchedState = s;
	}

	function redo():Void
	{
		commitHistory();
		if(redoStack.length < 1) { message('Nothing to redo.'); return; }
		undoStack.push(committedState);
		var s:String = redoStack.pop();
		applyState(s);
		committedState = s;
		watchedState = s;
	}

	inline function hasUnsaved():Bool
		return captureState() != savedState;

	function save():Void
	{
		try
		{
			var path:String = CustomMenu.save(menuName, file);
			savedState = captureState();

			if(wantMain) ClientPrefs.data.customMainMenu = menuName;
			else if(CustomMenu.safeName(ClientPrefs.data.customMainMenu) == CustomMenu.safeName(menuName))
				ClientPrefs.data.customMainMenu = '';
			ClientPrefs.saveSettings();

			message('Saved to ' + path);
		}
		catch(e:Dynamic)
		{
			message('Could not save: ' + Std.string(e));
		}
	}

	function reloadFile():Void
	{
		var f:CustomMenuFile = CustomMenu.load(menuName);
		if(f == null) { message('There is no saved file yet.'); return; }
		file = f;
		sel = [];
		buildItems();
		updateBg();
		updateGrid();
		syncAll();
		message('Loaded the saved file.');
	}

	// the saved state of a menu that went to Test and came back
	static var testSavedState:String = null;

	function testMenu():Void
	{
		testSavedState = savedState;
		MusicBeatState.switchState(new states.CustomMenuState(menuName, CustomMenu.copyFile(file), true));
	}

	function leave():Void
	{
		if(hasUnsaved() && escTimer <= 0)
		{
			escTimer = 2.5;
			message('You have unsaved changes! Press ESC again to leave without saving.');
			return;
		}
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		EngineSettingsState.startMode = 'cmenus';
		MusicBeatState.switchState(new EngineSettingsState());
	}

	// ---------- mouse ----------

	function pickAt(wx:Float, wy:Float):Int
	{
		var i:Int = items.length - 1;
		while(i >= 0)
		{
			if(items[i].hits(wx, wy)) return i;
			i--;
		}
		return -1;
	}

	function handlePos(i:Int, b:Array<Float>):Array<Float>
	{
		var l:Float = b[0];
		var t:Float = b[1];
		var r:Float = b[0] + b[2];
		var bt:Float = b[1] + b[3];
		var mx:Float = (l + r) / 2;
		var my:Float = (t + bt) / 2;
		return switch(i)
		{
			case 0: [l, t];
			case 1: [mx, t];
			case 2: [r, t];
			case 3: [r, my];
			case 4: [r, bt];
			case 5: [mx, bt];
			case 6: [l, bt];
			default: [l, my];
		}
	}

	function handleAt(wx:Float, wy:Float):Int
	{
		if(sel.length != 1) return -1;
		var b:Array<Float> = items[primaryIdx()].getBounds();
		var reach:Float = HANDLE_PX * 0.8 / camMenu.zoom;
		var best:Int = -1;
		var bestDist:Float = Math.POSITIVE_INFINITY;
		for(i in 0...8)
		{
			var p:Array<Float> = handlePos(i, b);
			var d:Float = Math.max(Math.abs(wx - p[0]), Math.abs(wy - p[1]));
			if(d <= reach && d < bestDist)
			{
				bestDist = d;
				best = i;
			}
		}
		return best;
	}

	function startDrag(hit:Int, wx:Float, wy:Float):Void
	{
		dragging = true;
		dragMoved = false;
		dragIdx = sel.copy();
		dragStart = [for(i in dragIdx) [file.elements[i].x, file.elements[i].y]];
		dragPrimary = hit;
		dragPressWX = wx;
		dragPressWY = wy;
	}

	function dragStep(wx:Float, wy:Float):Void
	{
		var k:Int = dragIdx.indexOf(dragPrimary);
		if(k < 0) return;
		var p0:Array<Float> = dragStart[k];
		var ddx:Float = snapV(p0[0] + (wx - dragPressWX)) - p0[0];
		var ddy:Float = snapV(p0[1] + (wy - dragPressWY)) - p0[1];
		for(j in 0...dragIdx.length)
		{
			var e:MenuElement = file.elements[dragIdx[j]];
			e.x = dragStart[j][0] + ddx;
			e.y = dragStart[j][1] + ddy;
			items[dragIdx[j]].place();
		}
	}

	function resizeStep(wx:Float, wy:Float, keepRatio:Bool):Void
	{
		var idx:Int = primaryIdx();
		var e:MenuElement = primary();
		if(e == null) return;

		var sx:Float = rsStart[0];
		var sy:Float = rsStart[1];
		var sw:Float = rsStart[2];
		var sh:Float = rsStart[3];
		var mxs:Float = snapV(wx);
		var mys:Float = snapV(wy);

		var l:Float = sx;
		var t:Float = sy;
		var r:Float = sx + sw;
		var b:Float = sy + sh;
		var hL:Bool = [0, 6, 7].contains(rsHandle);
		var hR:Bool = [2, 3, 4].contains(rsHandle);
		var hT:Bool = [0, 1, 2].contains(rsHandle);
		var hB:Bool = [4, 5, 6].contains(rsHandle);

		if(hL) l = Math.min(mxs, r - MIN_SIZE);
		if(hR) r = Math.max(mxs, l + MIN_SIZE);
		if(hT) t = Math.min(mys, b - MIN_SIZE);
		if(hB) b = Math.max(mys, t + MIN_SIZE);

		var corner:Bool = [0, 2, 4, 6].contains(rsHandle);
		if(keepRatio && corner && sw > 0 && sh > 0)
		{
			var scale:Float = Math.max((r - l) / sw, (b - t) / sh);
			var nw:Float = sw * scale;
			var nh:Float = sh * scale;
			if(hL) l = r - nw; else r = l + nw;
			if(hT) t = b - nh; else b = t + nh;
		}

		var w:Float = r - l;
		var h:Float = b - t;
		if(e.kind == 'text')
		{
			if(rsHandle == 3 || rsHandle == 7)
			{
				e.w = w; // wrap width
				e.x = l;
			}
			else
			{
				// top / bottom / corners change the font size
				e.size = Std.int(Math.max(4, Math.min(400, Math.round(rsSize * (h / Math.max(1, sh))))));
				e.x = l;
				e.y = t;
			}
		}
		else
		{
			e.x = l;
			e.y = t;
			e.w = w;
			e.h = h;
		}
		items[idx].refresh();
	}

	function applyBox():Void
	{
		var l:Float = Math.min(boxStartX, boxEndX);
		var t:Float = Math.min(boxStartY, boxEndY);
		var r:Float = Math.max(boxStartX, boxEndX);
		var b:Float = Math.max(boxStartY, boxEndY);
		var list:Array<Int> = boxBase.copy();
		for(i in 0...items.length)
		{
			var bb:Array<Float> = items[i].getBounds();
			var hit:Bool = bb[0] <= r && bb[0] + bb[2] >= l && bb[1] <= b && bb[1] + bb[3] >= t;
			if(hit && !list.contains(i)) list.push(i);
		}
		setSelection(list);
	}

	// returns true if something changed that the panels need to show
	function handleMouse(mx:Float, my:Float, canStart:Bool):Bool
	{
		var changed:Bool = false;
		var wx:Float = worldX(mx);
		var wy:Float = worldY(my);
		var shift:Bool = FlxG.keys.pressed.SHIFT;

		if(FlxG.mouse.justPressed && canStart)
		{
			pressX = mx;
			pressY = my;
			dragMoved = false;
			changed = true;

			var h:Int = handleAt(wx, wy);
			if(h != -1)
			{
				resizing = true;
				rsHandle = h;
				rsStart = items[primaryIdx()].getBounds().copy();
				rsSize = primary().size;
			}
			else
			{
				var hit:Int = pickAt(wx, wy);
				if(hit != -1)
				{
					if(shift)
					{
						var list:Array<Int> = sel.copy();
						if(list.contains(hit)) list.remove(hit);
						else list.push(hit);
						setSelection(list);
					}
					else
					{
						if(!sel.contains(hit)) setSelection([hit]);
						else
						{
							sel.remove(hit); // the one you clicked becomes the main one
							sel.push(hit);
						}
						startDrag(hit, wx, wy);
					}
				}
				else
				{
					boxing = true;
					boxMoved = false;
					boxAdd = shift;
					boxBase = shift ? sel.copy() : [];
					boxStartX = wx;
					boxStartY = wy;
					boxEndX = wx;
					boxEndY = wy;
					if(!shift) setSelection([]);
				}
			}
		}

		if(FlxG.mouse.pressed)
		{
			var far:Bool = Math.abs(mx - pressX) + Math.abs(my - pressY) > 3;
			if(resizing)
			{
				resizeStep(wx, wy, shift);
				changed = true;
			}
			else if(dragging)
			{
				if(far) dragMoved = true;
				if(dragMoved)
				{
					dragStep(wx, wy);
					changed = true;
				}
			}
			else if(boxing)
			{
				boxEndX = wx;
				boxEndY = wy;
				if(far) boxMoved = true;
				if(boxMoved)
				{
					applyBox();
					changed = true;
				}
			}
		}

		if(FlxG.mouse.justReleased)
		{
			if(resizing || dragging || boxing) changed = true;
			resizing = false;
			dragging = false;
			boxing = false;
		}
		return changed;
	}

	// ---------- drawing the selection ----------

	function line(x:Float, y:Float, w:Float, h:Float, color:Int, a:Float):Void
	{
		var s:FlxSprite;
		if(lineUsed < linePool.length) s = linePool[lineUsed];
		else
		{
			s = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			linePool.push(s);
			overlay.add(s);
		}
		lineUsed++;
		s.visible = true;
		s.color = color;
		s.alpha = a;
		s.scale.set(w, h);
		s.updateHitbox();
		s.setPosition(x, y);
	}

	function rectLines(x:Float, y:Float, w:Float, h:Float, color:Int, a:Float, th:Float):Void
	{
		line(x, y, w, th, color, a);
		line(x, y + h - th, w, th, color, a);
		line(x, y, th, h, color, a);
		line(x + w - th, y, th, h, color, a);
	}

	function updateOverlay():Void
	{
		lineUsed = 0;
		var th:Float = 2 / camMenu.zoom;

		rectLines(0, 0, FlxG.width, FlxG.height, 0xFFFFFF, 0.35, th);

		for(k in 0...sel.length)
		{
			if(sel[k] >= items.length) continue;
			var b:Array<Float> = items[sel[k]].getBounds();
			var isMain:Bool = (k == sel.length - 1);
			rectLines(b[0], b[1], b[2], b[3], isMain ? 0xFFD84A : 0x4AA8FF, 1, th);
		}

		var showHandles:Bool = sel.length == 1 && !dragging && !boxing && primaryIdx() < items.length;
		var hb:Array<Float> = showHandles ? items[primaryIdx()].getBounds() : null;
		var hs:Float = HANDLE_PX / camMenu.zoom;
		for(i in 0...8)
		{
			var h:FlxSprite = handles[i];
			h.visible = showHandles;
			if(!showHandles) continue;
			var p:Array<Float> = handlePos(i, hb);
			h.scale.set(hs, hs);
			h.updateHitbox();
			h.setPosition(p[0] - hs / 2, p[1] - hs / 2);
			h.color = (rsHandle == i && resizing) ? 0xFFFFFF : 0xFFD84A;
		}

		if(boxing && boxMoved)
		{
			var l:Float = Math.min(boxStartX, boxEndX);
			var t:Float = Math.min(boxStartY, boxEndY);
			var w:Float = Math.abs(boxEndX - boxStartX);
			var h2:Float = Math.abs(boxEndY - boxStartY);
			marqueeFill.visible = true;
			marqueeFill.scale.set(Math.max(1, w), Math.max(1, h2));
			marqueeFill.updateHitbox();
			marqueeFill.setPosition(l, t);
			rectLines(l, t, w, h2, 0x3DA5FF, 1, th);
		}
		else marqueeFill.visible = false;

		for(i in lineUsed...linePool.length) linePool[i].visible = false;
	}

	function updateInfo(wx:Float, wy:Float):Void
	{
		var s:String = menuName + (hasUnsavedCached ? ' *' : '') + '   Elements: ' + file.elements.length
			+ '   Selected: ' + sel.length
			+ '   Zoom: ' + Math.round(camMenu.zoom * 100) + '%'
			+ '   Snap: ' + (file.snap ? 'ON (' + file.gridSize + ')' : 'off')
			+ '   Mouse: ' + Math.round(wx) + ', ' + Math.round(wy);
		if(infoTxt.text != s) infoTxt.text = s;
	}
	var hasUnsavedCached:Bool = false;
	var unsavedTimer:Float = 0;

	// ---------- keyboard ----------

	@:access(flixel.addons.ui.FlxUINumericStepper)
	function isTyping():Bool
	{
		for(i in inputs)
			if(i.hasFocus) return true;
		for(s in steppers)
		{
			var tf:Dynamic = s.text_field;
			if(tf != null && Std.isOfType(tf, FlxUIInputText) && cast(tf, FlxUIInputText).hasFocus) return true;
		}
		return false;
	}

	// returns true if the panels need a refresh
	function handleKeys():Bool
	{
		var k = FlxG.keys.justPressed;
		var ctrl:Bool = FlxG.keys.pressed.CONTROL;
		var shift:Bool = FlxG.keys.pressed.SHIFT;

		if(k.F1) { toggleHelp(); return false; }
		if(helpShown)
		{
			if(k.ESCAPE) toggleHelp();
			return false;
		}
		if(k.F5) { testMenu(); return false; }
		if(k.ESCAPE) { leave(); return false; }
		if(k.HOME) resetView();

		if(ctrl)
		{
			if(k.S) save();
			else if(k.Z) { if(shift) redo(); else undo(); return true; }
			else if(k.Y) { redo(); return true; }
			else if(k.C) copySel();
			else if(k.X) { copySel(); deleteSel(); return true; }
			else if(k.V) { paste(); return true; }
			else if(k.D) { duplicateSel(); return true; }
			else if(k.A) { selectAll(); return true; }
			else if(k.PAGEUP) { reorderSel(2); return true; }
			else if(k.PAGEDOWN) { reorderSel(-2); return true; }
			return false;
		}

		if(k.DELETE) { deleteSel(); return true; }
		if(k.PAGEUP) { reorderSel(1); return true; }
		if(k.PAGEDOWN) { reorderSel(-1); return true; }
		if(k.T) { addElement('text'); return true; }
		if(k.I) { addElement('image'); return true; }
		if(k.R) { addElement('shape', 'rect'); return true; }
		if(k.B) { addElement('button'); return true; }
		if(k.G)
		{
			if(shift)
			{
				file.showGrid = !file.showGrid;
				updateGrid();
				message('Grid ' + (file.showGrid ? 'shown.' : 'hidden.'));
			}
			else
			{
				file.snap = !file.snap;
				message('Grid snap ' + (file.snap ? 'ON.' : 'off.'));
			}
			return true;
		}

		var step:Int = shift ? Std.int(Math.max(1, file.gridSize)) : 1;
		var dx:Int = 0;
		var dy:Int = 0;
		if(k.LEFT) dx = -step;
		if(k.RIGHT) dx = step;
		if(k.UP) dy = -step;
		if(k.DOWN) dy = step;
		if((dx != 0 || dy != 0) && sel.length > 0)
		{
			for(i in sel)
			{
				file.elements[i].x += dx;
				file.elements[i].y += dy;
				items[i].place();
			}
			return true;
		}
		return false;
	}

	// ---------- main loop ----------

	override function update(elapsed:Float)
	{
		var mp:FlxPoint = FlxG.mouse.getScreenPosition(camUI);
		var mx:Float = mp.x;
		var my:Float = mp.y;
		mp.put();

		var overUI:Bool = mx >= UI_box.x - 4;
		var typing:Bool = isTyping();
		var edited:Bool = false;

		if(msgTimer > 0)
		{
			msgTimer -= elapsed;
			if(msgTimer <= 0) msgTxt.text = '';
		}
		if(escTimer > 0) escTimer -= elapsed;

		unsavedTimer -= elapsed;
		if(unsavedTimer <= 0)
		{
			unsavedTimer = 0.25;
			hasUnsavedCached = hasUnsaved();
		}

		if(!typing && handleKeys()) edited = true;

		// zoom + pan
		var wx:Float = worldX(mx);
		var wy:Float = worldY(my);
		if(!overUI && !helpShown)
		{
			if(FlxG.mouse.wheel != 0)
			{
				camMenu.zoom = FlxMath.bound(camMenu.zoom * (FlxG.mouse.wheel > 0 ? 1.1 : 1 / 1.1), 0.1, 4);
				setScrollSoWorldAt(wx, wy, mx, my);
			}
			if(FlxG.mouse.justPressedRight || FlxG.mouse.justPressedMiddle)
			{
				panning = true;
				panAnchorX = wx;
				panAnchorY = wy;
			}
		}
		if(panning)
		{
			if(FlxG.mouse.pressedRight || FlxG.mouse.pressedMiddle) setScrollSoWorldAt(panAnchorX, panAnchorY, mx, my);
			else panning = false;
		}

		if(!helpShown && !panning && handleMouse(mx, my, !overUI && !typing)) edited = true;

		if(edited) syncAll();

		updateOverlay();
		updateInfo(worldX(mx), worldY(my));
		trackHistory(elapsed, FlxG.mouse.pressed);

		super.update(elapsed);
	}

	override function destroy()
	{
		FlxG.mouse.visible = false;
		super.destroy();
	}

	// ---------- panels <-> data ----------

	inline function hex(c:Int):String
		return StringTools.hex(c & 0xFFFFFF, 6);

	function parseHex(s:String):Null<Int>
	{
		var t:String = s.trim().replace('#', '').replace('0x', '');
		if(t.length < 1 || t.length > 6) return null;
		var v:Null<Int> = Std.parseInt('0x' + t);
		return (v == null) ? null : (v & 0xFFFFFF);
	}

	function setText(i:FlxUIInputText, s:String):Void
	{
		if(i.text != s) i.text = s;
	}

	function setVis(list:Array<FlxSprite>, v:Bool):Void
	{
		for(w in list)
		{
			w.visible = v;
			w.active = v;
		}
	}

	function targetsFor(action:String):Array<String>
	{
		if(!targetCache.exists(action)) targetCache.set(action, MenuConfig.listTargets(action));
		return targetCache.get(action);
	}

	function syncAll():Void
	{
		syncing = true;
		var e:MenuElement = primary();

		// menu
		nameTxt.text = 'Menu: ' + menuName;
		setText(bgColorInput, hex(file.bgColor));
		setText(bgImageInput, file.bgImage == null ? '' : file.bgImage);
		stepGrid.value = file.gridSize;
		checkSnap.checked = file.snap;
		checkGrid.checked = file.showGrid;
		checkMain.checked = wantMain;

		// element
		var kind:String = (e == null) ? '' : e.kind;
		setVis(imgSlot, kind == 'image' || kind == 'button');
		setVis(shapeSlot, kind == 'shape' || kind == 'button');
		setVis(textSlot, kind == 'text' || kind == 'button');
		setVis(fontSlot, kind == 'text' || kind == 'button');
		setVis(sizeSlot, kind == 'text' || kind == 'button');
		setVis(alignSlot, kind == 'text');
		setVis(buttonSlot, kind == 'button');
		setVis(flipSlot, kind == 'image');

		if(e != null)
		{
			var b:Array<Float> = items[primaryIdx()].getBounds();
			elInfo.text = kind.toUpperCase() + (sel.length > 1 ? '   (' + sel.length + ' selected, edits here change the last one)' : '');
			setText(idInput, e.id);
			stepX.value = e.x;
			stepY.value = e.y;
			stepAngle.value = e.angle;
			stepW.value = e.w > 0 ? e.w : b[2];
			stepH.value = e.h > 0 ? e.h : b[3];
			stepAlpha.value = e.alpha;
			colorLabel.text = switch(kind)
			{
				case 'text': 'Text color (hex):';
				case 'image': 'Tint (hex, FFFFFF = none):';
				default: 'Fill color (hex):';
			}
			setText(colorInput, hex(e.color));
			checkFlip.checked = e.flipX;
			checkAA.checked = e.antialiasing;
			setText(imageInput, e.image);
			setText(textInput, e.text);
			setText(fontInput, e.font);
			stepSize.value = e.size;
			checkBorder.checked = e.border;
			stepRadius.value = e.radius;
			stepOutline.value = e.outline;
			setText(outlineColorInput, hex(e.outlineColor));
			setText(hoverInput, hex(e.hoverColor));
			setText(textColorInput, hex(e.textColor));
		}
		else elInfo.text = 'Nothing selected.\nClick something in the menu, or add one in the Add tab.';

		// action
		var isBtn:Bool = (e != null && e.kind == 'button');
		setVis(actionSlot, isBtn);
		if(isBtn)
		{
			actionInfo.text = 'Button "' + e.id + '"';
			actionNameTxt.text = MenuConfig.actionName(e.action);
			setText(targetInput, e.target);

			var list:Array<String> = targetsFor(e.action);
			var pages:Int = Std.int(Math.max(1, Math.ceil(list.length / TARGET_ROWS)));
			targetPage = Std.int(FlxMath.bound(targetPage, 0, pages - 1));
			for(row in 0...TARGET_ROWS)
			{
				var k:Int = targetPage * TARGET_ROWS + row;
				var btn:FlxUIButton = targetBtns[row];
				btn.visible = btn.active = (k < list.length);
				if(k < list.length)
				{
					var name:String = list[k];
					var text:String = (e.action == 'state') ? MenuConfig.stateLabel(name) + '  [' + name + ']' : name;
					var current:Bool = (e.target == name) || (e.action == 'song' && e.target.split('|')[0] == name);
					btn.label.text = (current ? '> ' : '  ') + text;
				}
			}
			targetPageTxt.text = list.length < 1 ? '' : 'Page ' + (targetPage + 1) + '/' + pages;
			targetNote.text = e.action == 'url' ? 'Type the link above, it opens in the browser.'
				: (list.length < 1 ? 'Nothing to pick here. Type it above.' : 'Click one below, or type it above.');
		}
		else
		{
			actionInfo.text = 'Select a button to choose what it does.\n(Add one in the Add tab.)';
			actionInfo.visible = true;
		}

		syncing = false;
		updateLayers();
	}

	function updateLayers():Void
	{
		var n:Int = file.elements.length;
		var pages:Int = Std.int(Math.max(1, Math.ceil(n / LAYER_ROWS)));
		layerPage = Std.int(FlxMath.bound(layerPage, 0, pages - 1));
		for(row in 0...LAYER_ROWS)
		{
			var idx:Int = n - 1 - (layerPage * LAYER_ROWS + row);
			var b:FlxUIButton = layerBtns[row];
			b.visible = b.active = (idx >= 0);
			if(idx < 0) continue;

			var e:MenuElement = file.elements[idx];
			var info:String = switch(e.kind)
			{
				case 'text': 'text: ' + e.text;
				case 'button': 'button: ' + e.text;
				case 'image': 'image: ' + e.image;
				default: e.shape;
			}
			if(info.length > 34) info = info.substr(0, 33) + '~';
			b.label.text = (sel.contains(idx) ? '> ' : '  ') + e.id + '  (' + info + ')';
		}
		layerPageTxt.text = 'Page ' + (layerPage + 1) + '/' + pages;
	}

	function changeLayerPage(d:Int):Void
	{
		layerPage += d;
		updateLayers();
	}

	function clickLayer(row:Int):Void
	{
		var idx:Int = file.elements.length - 1 - (layerPage * LAYER_ROWS + row);
		if(idx < 0) return;
		if(FlxG.keys.pressed.SHIFT)
		{
			var list:Array<Int> = sel.copy();
			if(list.contains(idx)) list.remove(idx);
			else list.push(idx);
			setSelection(list);
		}
		else setSelection([idx]);
		syncAll();
	}

	function changeTargetPage(d:Int):Void
	{
		targetPage += d;
		syncAll();
	}

	function clickTarget(row:Int):Void
	{
		var e:MenuElement = primary();
		if(e == null || e.kind != 'button') return;
		var list:Array<String> = targetsFor(e.action);
		var k:Int = targetPage * TARGET_ROWS + row;
		if(k < 0 || k >= list.length) return;
		e.target = list[k];
		syncAll();
	}

	function cycleAction(d:Int):Void
	{
		var e:MenuElement = primary();
		if(e == null || e.kind != 'button') return;
		var types:Array<String> = MenuConfig.actionTypes;
		var i:Int = types.indexOf(e.action);
		if(i < 0) i = 0;
		e.action = types[(i + d + types.length) % types.length];
		e.target = '';
		targetPage = 0;
		syncAll();
	}

	// ---------- widget changes ----------

	override function getEvent(id:String, sender:Dynamic, data:Dynamic, ?params:Array<Dynamic>)
	{
		if(syncing) return;

		if(id == FlxUINumericStepper.CHANGE_EVENT && (sender is FlxUINumericStepper))
			onStepper(cast sender);
		else if(id == FlxUIInputText.CHANGE_EVENT && (sender is FlxUIInputText))
			onInput(cast sender);
		else if(id == FlxUICheckBox.CLICK_EVENT && (sender is FlxUICheckBox))
			onCheck(cast sender);
	}

	function onStepper(s:FlxUINumericStepper):Void
	{
		if(s == stepGrid)
		{
			file.gridSize = Std.int(s.value);
			updateGrid();
			return;
		}

		var e:MenuElement = primary();
		if(e == null) return;
		var idx:Int = primaryIdx();

		if(s == stepX) e.x = s.value;
		else if(s == stepY) e.y = s.value;
		else if(s == stepAngle) e.angle = s.value;
		else if(s == stepW) e.w = s.value;
		else if(s == stepH) e.h = s.value;
		else if(s == stepAlpha) e.alpha = s.value;
		else if(s == stepSize) e.size = Std.int(s.value);
		else if(s == stepRadius) e.radius = s.value;
		else if(s == stepOutline) e.outline = s.value;
		else return;
		items[idx].refresh();
	}

	function onInput(t:FlxUIInputText):Void
	{
		if(t == bgColorInput)
		{
			var v:Null<Int> = parseHex(t.text);
			if(v != null)
			{
				file.bgColor = v;
				updateBg();
			}
			return;
		}
		if(t == bgImageInput)
		{
			file.bgImage = t.text.trim();
			updateBg();
			return;
		}

		var e:MenuElement = primary();
		if(e == null) return;
		var idx:Int = primaryIdx();

		if(t == idInput)
		{
			e.id = t.text;
			updateLayers();
			return;
		}
		if(t == targetInput)
		{
			e.target = t.text.trim();
			return;
		}

		var v:Null<Int> = null;
		if(t == colorInput || t == outlineColorInput || t == hoverInput || t == textColorInput)
		{
			v = parseHex(t.text);
			if(v == null) return;
		}

		if(t == colorInput) e.color = v;
		else if(t == outlineColorInput) e.outlineColor = v;
		else if(t == hoverInput) e.hoverColor = v;
		else if(t == textColorInput) e.textColor = v;
		else if(t == imageInput) e.image = t.text.trim();
		else if(t == textInput) e.text = t.text;
		else if(t == fontInput) e.font = t.text.trim();
		else return;
		items[idx].refresh();
		if(t == textInput) updateLayers();
	}

	function onCheck(c:FlxUICheckBox):Void
	{
		if(c == checkSnap) { file.snap = c.checked; return; }
		if(c == checkGrid) { file.showGrid = c.checked; updateGrid(); return; }
		if(c == checkMain) { wantMain = c.checked; return; }

		var e:MenuElement = primary();
		if(e == null) return;
		if(c == checkFlip) e.flipX = c.checked;
		else if(c == checkAA) e.antialiasing = c.checked;
		else if(c == checkBorder) e.border = c.checked;
		else return;
		items[primaryIdx()].refresh();
	}

	function setShape(shape:String):Void
	{
		var e:MenuElement = primary();
		if(e == null) return;
		e.shape = shape;
		items[primaryIdx()].refresh();
	}

	function setAlign(align:String):Void
	{
		var e:MenuElement = primary();
		if(e == null) return;
		e.align = align;
		items[primaryIdx()].refresh();
	}

	function setFont(name:String):Void
	{
		var e:MenuElement = primary();
		if(e == null) return;
		e.font = (name == 'vcr.ttf') ? '' : name;
		items[primaryIdx()].refresh();
		syncAll();
	}

	function cycleFont(d:Int):Void
	{
		var e:MenuElement = primary();
		if(e == null || fontList.length < 1) return;
		var i:Int = fontList.indexOf(e.font.length < 1 ? 'vcr.ttf' : e.font);
		if(i < 0) i = (d > 0) ? -1 : 0;
		setFont(fontList[(i + d + fontList.length) % fontList.length]);
	}

	function cycleImage(d:Int):Void
	{
		var e:MenuElement = primary();
		if(e == null) return;
		if(imageList == null) imageList = CustomMenu.scanImages();
		if(imageList.length < 1)
		{
			message('No images found in your mod\'s images folder. You can type a name instead.');
			return;
		}
		var i:Int = imageList.indexOf(e.image);
		if(i < 0) i = (d > 0) ? -1 : 0;
		e.image = imageList[(i + d + imageList.length) % imageList.length];
		if(e.kind == 'image')
		{
			// use the size of the picture
			e.w = 0;
			e.h = 0;
		}
		items[primaryIdx()].refresh();
		syncAll();
	}

	function clearImage():Void
	{
		var e:MenuElement = primary();
		if(e == null) return;
		e.image = '';
		items[primaryIdx()].refresh();
		syncAll();
	}
}
