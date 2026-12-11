package states.editors;

import flixel.FlxBasic;
import flixel.group.FlxGroup;
import flixel.addons.ui.FlxUI;
import flixel.addons.ui.FlxUICheckBox;
import flixel.addons.ui.FlxUIInputText;
import flixel.addons.ui.FlxUINumericStepper;
import flixel.addons.ui.FlxUITabMenu;
import flixel.ui.FlxButton;
import flixel.graphics.FlxGraphic;
import haxe.Json;

import backend.FreeplayLayout;
import backend.WeekData;
import objects.HealthIcon;
import objects.FreeplayCategoryItem;

/**
 * Freeplay Editor
 *
 * Drag stuff around (arrows = 1px, SHIFT = 10px)
 * Wheel = zoom, right drag = pan, HOME = reset view, ESC = back
 * CTRL+drag = select box (+SHIFT adds), CTRL+click = toggle, CTRL+A = all, ALT+click = cycle
 * CTRL+C/V = copy/paste, DELETE = remove
 * CTRL+Z = undo, CTRL+Y or CTRL+SHIFT+Z = redo, CTRL+S = save
 * PAGE UP/DOWN = change category
 *
 * Saves to data/freeplayLayout.json of the loaded mod (or mods/data)
**/
class FreeplayEditorState extends MusicBeatState
{
	static inline var ID_SONGS:Int = 0;
	static inline var ID_CATS:Int = 1;
	static inline var ID_SCORE:Int = 2;
	static inline var ID_BOTTOM:Int = 3;
	static inline var ID_CUSTOM:Int = 10; // 10 + n = element n

	static inline var SONG_ROWS:Int = 9;

	var camMenu:FlxCamera;
	var camUI:FlxCamera;

	// data
	var layout:FreeplayLayoutFile;
	var curCat:Int = 0;
	var songSel:Int = 0;

	// category screen or song screen
	var songScreen:Bool = false;
	var screenBtn:FlxButton;
	var screenTxt:FlxText;

	var poolNames:Array<String> = [];
	var poolChars:Map<String, String> = new Map<String, String>();
	var poolFolders:Map<String, String> = new Map<String, String>();
	var matches:Array<String> = [];
	var matchIdx:Int = 0;
	var lastFilter:String = null;

	// preview
	var world:FlxGroup;
	var bgPrev:FlxSprite;
	var bgKey:String = null;
	var colGuide:FlxSprite;
	var guideH:Float = 70;
	var catItems:Array<FreeplayCategoryItem> = [];
	var catSig:String = null;
	var songTexts:Array<Alphabet> = [];
	var songIcons:Array<HealthIcon> = [];
	var songSig:String = null;
	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var diffText:FlxText;
	var bottomBG:FlxSprite;
	var bottomText:FlxText;
	var previews:Array<FlxSprite> = [];
	var previewKeys:Array<String> = [];
	var frameLines:Array<FlxSprite> = [];
	var frameLabel:FlxText;
	var idLabels:Array<FlxText> = [];
	var selBox:FlxSprite;
	var marquee:FlxSprite;
	var multiBoxes:Array<FlxSprite> = [];

	// -1 none, 0-3 menu parts, 10+n elements
	// setting `selected` only picks one, use setSelection() for more
	var selected(default, set):Int = -1;
	var multi:Array<Int> = [];

	// mouse press / selection box
	var pressX:Float = 0;
	var pressY:Float = 0;
	var dragMoved:Bool = false;
	var dragCollapse:Bool = false;
	var boxing:Bool = false;
	var boxMoved:Bool = false;
	var boxAdd:Bool = false;
	var boxStartX:Float = 0;
	var boxStartY:Float = 0;
	var boxEndX:Float = 0;
	var boxEndY:Float = 0;
	var boxPrev:Array<Int> = [];
	var boxBase:Array<Int> = [];
	var dragging:Bool = false;
	var dragOffX:Float = 0;
	var dragOffY:Float = 0;
	var panning:Bool = false;
	var panAnchorX:Float = 0;
	var panAnchorY:Float = 0;

	// history is saved as json
	var clipboard:Array<FreeplayElement> = [];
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
	var msgTxt:FlxText;
	var infoTxt:FlxText;
	var msgTimer:Float = 0;
	var syncing:Bool = false;

	// Menu tab
	var fileInfo:FlxText;
	var bgInput:FlxUIInputText;
	var checkHoriz:FlxUICheckBox;
	var checkOther:FlxUICheckBox;
	var stepSpacing:FlxUINumericStepper;
	var stepColW:FlxUINumericStepper;
	var stepCapSize:FlxUINumericStepper;
	var stepSongsX:FlxUINumericStepper;
	var stepSongsY:FlxUINumericStepper;
	var stepCatX:FlxUINumericStepper;
	var stepCatY:FlxUINumericStepper;
	var stepScoreR:FlxUINumericStepper;
	var stepScoreY:FlxUINumericStepper;
	var stepBotX:FlxUINumericStepper;
	var stepBotY:FlxUINumericStepper;

	// Categories tab
	var catInfo:FlxText;
	var catNameInput:FlxUIInputText;
	var checkImage:FlxUICheckBox;
	var catImageInput:FlxUIInputText;
	var stepCatScale:FlxUINumericStepper;
	var alignBtns:Array<FlxButton> = [];
	var checkCaption:FlxUICheckBox;
	var catCaptionInput:FlxUIInputText;
	var captionNote:FlxText;
	var checkCatColor:FlxUICheckBox;
	var catColorInput:FlxUIInputText;

	// Songs tab
	var songsHeader:FlxText;
	var songRows:Array<FlxText> = [];
	var filterInput:FlxUIInputText;
	var matchTxt:FlxText;

	// Elements tab
	var elInfo:FlxText;
	var tagInput:FlxUIInputText;
	var imageInput:FlxUIInputText;
	var textInput:FlxUIInputText;
	var stepSize:FlxUINumericStepper;
	var colorInput:FlxUIInputText;
	var stepElX:FlxUINumericStepper;
	var stepElY:FlxUINumericStepper;
	var stepScaleX:FlxUINumericStepper;
	var stepScaleY:FlxUINumericStepper;
	var stepAlpha:FlxUINumericStepper;
	var checkAA:FlxUICheckBox;
	var checkFlip:FlxUICheckBox;
	var checkFront:FlxUICheckBox;

	override function create()
	{
		FlxG.mouse.visible = true;
		persistentUpdate = true;

		layout = FreeplayLayout.load();
		var fromDisk:Bool = (layout != null);
		if(!fromDisk) layout = FreeplayLayout.defaults();

		loadSongPool();

		camMenu = initPsychCamera(); //must be first or it destroys camUI
		camMenu.bgColor = 0xFF2A2A2E;
		camMenu.zoom = 0.62;
		resetView();

		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.add(camUI, false);

		world = new FlxGroup();
		add(world);

		selBox = new FlxSprite().makeGraphic(1, 1, 0xFFFFE23D);
		selBox.alpha = 0.25;
		selBox.visible = false;
		marquee = new FlxSprite().makeGraphic(1, 1, 0xFF3DA5FF);
		marquee.alpha = 0.25;
		marquee.visible = false;

		bgPrev = new FlxSprite();
		colGuide = new FlxSprite().makeGraphic(1, 1, 0xFF3DA5FF);
		colGuide.alpha = 0.12;

		scoreBG = new FlxSprite().makeGraphic(1, 66, 0xFF000000);
		scoreBG.alpha = 0.6;
		scoreText = new FlxText(0, 0, 0, 'PERSONAL BEST: 0 (0.00%)', 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);
		diffText = new FlxText(0, 0, 0, '< NORMAL >', 24);
		diffText.font = scoreText.font;

		bottomBG = new FlxSprite().makeGraphic(FlxG.width, 26, 0xFF000000);
		bottomBG.alpha = 0.6;
		bottomText = new FlxText(0, 0, FlxG.width, 'Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.', 16);
		bottomText.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER);

		for (i in 0...4)
		{
			var line:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFFFFFFFF);
			line.alpha = 0.5;
			frameLines.push(line);
		}
		frameLabel = new FlxText(0, 0, 0, 'screen (' + FlxG.width + ' x ' + FlxG.height + ')', 24);
		frameLabel.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, LEFT);
		frameLabel.alpha = 0.6;

		for (n in ['SONG LIST', 'CATEGORIES', 'SCORE BOX', 'BOTTOM BAR'])
		{
			var l:FlxText = new FlxText(0, 0, 0, n, 16);
			l.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			idLabels.push(l);
		}

		addEditorBox();

		screenBtn = new FlxButton(UI_box.x, UI_box.y + UI_box.height + 8, 'Switch screen', toggleScreen);
		screenBtn.cameras = [camUI];
		add(screenBtn);
		screenTxt = new FlxText(UI_box.x + 90, UI_box.y + UI_box.height + 12, 240, '');
		screenTxt.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		screenTxt.cameras = [camUI];
		add(screenTxt);
		updateScreenLabel();
		infoTxt = new FlxText(10, FlxG.height - 82, FlxG.width - 350, 'Drag = move   CTRL+drag = selection box (+SHIFT = add)   CTRL+click = toggle   CTRL+A = select all   CTRL+C / CTRL+V = copy / paste your elements   DELETE = remove   CTRL+Z = undo   CTRL+SHIFT+Z = redo   CTRL+S = save   PAGE UP / DOWN = category   TAB = switch between the category screen and the song screen   ALT+click = cycle overlapping objects   Arrows = 1px (SHIFT 10px)   Wheel = zoom   Right mouse drag = pan   HOME = reset view   ESC = back', 14);
		infoTxt.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		infoTxt.cameras = [camUI];
		add(infoTxt);

		msgTxt = new FlxText(10, FlxG.height - 28, FlxG.width - 350, '', 16);
		msgTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		msgTxt.cameras = [camUI];
		add(msgTxt);

		buildCategoryItems();
		buildSongPreview();
		catSig = catSignature();
		songSig = songSignature();
		rebuildWorld();
		refreshMatches();
		syncAll();

		savedState = captureState();
		message(fromDisk ? 'Loaded ' + FreeplayLayout.FILE + '.' : 'No saved layout yet: this is the normal Freeplay menu. Add categories / elements and press CTRL+S.');

		super.create();
	}

	// ui shell

	function addEditorBox():Void
	{
		var tabs = [
			{name: 'Menu', label: 'Menu'},
			{name: 'Categories', label: 'Categories'},
			{name: 'Songs', label: 'Songs'},
			{name: 'Elements', label: 'Elements'}
		];
		UI_box = new FlxUITabMenu(null, tabs, true);
		UI_box.resize(330, 520);
		UI_box.x = FlxG.width - UI_box.width - 10;
		UI_box.y = 10;
		UI_box.scrollFactor.set();
		add(UI_box);

		addMenuTab();
		addCategoriesTab();
		addSongsTab();
		addElementsTab();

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
			for (member in group.members)
				if(member != null) setCamerasRecursive(member, cam);
		}
		else if(Std.isOfType(obj, FlxTypedSpriteGroup))
		{
			var group:FlxTypedSpriteGroup<FlxSprite> = cast obj;
			for (member in group.members)
				if(member != null) setCamerasRecursive(member, cam);
		}
	}

	function stepper(x:Float, y:Float, step:Float, min:Float, max:Float, decimals:Int = 0):FlxUINumericStepper
	{
		return new FlxUINumericStepper(x, y, step, 0, min, max, decimals);
	}

	function label(group:FlxUI, target:FlxSprite, text:String):Void
	{
		group.add(new FlxText(target.x, target.y - 15, 0, text));
	}

	function addMenuTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Menu';

		fileInfo = new FlxText(10, 8, 310, '');
		var saveBtn:FlxButton = new FlxButton(10, 45, 'Save', saveLayout);
		var reloadBtn:FlxButton = new FlxButton(100, 45, 'Reload', reloadLayout);
		var resetBtn:FlxButton = new FlxButton(190, 45, 'Reset', resetLayout);

		bgInput = new FlxUIInputText(10, 95, 200, 'menuDesat', 8);
		checkHoriz = new FlxUICheckBox(10, 125, null, null, 'Categories scroll horizontally', 250);
		checkOther = new FlxUICheckBox(10, 150, null, null, 'Songs without a category go in "Other"', 280);

		stepSpacing = stepper(10, 195, 5, -500, 500);
		stepColW = stepper(170, 195, 10, 50, 3000);
		stepCapSize = stepper(10, 250, 2, 8, 120);

		stepSongsX = stepper(10, 310, 10, -999999, 999999);
		stepSongsY = stepper(100, 310, 10, -999999, 999999);
		stepCatX = stepper(10, 350, 10, -999999, 999999);
		stepCatY = stepper(100, 350, 10, -999999, 999999);
		stepScoreR = stepper(10, 390, 10, -999999, 999999);
		stepScoreY = stepper(100, 390, 10, -999999, 999999);
		stepBotX = stepper(10, 430, 10, -999999, 999999);
		stepBotY = stepper(100, 430, 10, -999999, 999999);

		tab.add(fileInfo);
		tab.add(saveBtn);
		tab.add(reloadBtn);
		tab.add(resetBtn);
		tab.add(new FlxText(10, 80, 0, 'Background image (images/<name>.png):'));
		tab.add(bgInput);
		tab.add(checkHoriz);
		tab.add(checkOther);
		label(tab, stepSpacing, 'Space between vertical categories:');
		label(tab, stepColW, 'Category column width:');
		label(tab, stepCapSize, 'Caption size (horizontal):');
		tab.add(new FlxText(10, 278, 0, 'Positions (you can also just drag them):'));
		label(tab, stepSongsX, 'Song list X / Y (selected song):');
		label(tab, stepCatX, 'Categories X / Y (column left, selected top):');
		label(tab, stepScoreR, 'Score box right edge / Y:');
		label(tab, stepBotX, 'Bottom bar X / Y:');
		for (s in [stepSpacing, stepColW, stepCapSize, stepSongsX, stepSongsY, stepCatX, stepCatY, stepScoreR, stepScoreY, stepBotX, stepBotY])
			tab.add(s);

		UI_box.addGroup(tab);
	}

	function addCategoriesTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Categories';

		var addBtn:FlxButton = new FlxButton(10, 10, 'Add', addCategory);
		var removeBtn:FlxButton = new FlxButton(100, 10, 'Remove', removeCategory);
		var prevBtn:FlxButton = new FlxButton(190, 10, '< Prev', function() selectCategory(-1));
		var upBtn:FlxButton = new FlxButton(10, 35, 'Move up', function() moveCategory(-1));
		var downBtn:FlxButton = new FlxButton(100, 35, 'Move down', function() moveCategory(1));
		var nextBtn:FlxButton = new FlxButton(190, 35, 'Next >', function() selectCategory(1));

		catInfo = new FlxText(10, 62, 310, 'No categories');

		catNameInput = new FlxUIInputText(10, 95, 200, '', 8);
		checkImage = new FlxUICheckBox(10, 120, null, null, 'Image category (off = text)', 250);
		catImageInput = new FlxUIInputText(10, 165, 220, '', 8);
		stepCatScale = stepper(10, 210, 0.05, 0.01, 20, 2);

		var names:Array<String> = ['Left', 'Center', 'Right'];
		var values:Array<String> = ['left', 'center', 'right'];
		for (i in 0...3)
		{
			var v:String = values[i];
			var btn:FlxButton = new FlxButton(10 + i * 90, 255, names[i], function() setAlign(v));
			alignBtns.push(btn);
		}
		var allBtn:FlxButton = new FlxButton(10, 280, 'Align all', alignAll);

		checkCaption = new FlxUICheckBox(10, 320, null, null, 'Caption under the image', 250);
		catCaptionInput = new FlxUIInputText(10, 360, 220, '', 8);
		captionNote = new FlxText(10, 385, 310, '');
		checkCatColor = new FlxUICheckBox(10, 420, null, null, 'Own background color', 250);
		catColorInput = new FlxUIInputText(100, 445, 70, '9271FD', 8);

		tab.add(addBtn);
		tab.add(removeBtn);
		tab.add(prevBtn);
		tab.add(upBtn);
		tab.add(downBtn);
		tab.add(nextBtn);
		tab.add(catInfo);
		tab.add(new FlxText(10, 80, 0, 'Name (shown when the category is text):'));
		tab.add(catNameInput);
		tab.add(checkImage);
		tab.add(new FlxText(10, 150, 0, 'Image (images/<name>.png):'));
		tab.add(catImageInput);
		label(tab, stepCatScale, 'Scale:');
		tab.add(stepCatScale);
		tab.add(new FlxText(10, 240, 0, 'Alignment inside the category column:'));
		for (b in alignBtns) tab.add(b);
		tab.add(allBtn);
		tab.add(checkCaption);
		tab.add(new FlxText(10, 345, 0, 'Caption text:'));
		tab.add(catCaptionInput);
		tab.add(captionNote);
		tab.add(checkCatColor);
		tab.add(new FlxText(10, 448, 0, 'Color (hex):'));
		tab.add(catColorInput);

		UI_box.addGroup(tab);
	}

	function addSongsTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Songs';

		songsHeader = new FlxText(10, 10, 310, '');
		tab.add(songsHeader);
		for (i in 0...SONG_ROWS)
		{
			var row:FlxText = new FlxText(10, 32 + i * 15, 310, '');
			songRows.push(row);
			tab.add(row);
		}

		tab.add(new FlxButton(10, 180, 'Select up', function() moveSongSel(-1)));
		tab.add(new FlxButton(100, 180, 'Select down', function() moveSongSel(1)));
		tab.add(new FlxButton(190, 180, 'Remove', removeSong));
		tab.add(new FlxButton(10, 205, 'Move up', function() reorderSong(-1)));
		tab.add(new FlxButton(100, 205, 'Move down', function() reorderSong(1)));

		filterInput = new FlxUIInputText(10, 265, 200, '', 8);
		matchTxt = new FlxText(10, 290, 310, '');

		tab.add(new FlxText(10, 250, 0, 'Add a song (type to filter, then pick):'));
		tab.add(filterInput);
		tab.add(matchTxt);
		tab.add(new FlxButton(10, 310, '< Prev', function() moveMatch(-1)));
		tab.add(new FlxButton(100, 310, 'Next >', function() moveMatch(1)));
		tab.add(new FlxButton(190, 310, 'Add', addPickedSong));
		tab.add(new FlxButton(10, 340, 'Add unassigned', addUnassigned));
		tab.add(new FlxText(10, 375, 310, 'The songs of a category are listed in this order. A song can be in several categories. Songs always scroll vertically.'));

		UI_box.addGroup(tab);
	}

	function addElementsTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Elements';

		var addImgBtn:FlxButton = new FlxButton(10, 10, 'Add image', function() addElement('image'));
		var addTxtBtn:FlxButton = new FlxButton(100, 10, 'Add text', function() addElement('text'));
		var removeBtn:FlxButton = new FlxButton(190, 10, 'Remove', removeSelected);
		var prevBtn:FlxButton = new FlxButton(100, 35, '< Prev', function() selectElement(-1));
		var nextBtn:FlxButton = new FlxButton(190, 35, 'Next >', function() selectElement(1));

		elInfo = new FlxText(10, 62, 310, 'No element selected');

		tagInput = new FlxUIInputText(10, 100, 140, '', 8);
		imageInput = new FlxUIInputText(10, 140, 220, '', 8);
		textInput = new FlxUIInputText(10, 180, 220, '', 8);
		stepSize = stepper(10, 220, 2, 4, 400);
		colorInput = new FlxUIInputText(100, 220, 70, 'FFFFFF', 8);
		stepElX = stepper(10, 260, 10, -999999, 999999);
		stepElY = stepper(100, 260, 10, -999999, 999999);
		stepScaleX = stepper(10, 300, 0.1, 0.01, 1000, 2);
		stepScaleY = stepper(100, 300, 0.1, 0.01, 1000, 2);
		stepAlpha = stepper(10, 340, 0.1, 0, 1, 2);
		checkAA = new FlxUICheckBox(10, 365, null, null, 'Antialiasing', 100);
		checkFlip = new FlxUICheckBox(10, 390, null, null, 'Flip X', 100);
		checkFront = new FlxUICheckBox(10, 415, null, null, 'In front of the menu', 200);

		tab.add(addImgBtn);
		tab.add(addTxtBtn);
		tab.add(removeBtn);
		tab.add(prevBtn);
		tab.add(nextBtn);
		tab.add(elInfo);
		tab.add(new FlxText(10, 85, 0, 'Tag:'));
		tab.add(new FlxText(10, 125, 0, 'Image (images/<name>.png, image elements):'));
		tab.add(new FlxText(10, 165, 0, 'Text (text elements):'));
		tab.add(new FlxText(100, 205, 0, 'Color (hex):'));
		label(tab, stepSize, 'Text size:');
		label(tab, stepElX, 'X / Y:');
		label(tab, stepScaleX, 'Scale X / Y:');
		label(tab, stepAlpha, 'Alpha:');
		for (s in [stepSize, stepElX, stepElY, stepScaleX, stepScaleY, stepAlpha]) tab.add(s);
		tab.add(checkAA);
		tab.add(checkFlip);
		tab.add(checkFront);
		tab.add(new FlxText(10, 445, 310, 'Elements are drawn behind the menu unless they are\nin front. Your own images are looked up like the\ngame does: images/<name>.png (mod folder first).'));
		tab.add(tagInput);
		tab.add(imageInput);
		tab.add(textInput);
		tab.add(colorInput);

		UI_box.addGroup(tab);
	}

	// data helpers

	function curCategory():FreeplayCategory
		return (curCat >= 0 && curCat < layout.categories.length) ? layout.categories[curCat] : null;

	function curElement():FreeplayElement
		return (selected >= ID_CUSTOM && selected - ID_CUSTOM < layout.elements.length) ? layout.elements[selected - ID_CUSTOM] : null;

	function loadSongPool():Void
	{
		poolNames = [];
		poolChars = new Map<String, String>();
		poolFolders = new Map<String, String>();
		try
		{
			WeekData.reloadWeekFiles(null); //null = every week
			for (weekName in WeekData.weeksList)
			{
				var week:WeekData = WeekData.weeksLoaded.get(weekName);
				if(week == null || week.songs == null) continue;
				for (song in week.songs)
				{
					var name:String = Std.string(song[0]);
					if(poolNames.contains(name)) continue;
					poolNames.push(name);
					poolChars.set(name, Std.string(song[1]));
					poolFolders.set(name, week.folder == null ? '' : week.folder);
				}
			}
		}
		catch(e:Dynamic) {}
	}

	// categories

	function addCategory():Void
	{
		layout.categories.push(FreeplayLayout.newCategory(layout.categories.length + 1));
		curCat = layout.categories.length - 1;
		songSel = 0;
		syncAll();
	}

	function removeCategory():Void
	{
		var c:FreeplayCategory = curCategory();
		if(c == null) return;
		layout.categories.remove(c);
		if(curCat >= layout.categories.length) curCat = layout.categories.length - 1;
		if(curCat < 0) curCat = 0;
		songSel = 0;
		syncAll();
	}

	function selectCategory(dir:Int):Void
	{
		var n:Int = layout.categories.length;
		if(n < 1) return;
		curCat = ((curCat + dir) % n + n) % n;
		songSel = 0;
		syncAll();
	}

	function moveCategory(dir:Int):Void
	{
		var to:Int = curCat + dir;
		if(curCategory() == null || to < 0 || to >= layout.categories.length) return;
		var c:FreeplayCategory = layout.categories[curCat];
		layout.categories[curCat] = layout.categories[to];
		layout.categories[to] = c;
		curCat = to;
		syncAll();
	}

	function setAlign(value:String):Void
	{
		var c:FreeplayCategory = curCategory();
		if(c == null) return;
		c.align = value;
		syncAll();
	}

	function alignAll():Void
	{
		var c:FreeplayCategory = curCategory();
		if(c == null) return;
		for (o in layout.categories) o.align = c.align;
		message('Every category is now aligned ' + c.align + '.');
		syncAll();
	}

	// songs of a category

	function curSongs():Array<String>
	{
		var c:FreeplayCategory = curCategory();
		return c != null ? c.songs : [];
	}

	function moveSongSel(dir:Int):Void
	{
		var n:Int = curSongs().length;
		if(n < 1) return;
		songSel = ((songSel + dir) % n + n) % n;
		syncAll();
	}

	function removeSong():Void
	{
		var list:Array<String> = curSongs();
		if(songSel < 0 || songSel >= list.length) return;
		list.splice(songSel, 1);
		if(songSel >= list.length) songSel = list.length - 1;
		if(songSel < 0) songSel = 0;
		syncAll();
	}

	function reorderSong(dir:Int):Void
	{
		var list:Array<String> = curSongs();
		var to:Int = songSel + dir;
		if(songSel < 0 || songSel >= list.length || to < 0 || to >= list.length) return;
		var s:String = list[songSel];
		list[songSel] = list[to];
		list[to] = s;
		songSel = to;
		syncAll();
	}

	function hasSong(list:Array<String>, name:String):Bool
	{
		for (s in list)
			if(FreeplayLayout.sameSong(s, name)) return true;
		return false;
	}

	function moveMatch(dir:Int):Void
	{
		if(matches.length < 1) return;
		matchIdx = ((matchIdx + dir) % matches.length + matches.length) % matches.length;
		syncAll();
	}

	function addPickedSong():Void
	{
		var c:FreeplayCategory = curCategory();
		if(c == null) { message('Add a category first (Categories tab).'); return; }
		if(matches.length < 1) { message('No song matches the filter.'); return; }

		var name:String = matches[matchIdx];
		if(hasSong(c.songs, name)) { message(name + ' is already in this category.'); return; }
		c.songs.push(name);
		songSel = c.songs.length - 1;
		syncAll();
	}

	// adds all uncategorized songs
	function addUnassigned():Void
	{
		var c:FreeplayCategory = curCategory();
		if(c == null) { message('Add a category first (Categories tab).'); return; }

		var added:Int = 0;
		for (name in poolNames)
		{
			var used:Bool = false;
			for (o in layout.categories)
				if(hasSong(o.songs, name)) { used = true; break; }
			if(!used) { c.songs.push(name); added++; }
		}
		message('Added ' + added + ' song' + (added == 1 ? '' : 's') + ' to "' + c.name + '".');
		syncAll();
	}

	function refreshMatches():Void
	{
		var f:String = filterInput == null ? '' : filterInput.text.trim().toLowerCase();
		lastFilter = f;
		matches = [for (n in poolNames) if(f.length < 1 || n.toLowerCase().indexOf(f) > -1) n];
		if(matchIdx >= matches.length) matchIdx = 0;
	}

	// your own elements

	function addElement(kind:String):Void
	{
		layout.elements.push(FreeplayLayout.newElement(kind, layout.elements.length + 1));
		var e:FreeplayElement = layout.elements[layout.elements.length - 1];
		e.x = Math.round(worldX(camMenu.width / 2 - 100));
		e.y = Math.round(worldY(camMenu.height / 2 - 60));
		selected = ID_CUSTOM + layout.elements.length - 1;
		rebuildWorld();
		syncAll();
	}

	function removeSelected():Void
	{
		var doomed:Array<FreeplayElement> = [];
		for (id in multi)
			if(id >= ID_CUSTOM && id - ID_CUSTOM < layout.elements.length) doomed.push(layout.elements[id - ID_CUSTOM]);

		if(doomed.length < 1)
		{
			message(multi.length > 0 ? 'The built in parts of the menu can\'t be removed.' : 'Nothing selected to remove.');
			return;
		}
		for (d in doomed) layout.elements.remove(d);
		selected = -1;
		rebuildWorld();
		syncAll();
	}

	function selectElement(dir:Int):Void
	{
		var n:Int = layout.elements.length;
		if(n < 1) return;
		var idx:Int = (selected >= ID_CUSTOM) ? selected - ID_CUSTOM + dir : (dir > 0 ? 0 : n - 1);
		if(idx < 0) idx = n - 1;
		if(idx >= n) idx = 0;
		selected = ID_CUSTOM + idx;
		syncAll();
	}

	// data <-> ui

	// data -> widgets
	function syncAll():Void
	{
		syncing = true;
		fileInfo.text = 'Saves to:\n' + FreeplayLayout.savePath();
		bgInput.text = layout.bgImage;
		checkHoriz.checked = layout.catScroll == 'horizontal';
		checkOther.checked = layout.showUncategorized;
		stepSpacing.value = layout.catSpacing;
		stepColW.value = layout.catWidth;
		stepCapSize.value = layout.captionSize;
		stepSongsX.value = layout.songsX;
		stepSongsY.value = layout.songsY;
		stepCatX.value = layout.catX;
		stepCatY.value = layout.catY;
		stepScoreR.value = layout.scoreRight;
		stepScoreY.value = layout.scoreY;
		stepBotX.value = layout.bottomX;
		stepBotY.value = layout.bottomY;

		syncCategoryWidgets();
		syncSongsTab();
		syncElementWidgets();
		syncing = false;
	}

	function syncCategoryWidgets():Void
	{
		var was:Bool = syncing;
		syncing = true;
		var c:FreeplayCategory = curCategory();
		if(c == null)
		{
			catInfo.text = 'No categories yet: press Add.';
			captionNote.text = '';
			for (b in alignBtns) b.label.text = b.label.text.replace('> ', '');
		}
		else
		{
			catInfo.text = 'Category ' + (curCat + 1) + ' / ' + layout.categories.length + '  (' + c.songs.length + ' song' + (c.songs.length == 1 ? '' : 's') + ')';
			catNameInput.text = c.name;
			checkImage.checked = c.type == 'image';
			catImageInput.text = c.image;
			stepCatScale.value = c.scale;
			checkCaption.checked = c.hasCaption;
			catCaptionInput.text = c.caption;
			checkCatColor.checked = c.hasColor;
			catColorInput.text = StringTools.hex(c.color & 0xFFFFFF, 6);
			var values:Array<String> = ['left', 'center', 'right'];
			var names:Array<String> = ['Left', 'Center', 'Right'];
			for (i in 0...3) alignBtns[i].label.text = (c.align == values[i] ? '> ' : '') + names[i];

			if(layout.catScroll != 'horizontal') captionNote.text = 'Captions are off: they only work when the categories scroll horizontally (Menu tab).';
			else if(c.type != 'image') captionNote.text = 'Captions are only for image categories.';
			else captionNote.text = 'The caption is shown under the image.';
		}
		syncing = was;
	}

	function syncSongsTab():Void
	{
		var c:FreeplayCategory = curCategory();
		var list:Array<String> = curSongs();
		songsHeader.text = c == null ? 'No category: add one in the Categories tab.' : 'Songs of "' + c.name + '" (' + list.length + ')';

		var start:Int = Std.int(Math.max(0, Math.min(songSel - Std.int(SONG_ROWS / 2), list.length - SONG_ROWS)));
		for (i in 0...SONG_ROWS)
		{
			var idx:Int = start + i;
			songRows[i].text = idx < list.length ? (idx == songSel ? '> ' : '   ') + (idx + 1) + '. ' + list[idx] : '';
		}

		refreshMatches();
		matchTxt.text = matches.length > 0 ? matches[matchIdx] + '   (' + (matchIdx + 1) + ' / ' + matches.length + ')' : 'No song matches.';
	}

	function syncElementWidgets():Void
	{
		var was:Bool = syncing;
		syncing = true;
		var e:FreeplayElement = curElement();
		if(e == null)
		{
			elInfo.text = 'No element selected\n(' + layout.elements.length + ' in the menu)';
		}
		else
		{
			elInfo.text = 'Element ' + (selected - ID_CUSTOM + 1) + ' / ' + layout.elements.length + ' (' + e.kind + ')';
			tagInput.text = e.tag;
			imageInput.text = e.image;
			textInput.text = e.text;
			stepSize.value = e.size;
			colorInput.text = StringTools.hex(e.color & 0xFFFFFF, 6);
			stepElX.value = e.x;
			stepElY.value = e.y;
			stepScaleX.value = e.scaleX;
			stepScaleY.value = e.scaleY;
			stepAlpha.value = e.alpha;
			checkAA.checked = e.antialiasing;
			checkFlip.checked = e.flipX;
			checkFront.checked = e.front;
		}
		syncing = was;
	}

	// widgets -> data (called every frame while nothing else changed the data)
	function pollWidgets():Void
	{
		layout.bgImage = bgInput.text.trim();
		layout.catScroll = checkHoriz.checked ? 'horizontal' : 'vertical';
		layout.showUncategorized = checkOther.checked;
		layout.catSpacing = stepSpacing.value;
		layout.catWidth = Math.max(1, stepColW.value);
		layout.captionSize = Std.int(stepCapSize.value);
		layout.songsX = stepSongsX.value;
		layout.songsY = stepSongsY.value;
		layout.catX = stepCatX.value;
		layout.catY = stepCatY.value;
		layout.scoreRight = stepScoreR.value;
		layout.scoreY = stepScoreY.value;
		layout.bottomX = stepBotX.value;
		layout.bottomY = stepBotY.value;

		var c:FreeplayCategory = curCategory();
		if(c != null)
		{
			c.name = catNameInput.text;
			c.type = checkImage.checked ? 'image' : 'text';
			c.image = catImageInput.text.trim();
			c.scale = Math.max(0.01, stepCatScale.value);
			c.hasCaption = checkCaption.checked;
			c.caption = catCaptionInput.text;
			c.hasColor = checkCatColor.checked;
			var catParsed:Null<Int> = Std.parseInt('0x' + catColorInput.text.trim());
			if(catParsed != null) c.color = catParsed & 0xFFFFFF;
		}

		var e:FreeplayElement = curElement();
		if(e != null)
		{
			e.tag = tagInput.text.trim();
			e.image = imageInput.text.trim();
			e.text = textInput.text;
			e.size = Std.int(stepSize.value);
			var parsed:Null<Int> = Std.parseInt('0x' + colorInput.text.trim());
			if(parsed != null) e.color = parsed & 0xFFFFFF;
			e.x = stepElX.value;
			e.y = stepElY.value;
			e.scaleX = stepScaleX.value;
			e.scaleY = stepScaleY.value;
			e.alpha = stepAlpha.value;
			e.antialiasing = checkAA.checked;
			e.flipX = checkFlip.checked;
			e.front = checkFront.checked;
		}

		if(filterInput.text.trim().toLowerCase() != lastFilter)
		{
			matchIdx = 0;
			syncSongsTab();
		}
	}

	// preview

	function findGraphic(key:String):FlxGraphic
	{
		if(key == null || key.length < 1) return null;
		return Paths.image(key);
	}

	function catSignature():String
	{
		var b:StringBuf = new StringBuf();
		b.add(layout.catScroll);
		b.add('|');
		b.add(layout.captionSize);
		for (c in layout.categories)
		{
			b.add('#');
			b.add(c.name);
			b.add('|');
			b.add(c.type);
			b.add('|');
			b.add(c.image);
			b.add('|');
			b.add(c.scale);
			b.add('|');
			b.add(c.hasCaption);
			b.add('|');
			b.add(c.caption);
		}
		return b.toString();
	}

	function songSignature():String
		return curCat + ':' + curSongs().join('|');

	function buildCategoryItems():Void
	{
		for (it in catItems) it.destroy();
		catItems = [];
		for (c in layout.categories)
			catItems.push(new FreeplayCategoryItem(c, layout.catScroll == 'horizontal', layout.captionSize));
	}

	function buildSongPreview():Void
	{
		for (t in songTexts) t.destroy();
		for (i in songIcons) if(i != null) i.destroy();
		songTexts = [];
		songIcons = [];

		var names:Array<String> = curSongs();
		var list:Array<String> = names.length > 0 ? names.slice(0, 5) : ['Song 1', 'Song 2', 'Song 3'];

		var oldDir:String = Mods.currentModDirectory;
		for (name in list)
		{
			var t:Alphabet = new Alphabet(layout.songsX, layout.songsY, name, true);
			t.scaleX = Math.min(1, 980 / t.width);
			songTexts.push(t);

			var icon:HealthIcon = null;
			try
			{
				Mods.currentModDirectory = poolFolders.exists(name) ? poolFolders.get(name) : oldDir;
				icon = new HealthIcon(poolChars.exists(name) ? poolChars.get(name) : 'face');
				icon.scrollFactor.set(1, 1); //HealthIcon pins itself to the screen
				icon.sprTracker = t;
			}
			catch(e:Dynamic) { icon = null; }
			songIcons.push(icon);
		}
		Mods.currentModDirectory = oldDir;
	}

	function addPreview(i:Int):Void
	{
		var e:FreeplayElement = layout.elements[i];
		var s:FlxSprite;
		if(e.kind == 'text') s = new FlxText(0, 0, 0, ' ', e.size);
		else s = new FlxSprite();
		previews[i] = s;
		world.add(s);
	}

	// rebuild in draw order
	function rebuildWorld():Void
	{
		world.clear();
		world.add(bgPrev);

		previews = [];
		previewKeys = [];
		for (i in 0...layout.elements.length)
		{
			previews.push(null);
			previewKeys.push(null);
		}

		for (i in 0...layout.elements.length)
			if(!layout.elements[i].front) addPreview(i);

		world.add(colGuide);
		for (it in catItems)
			for (o in it.objects()) world.add(o);
		for (t in songTexts) world.add(t);
		for (ic in songIcons) if(ic != null) world.add(ic);
		world.add(scoreBG);
		world.add(diffText);
		world.add(scoreText);

		for (i in 0...layout.elements.length)
			if(layout.elements[i].front) addPreview(i);

		world.add(bottomBG);
		world.add(bottomText);
		for (l in frameLines) world.add(l);
		world.add(frameLabel);
		for (l in idLabels) world.add(l);
		for (b in multiBoxes) world.add(b);
		world.add(selBox);
		world.add(marquee);
	}

	function applyPreview(i:Int):Void
	{
		var e:FreeplayElement = layout.elements[i];
		var s:FlxSprite = previews[i];
		if(s == null) return;

		var key:String = e.kind + '|' + e.image + '|' + e.text + '|' + e.size + '|' + e.color;
		if(previewKeys[i] != key)
		{
			previewKeys[i] = key;
			if(e.kind == 'text')
			{
				var t:FlxText = cast s;
				t.text = e.text.length > 0 ? e.text : ' ';
				t.setFormat(Paths.font("vcr.ttf"), e.size, FlxColor.fromInt(0xFF000000 | e.color), LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			}
			else
			{
				var g:FlxGraphic = findGraphic(e.image);
				if(g != null) s.loadGraphic(g);
				else s.makeGraphic(200, 200, 0xFF777777);
			}
		}
		FreeplayLayout.applyElement(s, e);
	}

	function refreshPreviews():Void
	{
		var rebuild:Bool = false;

		var cs:String = catSignature();
		if(cs != catSig)
		{
			catSig = cs;
			buildCategoryItems();
			rebuild = true;
		}

		var ss:String = songSignature();
		if(ss != songSig)
		{
			songSig = ss;
			buildSongPreview();
			rebuild = true;
		}

		if(previews.length != layout.elements.length) rebuild = true;
		else
		{
			for (i in 0...previews.length)
				if(previews[i] == null || (layout.elements[i].kind == 'text') != Std.isOfType(previews[i], FlxText)) rebuild = true;
		}
		if(rebuild) rebuildWorld();

		// background
		var wanted:String = layout.bgImage;
		if(wanted != bgKey)
		{
			bgKey = wanted;
			var g:FlxGraphic = findGraphic(wanted);
			if(g == null) g = findGraphic('menuDesat');
			if(g != null) bgPrev.loadGraphic(g);
			bgPrev.color = 0xFF9271FD;
			bgPrev.setPosition((FlxG.width - bgPrev.width) / 2, (FlxG.height - bgPrev.height) / 2);
		}

		var curC:FreeplayCategory = curCategory();
		bgPrev.color = (!songScreen && curC != null && curC.hasColor) ? FlxColor.fromInt(0xFF000000 | (curC.color & 0xFFFFFF)) : FlxColor.fromInt(0xFF9271FD);

		for (i in 0...layout.elements.length) applyPreview(i);

		// categories
		FreeplayCategoryItem.layoutItems(catItems, layout, curCat);
		var horizontal:Bool = layout.catScroll == 'horizontal';
		for (i in 0...catItems.length)
		{
			catItems[i].setVisible(!songScreen && (!horizontal || i == curCat));
			catItems[i].setAlpha(i == curCat ? 1 : 0.55);
		}
		guideH = (curCat < catItems.length) ? Math.max(40, catItems[curCat].h) : 70;
		colGuide.scale.set(Math.max(1, layout.catWidth), guideH);
		colGuide.updateHitbox();
		colGuide.setPosition(layout.catX, layout.catY);

		// songs: the first one is the selected one
		for (i in 0...songTexts.length)
		{
			var t:Alphabet = songTexts[i];
			t.x = layout.songsX + i * 20;
			t.y = layout.songsY + i * 156; //same as FreeplayState.updateTexts
			t.alpha = i == 0 ? 1 : 0.6;
			if(songIcons[i] != null) songIcons[i].alpha = i == 0 ? 1 : 0.6;
		}

		for (t in songTexts) t.visible = songScreen;
		for (ic in songIcons) if(ic != null) ic.visible = songScreen;
		scoreBG.visible = scoreText.visible = diffText.visible = songScreen;
		var hint:String = songScreen
			? 'Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.'
			: 'Press ' + (layout.catScroll == 'horizontal' ? 'LEFT / RIGHT' : 'UP / DOWN') + ' to change the category / Press ACCEPT to open it / Press BACK to leave.';
		if(bottomText.text != hint) bottomText.text = hint;

		// same math as FreeplayState.positionHighscore
		scoreText.x = layout.scoreRight - scoreText.width - 6;
		scoreText.y = layout.scoreY + 5;
		scoreBG.y = layout.scoreY;
		scoreBG.scale.x = layout.scoreRight - scoreText.x + 6;
		scoreBG.x = layout.scoreRight - scoreBG.scale.x / 2;
		diffText.x = Std.int(scoreBG.x + scoreBG.width / 2) - diffText.width / 2;
		diffText.y = scoreText.y + 36;
		bottomBG.setPosition(layout.bottomX, layout.bottomY);
		bottomText.setPosition(layout.bottomX, layout.bottomY + 4);

		// frame of the screen
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		var t:Float = 3 / camMenu.zoom;
		frameLines[0].scale.set(w, t); frameLines[0].updateHitbox(); frameLines[0].setPosition(0, 0);
		frameLines[1].scale.set(w, t); frameLines[1].updateHitbox(); frameLines[1].setPosition(0, h - t);
		frameLines[2].scale.set(t, h); frameLines[2].updateHitbox(); frameLines[2].setPosition(0, 0);
		frameLines[3].scale.set(t, h); frameLines[3].updateHitbox(); frameLines[3].setPosition(w - t, 0);
		frameLabel.setPosition(0, -34);
	}

	// bounds / selection / dragging

	// category screen / song screen

	function toggleScreen():Void
	{
		songScreen = !songScreen;
		if(!songScreen)
		{
			var kept:Array<Int> = [for (id in multi) if(id != ID_SONGS && id != ID_SCORE) id];
			setSelection(kept, selected);
		}
		updateScreenLabel();
		syncAll();
		message(songScreen ? 'Song screen: the song list and the score box.' : 'Category screen: only the categories (no songs, no score box).');
	}

	function updateScreenLabel():Void
	{
		screenTxt.text = songScreen ? 'Previewing the SONG screen\n(TAB switches)' : 'Previewing the CATEGORY screen\n(TAB switches)';
	}

	// real drawn position and size
	function visW(s:FlxSprite):Float return s.frameWidth * Math.abs(s.scale.x);
	function visH(s:FlxSprite):Float return s.frameHeight * Math.abs(s.scale.y);
	function visX(s:FlxSprite):Float return s.x - s.offset.x + s.origin.x - Math.abs(s.scale.x) * s.origin.x;
	function visY(s:FlxSprite):Float return s.y - s.offset.y + s.origin.y - Math.abs(s.scale.y) * s.origin.y;

	function rectOf(s:FlxSprite):Array<Float>
		return [visX(s), visY(s), visW(s), visH(s)];

	function unionOf(rects:Array<Array<Float>>):Array<Float>
	{
		if(rects.length < 1) return null;
		var l:Float = Math.POSITIVE_INFINITY;
		var t:Float = Math.POSITIVE_INFINITY;
		var r:Float = Math.NEGATIVE_INFINITY;
		var b:Float = Math.NEGATIVE_INFINITY;
		for (q in rects)
		{
			l = Math.min(l, q[0]);
			t = Math.min(t, q[1]);
			r = Math.max(r, q[0] + q[2]);
			b = Math.max(b, q[1] + q[3]);
		}
		return [l, t, r - l, b - t];
	}

	function boundsOf(id:Int):Array<Float>
	{
		if((id == ID_SONGS || id == ID_SCORE) && !songScreen) return null;

		var rs:Array<Array<Float>> = [];
		if(id == ID_SONGS)
		{
			for (i in 0...songTexts.length)
			{
				rs.push(FreeplayCategoryItem.measureText(songTexts[i]));
				if(songIcons[i] != null) rs.push(rectOf(songIcons[i]));
			}
			return unionOf(rs);
		}
		if(id == ID_CATS)
		{
			rs.push([layout.catX, layout.catY, layout.catWidth, guideH]);
			for (it in catItems)
				if(it.shown) rs.push([it.x, it.y, it.w, it.h]);
			return unionOf(rs);
		}
		if(id == ID_SCORE) return rectOf(scoreBG);
		if(id == ID_BOTTOM) return rectOf(bottomBG);
		if(id >= ID_CUSTOM && id - ID_CUSTOM < previews.length && previews[id - ID_CUSTOM] != null) return rectOf(previews[id - ID_CUSTOM]);
		return null;
	}

	function worldX(sx:Float):Float
		return camMenu.scroll.x + camMenu.width / 2 + (sx - camMenu.width / 2) / camMenu.zoom;

	function worldY(sy:Float):Float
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

	function hit(id:Int, wx:Float, wy:Float):Bool
	{
		var b:Array<Float> = boundsOf(id);
		return b != null && wx >= b[0] && wx <= b[0] + b[2] && wy >= b[1] && wy <= b[1] + b[3];
	}

	function areaOf(id:Int):Float
	{
		var b:Array<Float> = boundsOf(id);
		return b == null ? 0 : b[2] * b[3];
	}

	function allObjectIds():Array<Int>
	{
		var ids:Array<Int> = [];
		for (i in 0...4)
			if(boundsOf(i) != null) ids.push(i);
		for (i in 0...layout.elements.length) ids.push(ID_CUSTOM + i);
		return ids;
	}

	function pickAt(wx:Float, wy:Float):Int
	{
		var ids:Array<Int> = [for (id in allObjectIds()) if(hit(id, wx, wy)) id];
		if(ids.length < 1) return -1;

		// smallest first so big stuff doesn't steal clicks
		ids.sort(function(a:Int, b:Int):Int
		{
			var d:Float = areaOf(a) - areaOf(b);
			if(d < 0) return -1;
			if(d > 0) return 1;
			return b - a;
		});

		var at:Int = ids.indexOf(selected);
		if(FlxG.keys.pressed.ALT && at >= 0) return ids[(at + 1) % ids.length];
		return ids[0];
	}

	function posOf(id:Int):Array<Float>
	{
		if(id == ID_SONGS) return [layout.songsX, layout.songsY];
		if(id == ID_CATS) return [layout.catX, layout.catY];
		if(id == ID_SCORE) return [layout.scoreRight, layout.scoreY];
		if(id == ID_BOTTOM) return [layout.bottomX, layout.bottomY];
		if(id >= ID_CUSTOM && id - ID_CUSTOM < layout.elements.length)
		{
			var e:FreeplayElement = layout.elements[id - ID_CUSTOM];
			return [e.x, e.y];
		}
		return [0, 0];
	}

	function shiftObject(id:Int, dx:Float, dy:Float):Void
	{
		if(id == ID_SONGS) { layout.songsX += dx; layout.songsY += dy; }
		else if(id == ID_CATS) { layout.catX += dx; layout.catY += dy; }
		else if(id == ID_SCORE) { layout.scoreRight += dx; layout.scoreY += dy; }
		else if(id == ID_BOTTOM) { layout.bottomX += dx; layout.bottomY += dy; }
		else if(id >= ID_CUSTOM && id - ID_CUSTOM < layout.elements.length)
		{
			var e:FreeplayElement = layout.elements[id - ID_CUSTOM];
			e.x += dx;
			e.y += dy;
		}
	}

	// move the whole selection
	function moveSelectedTo(nx:Float, ny:Float):Void
	{
		nx = Math.round(nx);
		ny = Math.round(ny);
		var cur:Array<Float> = posOf(selected);
		var dx:Float = nx - cur[0];
		var dy:Float = ny - cur[1];
		if(dx == 0 && dy == 0) return;

		var ids:Array<Int> = (multi.length > 1 && multi.contains(selected)) ? multi : [selected];
		for (id in ids) shiftObject(id, dx, dy);
	}

	function set_selected(v:Int):Int
	{
		selected = v;
		multi = (v == -1) ? [] : [v];
		return v;
	}

	function setSelection(ids:Array<Int>, primary:Int):Void
	{
		var p:Int = primary;
		if(ids.length < 1) p = -1;
		else if(!ids.contains(p)) p = ids[ids.length - 1];
		selected = p;
		multi = ids;
	}

	function multiBox(i:Int):FlxSprite
	{
		while(multiBoxes.length <= i)
		{
			var b:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF3DA5FF);
			b.alpha = 0.3;
			b.visible = false;
			multiBoxes.push(b);
			world.add(b);
		}
		return multiBoxes[i];
	}

	function updateSelectionVisuals():Void
	{
		var b:Array<Float> = selected != -1 ? boundsOf(selected) : null;
		if(b != null)
		{
			selBox.visible = true;
			selBox.scale.set(Math.max(1, b[2]), Math.max(1, b[3]));
			selBox.updateHitbox();
			selBox.setPosition(b[0], b[1]);
		}
		else selBox.visible = false;

		var shown:Int = 0;
		if(multi.length > 1)
		{
			for (id in multi)
			{
				var ob:Array<Float> = boundsOf(id);
				if(id == selected || ob == null) continue;
				var mb:FlxSprite = multiBox(shown);
				shown++;
				mb.visible = true;
				mb.scale.set(Math.max(1, ob[2]), Math.max(1, ob[3]));
				mb.updateHitbox();
				mb.setPosition(ob[0], ob[1]);
			}
		}
		for (i in shown...multiBoxes.length) multiBoxes[i].visible = false;

		for (i in 0...4)
		{
			var lb:Array<Float> = boundsOf(i);
			idLabels[i].visible = lb != null;
			if(lb != null) idLabels[i].setPosition(lb[0], lb[1] - 22);
		}

		if(boxing && boxMoved)
		{
			marquee.visible = true;
			marquee.scale.set(Math.max(1, Math.abs(boxEndX - boxStartX)), Math.max(1, Math.abs(boxEndY - boxStartY)));
			marquee.updateHitbox();
			marquee.setPosition(Math.min(boxStartX, boxEndX), Math.min(boxStartY, boxEndY));
		}
		else marquee.visible = false;
	}

	// shortcuts / clipboard / undo + redo

	// is a text field focused?
	@:privateAccess
	function isTyping():Bool
	{
		var inputs:Array<FlxUIInputText> = [bgInput, catNameInput, catImageInput, catCaptionInput, filterInput, tagInput, imageInput, textInput, colorInput];
		for (field in inputs)
			if(field != null && field.hasFocus) return true;

		var steppers:Array<FlxUINumericStepper> = [
			stepSpacing, stepColW, stepCapSize, stepSongsX, stepSongsY, stepCatX, stepCatY, stepScoreR, stepScoreY, stepBotX, stepBotY,
			stepCatScale, stepSize, stepElX, stepElY, stepScaleX, stepScaleY, stepAlpha
		];
		for (s in steppers)
		{
			if(s == null) continue;
			var tf:Dynamic = Reflect.getProperty(s, 'text_field'); //private, so use reflection
			if(tf != null && Std.isOfType(tf, FlxUIInputText))
			{
				var t:FlxUIInputText = cast tf;
				if(t.hasFocus) return true;
			}
		}
		return false;
	}

	// returns true if something changed
	function handleShortcuts():Bool
	{
		if(!FlxG.keys.pressed.CONTROL || dragging || boxing || isTyping()) return false;

		if(FlxG.keys.justPressed.S) { saveLayout(); return false; }
		if(FlxG.keys.justPressed.Z)
		{
			if(FlxG.keys.pressed.SHIFT) redo();
			else undo();
			return true;
		}
		if(FlxG.keys.justPressed.Y) { redo(); return true; }
		if(FlxG.keys.justPressed.C) { copySelection(); return false; }
		if(FlxG.keys.justPressed.V) { pasteSelection(); return true; }
		if(FlxG.keys.justPressed.A) { selectAll(); return true; }
		return false;
	}

	function selectAll():Void
	{
		var ids:Array<Int> = allObjectIds();
		setSelection(ids, selected);
		message('Selected ' + ids.length + ' object' + (ids.length == 1 ? '' : 's') + '.');
	}

	function tagTaken(tag:String):Bool
	{
		for (e in layout.elements)
			if(e.tag == tag) return true;
		return false;
	}

	function uniqueTag(base:String):String
	{
		var strip:EReg = ~/_copy\d*$/;
		var root:String = strip.replace(base, '');
		var tag:String = root + '_copy';
		var n:Int = 2;
		while(tagTaken(tag))
		{
			tag = root + '_copy' + n;
			n++;
		}
		return tag;
	}

	function copySelection():Void
	{
		var ids:Array<Int> = multi.copy();
		ids.sort(function(a:Int, b:Int) return a - b);

		var items:Array<FreeplayElement> = [];
		var skipped:Bool = false;
		for (id in ids)
		{
			if(id >= ID_CUSTOM && id - ID_CUSTOM < layout.elements.length) items.push(FreeplayLayout.copyElement(layout.elements[id - ID_CUSTOM]));
			else if(id >= 0) skipped = true;
		}

		if(items.length < 1)
		{
			message(skipped ? 'The built in parts of the menu can\'t be copied, only your own elements.' : 'Nothing selected to copy.');
			return;
		}
		clipboard = items;
		pasteCount = 0;
		message('Copied ' + items.length + ' element' + (items.length == 1 ? '' : 's') + (skipped ? ' (built in parts are skipped).' : '.'));
	}

	function pasteSelection():Void
	{
		if(clipboard.length < 1)
		{
			message('Nothing to paste: select your own elements and press CTRL+C first.');
			return;
		}

		pasteCount++;
		var off:Float = 30 * pasteCount;
		var ids:Array<Int> = [];
		for (c in clipboard)
		{
			var d:FreeplayElement = FreeplayLayout.copyElement(c);
			d.tag = uniqueTag(c.tag);
			d.x += off;
			d.y += off;
			layout.elements.push(d);
			ids.push(ID_CUSTOM + layout.elements.length - 1);
		}
		rebuildWorld();
		setSelection(ids, ids[ids.length - 1]);
		message('Pasted ' + ids.length + ' element' + (ids.length == 1 ? '' : 's') + '.');
	}

	// undo/redo saves the layout once it stops changing, so a drag is one step

	function captureState():String
		return Json.stringify(layout);

	function applyState(state:String):Void
	{
		layout = FreeplayLayout.normalize(Json.parse(state));
		if(curCat >= layout.categories.length) curCat = layout.categories.length - 1;
		if(curCat < 0) curCat = 0;
		songSel = 0;

		var kept:Array<Int> = [];
		for (id in multi)
			if(id < ID_CUSTOM || id - ID_CUSTOM < layout.elements.length) kept.push(id);
		setSelection(kept, selected);

		catSig = null;
		songSig = null;
		rebuildWorld();
	}

	function flushHistory():Void
	{
		if(committedState == null) return;
		var cur:String = captureState();
		if(cur != committedState) commitHistory(cur);
		changeTimer = 0;
		watchedState = cur;
	}

	function commitHistory(cur:String):Void
	{
		undoStack.push(committedState);
		if(undoStack.length > 200) undoStack.shift();
		redoStack = [];
		committedState = cur;
	}

	function undo():Void
	{
		flushHistory();
		if(undoStack.length < 1) { message('Nothing to undo.'); return; }

		redoStack.push(committedState);
		var prev:String = undoStack.pop();
		applyState(prev);
		committedState = prev;
		historyResync = true;
		message('Undo (' + undoStack.length + ' more)');
	}

	function redo():Void
	{
		flushHistory();
		if(redoStack.length < 1) { message('Nothing to redo.'); return; }

		undoStack.push(committedState);
		var next:String = redoStack.pop();
		applyState(next);
		committedState = next;
		historyResync = true;
		message('Redo (' + redoStack.length + ' more)');
	}

	function trackHistory(elapsed:Float):Void
	{
		var cur:String = captureState();
		currentState = cur;

		// new reference point
		if(historyResync || committedState == null)
		{
			historyResync = false;
			committedState = cur;
			watchedState = cur;
			changeTimer = 0;
			return;
		}

		if(dragging || boxing)
		{
			watchedState = cur;
			changeTimer = 0.4;
			return;
		}

		if(cur != watchedState)
		{
			watchedState = cur;
			changeTimer = 0.4;
			return;
		}

		if(changeTimer > 0)
		{
			changeTimer -= elapsed;
			if(changeTimer <= 0 && cur != committedState) commitHistory(cur);
		}
	}

	// save / load

	function saveLayout():Void
	{
		pollWidgets();
		try
		{
			var path:String = FreeplayLayout.save(layout);
			savedState = captureState();
			message('Saved ' + path);
		}
		catch(e:Dynamic)
		{
			message('Save failed: ' + Std.string(e));
		}
	}

	function afterLayoutReplaced():Void
	{
		curCat = 0;
		songSel = 0;
		selected = -1;
		catSig = null;
		songSig = null;
		bgKey = null;
		rebuildWorld();
		syncAll();
	}

	function reloadLayout():Void
	{
		var l:FreeplayLayoutFile = FreeplayLayout.load();
		if(l == null) { message('There is no saved layout to reload.'); return; }
		layout = l;
		afterLayoutReplaced();
		message('Reloaded the saved layout.');
	}

	function resetLayout():Void
	{
		layout = FreeplayLayout.defaults();
		afterLayoutReplaced();
		message('Back to the normal Freeplay menu (not saved until you press Save).');
	}

	function message(text:String):Void
	{
		msgTxt.text = text;
		msgTimer = 8;
	}

	function leave():Void
	{
		MusicBeatState.switchState(new MasterEditorMenu());
		FlxG.sound.playMusic(Paths.music('freakyMenu'));
		FlxG.mouse.visible = false;
	}

	// update

	override function update(elapsed:Float)
	{
		// camUI doesn't zoom so this is the real cursor
		var mousePt:FlxPoint = FlxG.mouse.getScreenPosition(camUI);
		var mx:Float = mousePt.x;
		var my:Float = mousePt.y;
		mousePt.put();

		var overCanvas:Bool = mx < UI_box.x - 5;
		var edited:Bool = false;
		var typing:Bool = isTyping();

		if(handleShortcuts()) edited = true;
		if(escTimer > 0) escTimer -= elapsed;

		if(FlxG.keys.justPressed.ESCAPE)
		{
			if(currentState != null && currentState != savedState && escTimer <= 0)
			{
				message('Unsaved changes! Press ESC again to leave without saving (CTRL+S saves).');
				escTimer = 3;
			}
			else
			{
				leave();
				return;
			}
		}

		if(!typing)
		{
			if(FlxG.keys.justPressed.HOME) resetView();
			if(FlxG.keys.justPressed.TAB) { toggleScreen(); edited = true; }

			if(FlxG.keys.justPressed.PAGEUP) { selectCategory(-1); edited = true; }
			if(FlxG.keys.justPressed.PAGEDOWN) { selectCategory(1); edited = true; }

			if(FlxG.keys.justPressed.DELETE && !FlxG.keys.pressed.CONTROL)
			{
				removeSelected();
				edited = true;
			}
		}

		if(overCanvas)
		{
			if(FlxG.mouse.wheel != 0)
			{
				var bx:Float = worldX(mx);
				var by:Float = worldY(my);
				camMenu.zoom = FlxMath.bound(camMenu.zoom * Math.pow(1.1, FlxG.mouse.wheel), 0.1, 3);
				setScrollSoWorldAt(bx, by, mx, my);
				if(panning)
				{
					panAnchorX = bx;
					panAnchorY = by;
				}
			}

			if(FlxG.mouse.justPressedRight)
			{
				panning = true;
				panAnchorX = worldX(mx);
				panAnchorY = worldY(my);
			}
		}

		if(panning)
		{
			if(FlxG.mouse.pressedRight) setScrollSoWorldAt(panAnchorX, panAnchorY, mx, my);
			else panning = false;
		}

		if(overCanvas && FlxG.mouse.justPressed)
		{
			pressX = mx;
			pressY = my;
			dragMoved = false;
			dragCollapse = false;

			if(FlxG.keys.pressed.CONTROL)
			{
				// CTRL + drag select box
				boxing = true;
				boxMoved = false;
				boxStartX = boxEndX = worldX(mx);
				boxStartY = boxEndY = worldY(my);
				boxAdd = FlxG.keys.pressed.SHIFT;
				boxPrev = multi.copy();
				boxBase = boxAdd ? multi.copy() : [];
			}
			else
			{
				var wx:Float = worldX(mx);
				var wy:Float = worldY(my);
				var keep:Array<Int> = multi.copy();

				// keep the group for dragging
				var picked:Int = -1;
				if(keep.length > 1 && !FlxG.keys.pressed.ALT)
				{
					var best:Float = Math.POSITIVE_INFINITY;
					for (id in keep)
					{
						if(hit(id, wx, wy) && areaOf(id) < best)
						{
							best = areaOf(id);
							picked = id;
						}
					}
				}
				if(picked != -1)
				{
					setSelection(keep, picked);
					dragCollapse = true;
				}
				else selected = pickAt(wx, wy);

				if(selected != -1)
				{
					var p:Array<Float> = posOf(selected);
					dragging = true;
					dragOffX = wx - p[0];
					dragOffY = wy - p[1];
				}
				edited = true;
			}
		}

		if(FlxG.mouse.justReleased)
		{
			if(boxing)
			{
				if(!boxMoved)
				{
					var id:Int = pickAt(boxStartX, boxStartY);
					var ids:Array<Int> = boxPrev.copy();
					if(id != -1)
					{
						if(ids.contains(id)) ids.remove(id);
						else ids.push(id);
					}
					else if(!boxAdd) ids = [];
					setSelection(ids, (id != -1 && ids.contains(id)) ? id : -1);
					edited = true;
				}
				boxing = false;
			}
			// click without drag selects just that one
			if(dragging && dragCollapse && !dragMoved)
			{
				setSelection([selected], selected);
				edited = true;
			}
			dragging = false;
			dragCollapse = false;
		}

		if(boxing && FlxG.mouse.pressed)
		{
			boxEndX = worldX(mx);
			boxEndY = worldY(my);
			if(!boxMoved && (Math.abs(mx - pressX) > 4 || Math.abs(my - pressY) > 4)) boxMoved = true;
			if(boxMoved)
			{
				var rx:Float = Math.min(boxStartX, boxEndX);
				var ry:Float = Math.min(boxStartY, boxEndY);
				var rr:Float = Math.max(boxStartX, boxEndX);
				var rb:Float = Math.max(boxStartY, boxEndY);
				var inside:Array<Int> = boxBase.copy();
				for (id in allObjectIds())
				{
					var b:Array<Float> = boundsOf(id);
					if(b == null || inside.contains(id)) continue;
					if(b[0] >= rx && b[1] >= ry && b[0] + b[2] <= rr && b[1] + b[3] <= rb) inside.push(id);
				}
				setSelection(inside, selected);
				edited = true;
			}
		}

		if(dragging && FlxG.mouse.pressed && (Math.abs(mx - pressX) > 3 || Math.abs(my - pressY) > 3)) dragMoved = true;

		if(dragging && FlxG.mouse.pressed && selected != -1)
		{
			moveSelectedTo(worldX(mx) - dragOffX, worldY(my) - dragOffY);
			edited = true;
		}

		if(overCanvas && selected != -1 && !typing)
		{
			var step:Float = FlxG.keys.pressed.SHIFT ? 10 : 1;
			var p:Array<Float> = posOf(selected);
			var nx:Float = p[0];
			var ny:Float = p[1];
			if(FlxG.keys.justPressed.LEFT) nx -= step;
			if(FlxG.keys.justPressed.RIGHT) nx += step;
			if(FlxG.keys.justPressed.UP) ny -= step;
			if(FlxG.keys.justPressed.DOWN) ny += step;
			if(nx != p[0] || ny != p[1])
			{
				moveSelectedTo(nx, ny);
				edited = true;
			}
		}

		if(edited) syncAll();
		else pollWidgets();

		trackHistory(elapsed);
		refreshPreviews();
		updateSelectionVisuals();

		if(msgTimer > 0)
		{
			msgTimer -= elapsed;
			if(msgTimer <= 0) msgTxt.text = '';
		}

		super.update(elapsed);
	}
}
