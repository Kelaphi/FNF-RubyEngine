package states.editors;

import flixel.FlxCamera;
import flixel.FlxBasic;
import flixel.group.FlxGroup;
import flixel.group.FlxSpriteGroup;
import flixel.addons.ui.FlxUI;
import flixel.addons.ui.FlxUICheckBox;
import flixel.addons.ui.FlxUIInputText;
import flixel.addons.ui.FlxUINumericStepper;
import flixel.addons.ui.FlxUITabMenu;
import flixel.ui.FlxButton;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import haxe.Json;

import objects.Character;
import backend.StageData;

typedef EditorStageSprite = {
	var tag:String;
	var image:String;
	var x:Float;
	var y:Float;
	var scaleX:Float;
	var scaleY:Float;
	var scrollX:Float;
	var scrollY:Float;
	var alpha:Float;
	var antialiasing:Bool;
	var flipX:Bool;
	var front:Bool;
	@:optional var animated:Null<Bool>; // shows the first frame
	@:optional var boxW:Null<Int>; // makeGraphic box
	@:optional var boxH:Null<Int>;
	@:optional var boxColor:Null<Int>;
}

/**
 * Stage Editor
 *
 * Drag stuff around (arrows = 1px, SHIFT = 10px)
 * Wheel = zoom, right drag = pan, ESC = back
 * CTRL+drag = select box (+SHIFT adds), CTRL+click = toggle, CTRL+A = all
 * CTRL+C/V = copy/paste, CTRL+Z = undo, CTRL+Y or CTRL+SHIFT+Z = redo
 *
 * "Export" writes <stage>.json and <stage>.lua to the stages folder
**/
class StageEditorState extends MusicBeatState
{
	var camStage:FlxCamera;
	var camUI:FlxCamera;

	// data
	var stageName:String = 'myStage';
	var file:StageFile;
	var sprites:Array<EditorStageSprite> = [];

	// preview
	var world:FlxGroup;
	var previews:Array<FlxSprite> = [];
	var previewImages:Array<String> = [];
	var charBoxes:Array<FlxSprite> = []; // grey boxes until the characters load
	var charLabels:Array<FlxText> = [];
	var charNames:Array<String> = ['bf', 'gf', 'dad'];
	var loadedCharNames:Array<String> = [null, null, null];
	var charInputs:Array<FlxUIInputText> = [];
	var frameLines:Array<FlxSprite> = [];
	var frameLabel:FlxText;
	var selBox:FlxSprite;

	// -1 = nothing, 0 = bf, 1 = gf, 2 = dad, 10+n = sprites
	// setting `selected` only picks ONE thing, use setSelection() for more than that
	var selected(default, set):Int = -1;
	var multi:Array<Int> = []; // `selected` is the main one

	// mouse press / selection box (CTRL + drag)
	var pressX:Float = 0;
	var pressY:Float = 0;
	var dragMoved:Bool = false;
	var dragCollapse:Bool = false; // click without dragging = just that one
	var boxing:Bool = false;
	var boxMoved:Bool = false;
	var boxAdd:Bool = false;
	var boxStartX:Float = 0;
	var boxStartY:Float = 0;
	var boxEndX:Float = 0;
	var boxEndY:Float = 0;
	var boxPrev:Array<Int> = [];
	var boxBase:Array<Int> = [];
	var marquee:FlxSprite;
	var multiBoxes:Array<FlxSprite> = [];

	// history is just json snapshots, lazy but it works
	var clipboard:Array<EditorStageSprite> = [];
	var pasteCount:Int = 0;
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];
	var committedState:String = null;
	var watchedState:String = null;
	var changeTimer:Float = 0;
	var historyResync:Bool = true;
	var dragging:Bool = false;
	var dragOffX:Float = 0;
	var dragOffY:Float = 0;
	var lastMouseX:Float = 0;
	var lastMouseY:Float = 0;

	// ui
	var UI_box:FlxUITabMenu;
	var msgTxt:FlxText;
	var infoTxt:FlxText;
	var msgTimer:Float = 0;

	var nameInput:FlxUIInputText;
	var stepZoom:FlxUINumericStepper;
	var stepCamSpeed:FlxUINumericStepper;
	var checkPixel:FlxUICheckBox;
	var checkHideGF:FlxUICheckBox;
	var uiInput:FlxUIInputText;

	var stepBfX:FlxUINumericStepper;
	var stepBfY:FlxUINumericStepper;
	var stepGfX:FlxUINumericStepper;
	var stepGfY:FlxUINumericStepper;
	var stepDadX:FlxUINumericStepper;
	var stepDadY:FlxUINumericStepper;
	var stepCamBfX:FlxUINumericStepper;
	var stepCamBfY:FlxUINumericStepper;
	var stepCamGfX:FlxUINumericStepper;
	var stepCamGfY:FlxUINumericStepper;
	var stepCamDadX:FlxUINumericStepper;
	var stepCamDadY:FlxUINumericStepper;

	var sprInfo:FlxText;
	var tagInput:FlxUIInputText;
	var imageInput:FlxUIInputText;
	var stepSprX:FlxUINumericStepper;
	var stepSprY:FlxUINumericStepper;
	var stepScaleX:FlxUINumericStepper;
	var stepScaleY:FlxUINumericStepper;
	var stepScrollX:FlxUINumericStepper;
	var stepScrollY:FlxUINumericStepper;
	var stepAlpha:FlxUINumericStepper;
	var checkAA:FlxUICheckBox;
	var checkFlip:FlxUICheckBox;
	var checkFront:FlxUICheckBox;

	var syncing:Bool = false;

	override function create()
	{
		FlxG.mouse.visible = true;
		persistentUpdate = true;

		file = StageData.dummy();

		camStage = initPsychCamera(); // must be first or it fucking destroys camUI
		camStage.bgColor = 0xFF2A2A2E;
		camStage.zoom = 0.5;
		camStage.scroll.set(640 - FlxG.width / 2, 360 - FlxG.height / 2);

		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.add(camUI, false);

		world = new FlxGroup();
		add(world);

		selBox = new FlxSprite().makeGraphic(1, 1, 0xFFFFE23D);
		selBox.alpha = 0.25;
		marquee = new FlxSprite().makeGraphic(1, 1, 0xFF3DA5FF);
		marquee.alpha = 0.25;
		marquee.visible = false;
		selBox.visible = false;

		var names:Array<String> = ['BOYFRIEND', 'GIRLFRIEND', 'OPPONENT'];
		var colors:Array<Int> = [0xFF3DA5FF, 0xFFE0508A, 0xFFB06BFF];
		for (i in 0...3)
		{
			var box:FlxSprite = new FlxSprite().makeGraphic(250, 400, colors[i]);
			box.alpha = 0.6;
			charBoxes.push(box);
			var label:FlxText = new FlxText(0, 0, 250, names[i], 28);
			label.setFormat(Paths.font("vcr.ttf"), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			charLabels.push(label);
		}

		for (i in 0...4)
		{
			var line:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFFFFFFFF);
			line.alpha = 0.5;
			frameLines.push(line);
		}
		frameLabel = new FlxText(0, 0, 0, 'camera view (approx.)', 24);
		frameLabel.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, LEFT);
		frameLabel.alpha = 0.6;

		// origin cross
		var originH:FlxSprite = new FlxSprite(-40, -1).makeGraphic(80, 2, 0xFFFF5555);
		var originV:FlxSprite = new FlxSprite(-1, -40).makeGraphic(2, 80, 0xFFFF5555);
		add(originH);
		add(originV);

		addEditorBox();

		infoTxt = new FlxText(10, FlxG.height - 82, FlxG.width - 350, 'Drag = move   CTRL+drag = selection box (+SHIFT = add)   CTRL+click = toggle   CTRL+A = select all   CTRL+C / CTRL+V = copy / paste sprites   CTRL+Z = undo   CTRL+SHIFT+Z = redo   ALT+click = cycle overlapping objects   Arrows = 1px (SHIFT 10px)   Wheel = zoom   Right mouse drag = pan   ESC = back', 14);
		infoTxt.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		infoTxt.cameras = [camUI];
		add(infoTxt);

		msgTxt = new FlxText(10, FlxG.height - 28, FlxG.width - 350, '', 16);
		msgTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		msgTxt.cameras = [camUI];
		add(msgTxt);

		for (slot in 0...3) loadCharacter(slot, charNames[slot]);

		rebuildWorld();
		syncAll();

		super.create();
	}

	// ui

	function addEditorBox():Void
	{
		var tabs = [
			{name: 'Stage', label: 'Stage'},
			{name: 'Characters', label: 'Characters'},
			{name: 'Sprites', label: 'Sprites'}
		];
		UI_box = new FlxUITabMenu(null, tabs, true);
		UI_box.resize(330, 520);
		UI_box.x = FlxG.width - UI_box.width - 10;
		UI_box.y = 10;
		UI_box.scrollFactor.set();
		add(UI_box);

		addStageTab();
		addCharactersTab();
		addSpritesTab();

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

	function addStageTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Stage';

		nameInput = new FlxUIInputText(10, 25, 150, stageName, 8);
		var loadBtn:FlxButton = new FlxButton(170, 22, 'Load', function() loadStage(nameInput.text.trim()));
		var exportBtn:FlxButton = new FlxButton(10, 55, 'Export JSON + Lua', exportStage);

		stepZoom = stepper(10, 120, 0.05, 0.1, 5, 2);
		stepCamSpeed = stepper(120, 120, 0.1, 0.1, 10, 2);

		checkPixel = new FlxUICheckBox(10, 160, null, null, 'Pixel stage', 100);
		checkPixel.callback = function() { if(!syncing) file.isPixelStage = checkPixel.checked; };
		checkHideGF = new FlxUICheckBox(10, 185, null, null, 'Hide girlfriend', 100);
		checkHideGF.callback = function() { if(!syncing) file.hide_girlfriend = checkHideGF.checked; };

		uiInput = new FlxUIInputText(10, 230, 150, 'normal', 8);

		var hint:FlxText = new FlxText(10, 275, 300, 'Export saves <name>.json and <name>.lua to the\nstages folder of the loaded mod (mods/<mod>/stages),\nor mods/stages when no mod is loaded.\n\nThe sprites of the Sprites tab become makeLuaSprite\ncalls in the .lua file.');

		tab.add(new FlxText(10, 10, 0, 'Stage name:'));
		tab.add(nameInput);
		tab.add(loadBtn);
		tab.add(exportBtn);
		label(tab, stepZoom, 'Default zoom:');
		label(tab, stepCamSpeed, 'Camera speed:');
		tab.add(stepZoom);
		tab.add(stepCamSpeed);
		tab.add(checkPixel);
		tab.add(checkHideGF);
		tab.add(new FlxText(10, 215, 0, 'Stage UI (normal / pixel / custom):'));
		tab.add(uiInput);
		tab.add(hint);

		UI_box.addGroup(tab);
	}

	function addCharactersTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Characters';

		stepBfX = stepper(10, 30, 10, -999999, 999999);
		stepBfY = stepper(100, 30, 10, -999999, 999999);
		stepGfX = stepper(10, 80, 10, -999999, 999999);
		stepGfY = stepper(100, 80, 10, -999999, 999999);
		stepDadX = stepper(10, 130, 10, -999999, 999999);
		stepDadY = stepper(100, 130, 10, -999999, 999999);

		stepCamBfX = stepper(10, 200, 10, -999999, 999999);
		stepCamBfY = stepper(100, 200, 10, -999999, 999999);
		stepCamGfX = stepper(10, 250, 10, -999999, 999999);
		stepCamGfY = stepper(100, 250, 10, -999999, 999999);
		stepCamDadX = stepper(10, 300, 10, -999999, 999999);
		stepCamDadY = stepper(100, 300, 10, -999999, 999999);

		label(tab, stepBfX, 'Boyfriend X / Y:');
		label(tab, stepGfX, 'Girlfriend X / Y:');
		label(tab, stepDadX, 'Opponent X / Y:');

		// type a character name and press ENTER
		var inputY:Array<Float> = [stepBfX.y, stepGfX.y, stepDadX.y];
		for (i in 0...3)
		{
			var slot:Int = i;
			var input:FlxUIInputText = new FlxUIInputText(190, inputY[i], 110, charNames[i], 8);
			input.callback = function(text:String, action:String)
			{
				if(action == 'enter' && !syncing)
				{
					if(loadCharacter(slot, text.trim())) rebuildWorld();
				}
			};
			charInputs.push(input);
			tab.add(new FlxText(190, inputY[i] - 15, 0, 'Preview character (ENTER):'));
			tab.add(input);
		}
		tab.add(new FlxText(10, 340, 300, 'Previews only, so you can place them. The game uses\nthe song\'s characters; the names are just remembered\nin the stage json for this editor.'));
		label(tab, stepCamBfX, 'Camera offset - Boyfriend X / Y:');
		label(tab, stepCamGfX, 'Camera offset - Girlfriend X / Y:');
		label(tab, stepCamDadX, 'Camera offset - Opponent X / Y:');
		for (s in [stepBfX, stepBfY, stepGfX, stepGfY, stepDadX, stepDadY, stepCamBfX, stepCamBfY, stepCamGfX, stepCamGfY, stepCamDadX, stepCamDadY])
			tab.add(s);

		UI_box.addGroup(tab);
	}

	function addSpritesTab():Void
	{
		var tab:FlxUI = new FlxUI(null, UI_box);
		tab.name = 'Sprites';

		var addBtn:FlxButton = new FlxButton(10, 10, 'Add sprite', addSprite);
		var removeBtn:FlxButton = new FlxButton(100, 10, 'Remove', removeSprite);
		var prevBtn:FlxButton = new FlxButton(190, 10, '< Prev', function() selectSprite(-1));
		var nextBtn:FlxButton = new FlxButton(190, 35, 'Next >', function() selectSprite(1));

		sprInfo = new FlxText(10, 40, 170, 'No sprite selected');

		tagInput = new FlxUIInputText(10, 85, 140, '', 8);
		imageInput = new FlxUIInputText(10, 125, 220, '', 8);

		stepSprX = stepper(10, 165, 10, -999999, 999999);
		stepSprY = stepper(100, 165, 10, -999999, 999999);
		stepScaleX = stepper(10, 205, 0.1, 0.01, 1000, 2);
		stepScaleY = stepper(100, 205, 0.1, 0.01, 1000, 2);
		stepScrollX = stepper(10, 245, 0.1, 0, 5, 2);
		stepScrollY = stepper(100, 245, 0.1, 0, 5, 2);
		stepAlpha = stepper(10, 285, 0.1, 0, 1, 2);

		checkAA = new FlxUICheckBox(10, 315, null, null, 'Antialiasing', 100);
		checkFlip = new FlxUICheckBox(10, 340, null, null, 'Flip X', 100);
		checkFront = new FlxUICheckBox(10, 365, null, null, 'In front of characters', 150);

		var hint:FlxText = new FlxText(10, 395, 300, 'Images are looked up like the game does:\nimages/<name>.png (mod folder first, then assets/shared).\nA grey box is shown when the image is missing.');

		tab.add(addBtn);
		tab.add(removeBtn);
		tab.add(prevBtn);
		tab.add(nextBtn);
		tab.add(sprInfo);
		tab.add(new FlxText(10, 70, 0, 'Tag:'));
		tab.add(new FlxText(10, 110, 0, 'Image (images/<name>.png):'));
		label(tab, stepSprX, 'X / Y:');
		label(tab, stepScaleX, 'Scale X / Y:');
		label(tab, stepScrollX, 'Scroll factor X / Y:');
		label(tab, stepAlpha, 'Alpha:');
		for (s in [stepSprX, stepSprY, stepScaleX, stepScaleY, stepScrollX, stepScrollY, stepAlpha])
			tab.add(s);
		tab.add(checkAA);
		tab.add(checkFlip);
		tab.add(checkFront);
		tab.add(hint);
		tab.add(tagInput);
		tab.add(imageInput);

		UI_box.addGroup(tab);
	}

	// data <-> ui

	function curSprite():EditorStageSprite
	{
		if(selected >= 10 && selected - 10 < sprites.length) return sprites[selected - 10];
		return null;
	}

	// data -> widgets
	function syncAll():Void
	{
		syncing = true;
		nameInput.text = stageName;
		stepZoom.value = file.defaultZoom;
		stepCamSpeed.value = file.camera_speed == null ? 1 : file.camera_speed;
		checkPixel.checked = file.isPixelStage;
		checkHideGF.checked = file.hide_girlfriend;
		uiInput.text = file.stageUI == null ? 'normal' : file.stageUI;

		stepBfX.value = file.boyfriend[0];
		stepBfY.value = file.boyfriend[1];
		stepGfX.value = file.girlfriend[0];
		stepGfY.value = file.girlfriend[1];
		stepDadX.value = file.opponent[0];
		stepDadY.value = file.opponent[1];
		stepCamBfX.value = file.camera_boyfriend[0];
		stepCamBfY.value = file.camera_boyfriend[1];
		stepCamGfX.value = file.camera_girlfriend[0];
		stepCamGfY.value = file.camera_girlfriend[1];
		stepCamDadX.value = file.camera_opponent[0];
		stepCamDadY.value = file.camera_opponent[1];

		syncSpriteWidgets();
		syncing = false;
	}

	function syncSpriteWidgets():Void
	{
		var was:Bool = syncing;
		syncing = true;
		var d:EditorStageSprite = curSprite();
		if(d == null)
		{
			sprInfo.text = 'No sprite selected\n(' + sprites.length + ' in stage)';
		}
		else
		{
			sprInfo.text = 'Sprite ' + (selected - 10 + 1) + ' / ' + sprites.length;
			tagInput.text = d.tag;
			imageInput.text = d.image;
			stepSprX.value = d.x;
			stepSprY.value = d.y;
			stepScaleX.value = d.scaleX;
			stepScaleY.value = d.scaleY;
			stepScrollX.value = d.scrollX;
			stepScrollY.value = d.scrollY;
			stepAlpha.value = d.alpha;
			checkAA.checked = d.antialiasing;
			checkFlip.checked = d.flipX;
			checkFront.checked = d.front;
		}
		syncing = was;
	}

	// widgets -> data (runs every frame while nothing is being dragged)
	function pollWidgets():Void
	{
		file.defaultZoom = stepZoom.value;
		file.camera_speed = stepCamSpeed.value;
		file.stageUI = uiInput.text.trim().length > 0 ? uiInput.text.trim() : 'normal';
		stageName = nameInput.text.trim();

		file.boyfriend = [stepBfX.value, stepBfY.value];
		file.girlfriend = [stepGfX.value, stepGfY.value];
		file.opponent = [stepDadX.value, stepDadY.value];
		file.camera_boyfriend = [stepCamBfX.value, stepCamBfY.value];
		file.camera_girlfriend = [stepCamGfX.value, stepCamGfY.value];
		file.camera_opponent = [stepCamDadX.value, stepCamDadY.value];

		var d:EditorStageSprite = curSprite();
		if(d != null)
		{
			d.tag = tagInput.text.trim();
			d.image = imageInput.text.trim();
			d.x = stepSprX.value;
			d.y = stepSprY.value;
			d.scaleX = stepScaleX.value;
			d.scaleY = stepScaleY.value;
			d.scrollX = stepScrollX.value;
			d.scrollY = stepScrollY.value;
			d.alpha = stepAlpha.value;
			d.antialiasing = checkAA.checked;
			d.flipX = checkFlip.checked;
			if(d.front != checkFront.checked)
			{
				d.front = checkFront.checked;
				rebuildWorld();
			}
		}
	}

	// sprites

	function addSprite():Void
	{
		var n:Int = sprites.length + 1;
		sprites.push({
			tag: 'sprite' + n, image: 'stageback', x: 0, y: 0, scaleX: 1, scaleY: 1,
			scrollX: 1, scrollY: 1, alpha: 1, antialiasing: true, flipX: false, front: false
		});
		selected = 10 + sprites.length - 1;
		rebuildWorld();
		syncSpriteWidgets();
	}

	function removeSprite():Void
	{
		var doomed:Array<EditorStageSprite> = [];
		for (id in multi)
			if(id >= 10 && id - 10 < sprites.length) doomed.push(sprites[id - 10]);
		if(doomed.length < 1) return;
		for (d in doomed) sprites.remove(d);
		selected = -1;
		rebuildWorld();
		syncSpriteWidgets();
	}

	function selectSprite(dir:Int):Void
	{
		if(sprites.length < 1) return;
		var idx:Int = (selected >= 10) ? selected - 10 + dir : (dir > 0 ? 0 : sprites.length - 1);
		if(idx < 0) idx = sprites.length - 1;
		if(idx >= sprites.length) idx = 0;
		selected = 10 + idx;
		syncSpriteWidgets();
	}

	// returns true if it worked, call rebuildWorld() after
	function loadCharacter(slot:Int, name:String):Bool
	{
		if(name == null || name.length < 1) return false;

		var newChar:Character = null;
		try
		{
			newChar = new Character(0, 0, name, slot == 0);
			newChar.debugMode = true; // just idle
		}
		catch(e:Dynamic)
		{
			message('Could not load character "' + name + '": ' + Std.string(e));
			return false;
		}

		var old:FlxSprite = charBoxes[slot];
		if(old != null)
		{
			world.remove(old, true);
			old.destroy();
		}
		charBoxes[slot] = newChar;
		charNames[slot] = name;
		loadedCharNames[slot] = name;
		if(charInputs.length > slot) charInputs[slot].text = name;
		return true;
	}

	// real drawn rect, scaled sprites grow from their center so x - offset.x is wrong as hell
	function visW(s:FlxSprite):Float return s.frameWidth * Math.abs(s.scale.x);
	function visH(s:FlxSprite):Float return s.frameHeight * Math.abs(s.scale.y);
	function visX(s:FlxSprite):Float return s.x - s.offset.x + s.origin.x - Math.abs(s.scale.x) * s.origin.x;
	function visY(s:FlxSprite):Float return s.y - s.offset.y + s.origin.y - Math.abs(s.scale.y) * s.origin.y;

	function rebuildWorld():Void
	{
		world.clear();
		previews = [];
		previewImages = [];
		for (i in 0...sprites.length)
		{
			previews.push(null);
			previewImages.push(null);
		}

		for (i in 0...sprites.length)
			if(!sprites[i].front) { previews[i] = new FlxSprite(); world.add(previews[i]); }

		world.add(charBoxes[1]);
		world.add(charBoxes[2]);
		world.add(charBoxes[0]);
		for (i in 0...3) world.add(charLabels[i]);

		for (i in 0...sprites.length)
			if(sprites[i].front) { previews[i] = new FlxSprite(); world.add(previews[i]); }

		for (l in frameLines) world.add(l);
		world.add(frameLabel);
		for (b in multiBoxes) world.add(b);
		world.add(marquee);
		world.add(selBox);
	}

	// base game images are in week folders, so check every single one
	function findGraphic(key:String):FlxGraphic
	{
		var g:FlxGraphic = Paths.image(key);
		if(g != null) return g;

		var oldLevel:String = Paths.currentLevel;
		for (n in 1...8)
		{
			Paths.currentLevel = 'week' + n;
			g = Paths.image(key);
			if(g != null) break;
		}
		Paths.currentLevel = oldLevel;
		return g;
	}

	function tryFrames(key:String):FlxAtlasFrames
	{
		try { return Paths.getSparrowAtlas(key); }
		catch(e:Dynamic) { return null; }
	}

	function findFrames(key:String):FlxAtlasFrames
	{
		var frames:FlxAtlasFrames = tryFrames(key);
		if(frames != null) return frames;

		var oldLevel:String = Paths.currentLevel;
		for (n in 1...8)
		{
			Paths.currentLevel = 'week' + n;
			frames = tryFrames(key);
			if(frames != null) break;
		}
		Paths.currentLevel = oldLevel;
		return frames;
	}

	function previewKey(d:EditorStageSprite):String
	{
		var key:String = d.image + '|' + (d.animated == true ? 'a' : 's');
		if(d.boxW != null) key += '|' + d.boxW + 'x' + d.boxH + ':' + d.boxColor;
		return key;
	}

	function applyPreview(i:Int):Void
	{
		var d:EditorStageSprite = sprites[i];
		var s:FlxSprite = previews[i];
		if(s == null) return;

		var key:String = previewKey(d);
		if(previewImages[i] != key)
		{
			previewImages[i] = key;
			var ok:Bool = false;
			if(d.image != null && d.image.length > 0)
			{
				if(d.animated == true)
				{
					var frames:FlxAtlasFrames = findFrames(d.image);
					if(frames != null) { s.frames = frames; ok = true; }
				}
				if(!ok)
				{
					var graphic:FlxGraphic = findGraphic(d.image);
					if(graphic != null) { s.loadGraphic(graphic); ok = true; }
				}
			}
			else if(d.boxW != null && d.boxW > 0)
			{
				var bw:Int = d.boxW;
				var bh:Int = (d.boxH != null && d.boxH > 0) ? d.boxH : bw;
				var bc:Int = d.boxColor != null ? d.boxColor : 0xFFFFFFFF;
				s.makeGraphic(bw, bh, bc);
				ok = true;
			}
			if(!ok) s.makeGraphic(200, 200, 0xFF777777);
		}

		s.scale.set(d.scaleX, d.scaleY);
		s.updateHitbox();
		s.setPosition(d.x, d.y);
		s.alpha = d.alpha;
		s.flipX = d.flipX;
		s.antialiasing = d.antialiasing && ClientPrefs.data.antialiasing;
	}

	function applyAllPreviews():Void
	{
		for (i in 0...sprites.length) applyPreview(i);

		var pos:Array<Array<Dynamic>> = [file.boyfriend, file.girlfriend, file.opponent];
		for (i in 0...3)
		{
			var charOffX:Float = 0;
			var charOffY:Float = 0;
			if(Std.isOfType(charBoxes[i], Character))
			{
				var shown:Character = cast charBoxes[i];
				charOffX = shown.positionArray[0];
				charOffY = shown.positionArray[1];
			}
			charBoxes[i].setPosition(pos[i][0] + charOffX, pos[i][1] + charOffY);
			charLabels[i].setPosition(visX(charBoxes[i]), visY(charBoxes[i]) - 34);
		}
		charBoxes[1].visible = charLabels[1].visible = !file.hide_girlfriend;

		// approximate camera view
		var cx:Float = (file.opponent[0] + file.boyfriend[0]) / 2 + 125;
		var cy:Float = (file.opponent[1] + file.boyfriend[1]) / 2 + 200;
		var w:Float = FlxG.width / Math.max(0.05, file.defaultZoom);
		var h:Float = FlxG.height / Math.max(0.05, file.defaultZoom);
		var t:Float = 3 / camStage.zoom;
		frameLines[0].scale.set(w, t); frameLines[0].updateHitbox(); frameLines[0].setPosition(cx - w / 2, cy - h / 2);
		frameLines[1].scale.set(w, t); frameLines[1].updateHitbox(); frameLines[1].setPosition(cx - w / 2, cy + h / 2 - t);
		frameLines[2].scale.set(t, h); frameLines[2].updateHitbox(); frameLines[2].setPosition(cx - w / 2, cy - h / 2);
		frameLines[3].scale.set(t, h); frameLines[3].updateHitbox(); frameLines[3].setPosition(cx + w / 2 - t, cy - h / 2);
		frameLabel.setPosition(cx - w / 2 + 10, cy - h / 2 + 10);
	}

	// selection / dragging

	function worldX(sx:Float):Float
		return camStage.scroll.x + camStage.width / 2 + (sx - camStage.width / 2) / camStage.zoom;

	function worldY(sy:Float):Float
		return camStage.scroll.y + camStage.height / 2 + (sy - camStage.height / 2) / camStage.zoom;

	var panning:Bool = false;
	var panAnchorX:Float = 0;
	var panAnchorY:Float = 0;

	// puts world (wx, wy) at screen (sx, sy)
	function setScrollSoWorldAt(wx:Float, wy:Float, sx:Float, sy:Float):Void
	{
		camStage.scroll.x = wx - camStage.width / 2 - (sx - camStage.width / 2) / camStage.zoom;
		camStage.scroll.y = wy - camStage.height / 2 - (sy - camStage.height / 2) / camStage.zoom;
	}

	function selectedObject():FlxSprite
	{
		if(selected >= 0 && selected < 3) return charBoxes[selected];
		if(selected >= 10 && selected - 10 < previews.length) return previews[selected - 10];
		return null;
	}

	function hit(s:FlxSprite, wx:Float, wy:Float):Bool
		return s != null && wx >= visX(s) && wx <= visX(s) + visW(s) && wy >= visY(s) && wy <= visY(s) + visH(s);

	function objectOf(id:Int):FlxSprite
	{
		if(id >= 0 && id < 3) return charBoxes[id];
		if(id >= 10 && id - 10 < previews.length) return previews[id - 10];
		return null;
	}

	function areaOf(s:FlxSprite):Float
		return visW(s) * visH(s);

	function pickAt(wx:Float, wy:Float):Int
	{
		var ids:Array<Int> = [];
		var k:Int = sprites.length - 1;
		while(k >= 0)
		{
			if(sprites[k].front && hit(previews[k], wx, wy)) ids.push(10 + k);
			k--;
		}
		for (c in [0, 2, 1])
			if(charBoxes[c].visible && hit(charBoxes[c], wx, wy)) ids.push(c);
		k = sprites.length - 1;
		while(k >= 0)
		{
			if(!sprites[k].front && hit(previews[k], wx, wy)) ids.push(10 + k);
			k--;
		}
		if(ids.length < 1) return -1;

		// smallest first so the big stuff doesn't steal all the clicks
		var order:Array<Int> = [];
		for (id in ids)
		{
			var a:Float = areaOf(objectOf(id));
			var pos:Int = order.length;
			for (j in 0...order.length)
			{
				if(a < areaOf(objectOf(order[j])))
				{
					pos = j;
					break;
				}
			}
			order.insert(pos, id);
		}

		var at:Int = order.indexOf(selected);
		if(FlxG.keys.pressed.ALT && at >= 0) return order[(at + 1) % order.length];
		return order[0];
	}

	function moveSelectedTo(nx:Float, ny:Float):Void
	{
		nx = Math.round(nx);
		ny = Math.round(ny);

		var cur:Array<Float> = selectedPos();
		var dx:Float = nx - cur[0];
		var dy:Float = ny - cur[1];
		if(dx == 0 && dy == 0) return;

		var ids:Array<Int> = (multi.length > 1 && multi.contains(selected)) ? multi : [selected];
		for (id in ids)
		{
			if(id == 0) file.boyfriend = [file.boyfriend[0] + dx, file.boyfriend[1] + dy];
			else if(id == 1) file.girlfriend = [file.girlfriend[0] + dx, file.girlfriend[1] + dy];
			else if(id == 2) file.opponent = [file.opponent[0] + dx, file.opponent[1] + dy];
			else if(id >= 10 && id - 10 < sprites.length)
			{
				var d:EditorStageSprite = sprites[id - 10];
				d.x += dx;
				d.y += dy;
			}
		}
	}

	function selectedPos():Array<Float>
	{
		if(selected == 0) return [file.boyfriend[0], file.boyfriend[1]];
		if(selected == 1) return [file.girlfriend[0], file.girlfriend[1]];
		if(selected == 2) return [file.opponent[0], file.opponent[1]];
		var d:EditorStageSprite = curSprite();
		return d != null ? [d.x, d.y] : [0, 0];
	}

	// multi selection / clipboard / undo + redo

	function set_selected(v:Int):Int
	{
		selected = v;
		multi = (v == -1) ? [] : [v];
		return v;
	}

	// `primary` is the one shown in the Sprites tab
	function setSelection(ids:Array<Int>, primary:Int):Void
	{
		var p:Int = primary;
		if(ids.length < 1) p = -1;
		else if(!ids.contains(p)) p = ids[ids.length - 1];
		selected = p;
		multi = ids;
	}

	function allObjectIds():Array<Int>
	{
		var ids:Array<Int> = [];
		for (c in 0...3)
			if(charBoxes[c] != null && charBoxes[c].visible) ids.push(c);
		for (i in 0...sprites.length) ids.push(10 + i);
		return ids;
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

	// is a text field focused?
	@:privateAccess
	function isTyping():Bool
	{
		var inputs:Array<FlxUIInputText> = [nameInput, uiInput, tagInput, imageInput];
		for (c in charInputs) inputs.push(c);
		for (field in inputs)
			if(field != null && field.hasFocus) return true;

		var steppers:Array<FlxUINumericStepper> = [
			stepZoom, stepCamSpeed, stepBfX, stepBfY, stepGfX, stepGfY, stepDadX, stepDadY,
			stepCamBfX, stepCamBfY, stepCamGfX, stepCamGfY, stepCamDadX, stepCamDadY,
			stepSprX, stepSprY, stepScaleX, stepScaleY, stepScrollX, stepScrollY, stepAlpha
		];
		for (s in steppers)
		{
			if(s == null) continue;
			var tf:Dynamic = Reflect.getProperty(s, 'text_field'); // private, so reflection it is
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

	function copySprite(d:EditorStageSprite):EditorStageSprite
	{
		var c:EditorStageSprite = {
			tag: d.tag, image: d.image, x: d.x, y: d.y, scaleX: d.scaleX, scaleY: d.scaleY,
			scrollX: d.scrollX, scrollY: d.scrollY, alpha: d.alpha, antialiasing: d.antialiasing,
			flipX: d.flipX, front: d.front
		};
		if(d.animated != null) c.animated = d.animated;
		if(d.boxW != null) { c.boxW = d.boxW; c.boxH = d.boxH; c.boxColor = d.boxColor; }
		return c;
	}

	function tagTaken(tag:String):Bool
	{
		for (d in sprites)
			if(d.tag == tag) return true;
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

		var items:Array<EditorStageSprite> = [];
		var skippedChars:Bool = false;
		for (id in ids)
		{
			if(id >= 10 && id - 10 < sprites.length) items.push(copySprite(sprites[id - 10]));
			else if(id >= 0 && id < 3) skippedChars = true;
		}

		if(items.length < 1)
		{
			message(skippedChars ? 'Characters can\'t be copied, only sprites.' : 'Nothing selected to copy.');
			return;
		}
		clipboard = items;
		pasteCount = 0;
		message('Copied ' + items.length + ' sprite' + (items.length == 1 ? '' : 's') + (skippedChars ? ' (characters are skipped).' : '.'));
	}

	// paste a bit offset and select them
	function pasteSelection():Void
	{
		if(clipboard.length < 1)
		{
			message('Nothing to paste: select sprites and press CTRL+C first.');
			return;
		}

		pasteCount++;
		var off:Float = 30 * pasteCount;
		var ids:Array<Int> = [];
		for (c in clipboard)
		{
			var d:EditorStageSprite = copySprite(c);
			d.tag = uniqueTag(c.tag);
			d.x += off;
			d.y += off;
			sprites.push(d);
			ids.push(10 + sprites.length - 1);
		}
		rebuildWorld();
		setSelection(ids, ids[ids.length - 1]);
		message('Pasted ' + ids.length + ' sprite' + (ids.length == 1 ? '' : 's') + '.');
	}

	// undo/redo saves the stage once it stops changing, so a whole drag is just one step

	function captureState():String
	{
		var out:Dynamic = {
			defaultZoom: file.defaultZoom,
			isPixelStage: file.isPixelStage,
			stageUI: file.stageUI,
			boyfriend: file.boyfriend,
			girlfriend: file.girlfriend,
			opponent: file.opponent,
			hide_girlfriend: file.hide_girlfriend,
			camera_boyfriend: file.camera_boyfriend,
			camera_opponent: file.camera_opponent,
			camera_girlfriend: file.camera_girlfriend,
			camera_speed: file.camera_speed,
			sprites: sprites
		};
		return Json.stringify(out);
	}

	function spriteFromDynamic(raw:Dynamic):EditorStageSprite
	{
		var d:EditorStageSprite = {
			tag: raw.tag, image: raw.image, x: raw.x, y: raw.y, scaleX: raw.scaleX, scaleY: raw.scaleY,
			scrollX: raw.scrollX, scrollY: raw.scrollY, alpha: raw.alpha, antialiasing: raw.antialiasing,
			flipX: raw.flipX, front: raw.front
		};
		if(raw.animated != null) d.animated = (raw.animated == true);
		if(raw.boxW != null) { d.boxW = Std.int(raw.boxW); d.boxH = Std.int(raw.boxH); d.boxColor = Std.int(raw.boxColor); }
		return d;
	}

	function applyState(state:String):Void
	{
		var o:Dynamic = Json.parse(state);
		file.defaultZoom = o.defaultZoom;
		file.isPixelStage = o.isPixelStage;
		file.stageUI = o.stageUI;
		file.boyfriend = o.boyfriend;
		file.girlfriend = o.girlfriend;
		file.opponent = o.opponent;
		file.hide_girlfriend = o.hide_girlfriend;
		file.camera_boyfriend = o.camera_boyfriend;
		file.camera_opponent = o.camera_opponent;
		file.camera_girlfriend = o.camera_girlfriend;
		file.camera_speed = o.camera_speed;

		sprites = [];
		var list:Array<Dynamic> = o.sprites;
		for (raw in list) sprites.push(spriteFromDynamic(raw));

		var kept:Array<Int> = [];
		for (id in multi)
			if(id < 3 || (id >= 10 && id - 10 < sprites.length)) kept.push(id);
		setSelection(kept, selected);

		rebuildWorld();
	}

	// save pending changes before undo/redo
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

		// new reference point, widgets rounding values doesn't count as a change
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

	// update

	override function update(elapsed:Float)
	{
		// FlxG.mouse.screenX/Y breaks when zoomed, camUI gives the real cursor position
		var mousePt:flixel.math.FlxPoint = FlxG.mouse.getScreenPosition(camUI);
		var mx:Float = mousePt.x;
		var my:Float = mousePt.y;
		mousePt.put();

		var overCanvas:Bool = mx < UI_box.x - 5;
		var edited:Bool = false;

		if(handleShortcuts()) edited = true;

		if(FlxG.keys.justPressed.ESCAPE)
		{
			MusicBeatState.switchState(new MasterEditorMenu());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
			FlxG.mouse.visible = false;
			return;
		}

		if(overCanvas)
		{
			if(FlxG.mouse.wheel != 0)
			{
				var bx:Float = worldX(mx);
				var by:Float = worldY(my);
				camStage.zoom = FlxMath.bound(camStage.zoom * Math.pow(1.1, FlxG.mouse.wheel), 0.003, 3);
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

		// grabbed point follows the cursor
		if(panning)
		{
			if(FlxG.mouse.pressedRight) setScrollSoWorldAt(panAnchorX, panAnchorY, mx, my);
			else panning = false;
		}

		if(overCanvas)
		{
			if(FlxG.mouse.justPressed)
			{
				pressX = mx;
				pressY = my;
				dragMoved = false;
				dragCollapse = false;

				if(FlxG.keys.pressed.CONTROL)
				{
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

					// keep the group so you can drag it
					var picked:Int = -1;
					if(keep.length > 1 && !FlxG.keys.pressed.ALT)
					{
						var best:Float = Math.POSITIVE_INFINITY;
						for (id in keep)
						{
							var o:FlxSprite = objectOf(id);
							if(o != null && o.visible && hit(o, wx, wy) && areaOf(o) < best)
							{
								best = areaOf(o);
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
						var p:Array<Float> = selectedPos();
						dragging = true;
						dragOffX = wx - p[0];
						dragOffY = wy - p[1];
					}
					syncSpriteWidgets();
					edited = true;
				}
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
			// click without dragging = just that one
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
					var o:FlxSprite = objectOf(id);
					if(o == null || inside.contains(id)) continue;
					if(visX(o) >= rx && visY(o) >= ry && visX(o) + visW(o) <= rr && visY(o) + visH(o) <= rb) inside.push(id);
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

		if(overCanvas && selected != -1)
		{
			var step:Float = FlxG.keys.pressed.SHIFT ? 10 : 1;
			var p:Array<Float> = selectedPos();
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

		lastMouseX = mx;
		lastMouseY = my;

		if(edited) syncAll();
		else pollWidgets();

		trackHistory(elapsed);
		applyAllPreviews();

		var obj:FlxSprite = selectedObject();
		if(obj != null && selected != -1)
		{
			selBox.visible = true;
			selBox.scale.set(Math.max(1, visW(obj)), Math.max(1, visH(obj)));
			selBox.updateHitbox();
			selBox.setPosition(visX(obj), visY(obj));
		}
		else selBox.visible = false;

		var shown:Int = 0;
		if(multi.length > 1)
		{
			for (id in multi)
			{
				var other:FlxSprite = objectOf(id);
				if(id == selected || other == null) continue;
				var mb:FlxSprite = multiBox(shown);
				shown++;
				mb.visible = true;
				mb.scale.set(Math.max(1, visW(other)), Math.max(1, visH(other)));
				mb.updateHitbox();
				mb.setPosition(visX(other), visY(other));
			}
		}
		for (i in shown...multiBoxes.length) multiBoxes[i].visible = false;

		if(boxing && boxMoved)
		{
			marquee.visible = true;
			marquee.scale.set(Math.max(1, Math.abs(boxEndX - boxStartX)), Math.max(1, Math.abs(boxEndY - boxStartY)));
			marquee.updateHitbox();
			marquee.setPosition(Math.min(boxStartX, boxEndX), Math.min(boxStartY, boxEndY));
		}
		else marquee.visible = false;

		if(msgTimer > 0)
		{
			msgTimer -= elapsed;
			if(msgTimer <= 0) msgTxt.text = '';
		}

		super.update(elapsed);
	}

	function message(text:String):Void
	{
		msgTxt.text = text;
		msgTimer = 8;
	}

	// load / export

	function stagesDir():String
	{
		#if MODS_ALLOWED
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			return Paths.mods(Mods.currentModDirectory + '/stages/');
		return Paths.mods('stages/');
		#else
		return Paths.getSharedPath('stages/');
		#end
	}

	function ensureDir(path:String):Void
	{
		#if sys
		var parts:Array<String> = path.replace('\\', '/').split('/');
		var cur:String = '';
		for (part in parts)
		{
			if(part.length < 1) continue;
			cur += (cur.length > 0 ? '/' : '') + part;
			if(part == '.' || part == '..' || part.endsWith(':')) continue;
			if(!FileSystem.exists(cur)) FileSystem.createDirectory(cur);
		}
		#end
	}

	// mod findStagePath() found it in
	var foundMod:String = null;

	// current mod, global mods, mods root, other mods, then assets/shared (in that order)
	function findStagePath(name:String, ext:String):String
	{
		foundMod = null;
		#if sys
		var rel:String = 'stages/' + name + '.' + ext;
		#if MODS_ALLOWED
		var tried:Array<String> = [];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0) tried.push(Mods.currentModDirectory);
		for (g in Mods.getGlobalMods()) if(!tried.contains(g)) tried.push(g);
		for (m in tried)
		{
			var p:String = Paths.mods(m + '/' + rel);
			if(FileSystem.exists(p)) { foundMod = m; return p; }
		}
		var rootPath:String = Paths.mods(rel);
		if(FileSystem.exists(rootPath)) return rootPath;
		for (m in Mods.getModDirectories())
		{
			if(tried.contains(m)) continue;
			var p:String = Paths.mods(m + '/' + rel);
			if(FileSystem.exists(p)) { foundMod = m; return p; }
		}
		#end
		var shared:String = Paths.getSharedPath(rel);
		if(FileSystem.exists(shared)) return shared;
		#end
		return null;
	}

	// importing stages from outside the editor

	function stripLuaComment(line:String):String
	{
		var quote:String = '';
		for (i in 0...line.length)
		{
			var c:String = line.charAt(i);
			if(quote != '')
			{
				if(c == quote) quote = '';
			}
			else if(c == "'" || c == '"') quote = c;
			else if(c == '-' && line.charAt(i + 1) == '-') return line.substr(0, i);
		}
		return line;
	}

	function splitArgs(s:String):Array<String>
	{
		var out:Array<String> = [];
		var cur:StringBuf = new StringBuf();
		var quote:String = '';
		var depth:Int = 0;
		var any:Bool = false;
		for (i in 0...s.length)
		{
			var c:String = s.charAt(i);
			if(quote != '')
			{
				cur.add(c);
				if(c == quote) quote = '';
			}
			else if(c == "'" || c == '"') { quote = c; cur.add(c); any = true; }
			else if(c == '(') { depth++; cur.add(c); any = true; }
			else if(c == ')') { depth--; cur.add(c); any = true; }
			else if(c == ',' && depth == 0) { out.push(cur.toString().trim()); cur = new StringBuf(); any = true; }
			else { cur.add(c); any = true; }
		}
		var last:String = cur.toString().trim();
		if(any) out.push(last);
		return out;
	}

	function unquote(s:String):String
	{
		if(s == null) return '';
		s = s.trim();
		if(s == 'nil') return '';
		if(s.length >= 2)
		{
			var a:String = s.charAt(0);
			if((a == "'" || a == '"') && s.charAt(s.length - 1) == a) return s.substr(1, s.length - 2);
		}
		return s;
	}

	function argFloat(args:Array<String>, idx:Int, def:Float):Float
	{
		if(idx >= args.length) return def;
		var v:Float = Std.parseFloat(unquote(args[idx]));
		return Math.isNaN(v) ? def : v;
	}

	function argBool(args:Array<String>, idx:Int, def:Bool):Bool
	{
		if(idx >= args.length) return def;
		var v:String = unquote(args[idx]).toLowerCase();
		if(v == 'true') return true;
		if(v == 'false') return false;
		return def;
	}

	function newSprite(tag:String, image:String, x:Float, y:Float, animated:Bool):EditorStageSprite
	{
		return {
			tag: tag, image: image, x: x, y: y, scaleX: 1, scaleY: 1,
			scrollX: 1, scrollY: 1, alpha: 1, antialiasing: true, flipX: false, front: false, animated: animated
		};
	}

	// reads the sprite calls from a stage .lua, only literal values work (no fancy variables)
	function parseLuaStage(code:String):Array<EditorStageSprite>
	{
		var made:Map<String, EditorStageSprite> = new Map<String, EditorStageSprite>();
		var addOrder:Array<String> = [];
		var sizeW:Map<String, Float> = new Map<String, Float>();
		var sizeH:Map<String, Float> = new Map<String, Float>();
		var call:EReg = ~/\b(makeLuaSprite|makeAnimatedLuaSprite|makeGraphic|setScrollFactor|scaleObject|setGraphicSize|setProperty|addLuaSprite)\s*\((.*)\)/;

		for (rawLine in code.split('\n'))
		{
			var line:String = stripLuaComment(rawLine.replace('\r', '')).trim();
			if(line.length < 1) continue;
			for (statement in line.split(';'))
			{
				if(!call.match(statement)) continue;
				var fn:String = call.matched(1);
				var args:Array<String> = splitArgs(call.matched(2));
				if(args.length < 1) continue;
				var tag:String = unquote(args[0]);

				switch(fn)
				{
					case 'makeLuaSprite' | 'makeAnimatedLuaSprite':
						made.set(tag, newSprite(tag, args.length > 1 ? unquote(args[1]) : '', argFloat(args, 2, 0), argFloat(args, 3, 0), fn == 'makeAnimatedLuaSprite'));

					case 'makeGraphic':
						var d:EditorStageSprite = made.get(tag);
						if(d != null)
						{
							var hex:String = args.length > 3 ? unquote(args[3]).replace('#', '').replace('0x', '').replace('0X', '') : 'FFFFFF';
							var col:FlxColor = FlxColor.WHITE;
							var parsed:Null<FlxColor> = FlxColor.fromString('#' + hex);
							if(parsed != null) col = parsed;
							var colInt:Int = col;
							d.image = '';
							d.animated = false;
							d.boxW = Std.int(argFloat(args, 1, 100));
							d.boxH = Std.int(argFloat(args, 2, 100));
							d.boxColor = colInt;
						}

					case 'setScrollFactor':
						var d:EditorStageSprite = made.get(tag);
						if(d != null)
						{
							d.scrollX = argFloat(args, 1, 1);
							d.scrollY = argFloat(args, 2, d.scrollX);
						}

					case 'scaleObject':
						var d:EditorStageSprite = made.get(tag);
						if(d != null)
						{
							d.scaleX = argFloat(args, 1, 1);
							d.scaleY = argFloat(args, 2, d.scaleX);
							sizeW.remove(tag);
							sizeH.remove(tag);
						}

					case 'setGraphicSize':
						if(made.exists(tag))
						{
							sizeW.set(tag, argFloat(args, 1, 0));
							sizeH.set(tag, argFloat(args, 2, 0));
						}

					case 'setProperty':
						var path:String = tag;
						var dot:Int = path.indexOf('.');
						if(dot > 0 && args.length > 1)
						{
							var objTag:String = path.substr(0, dot);
							var prop:String = path.substr(dot + 1);
							var d:EditorStageSprite = made.get(objTag);
							if(d != null)
							{
								switch(prop)
								{
									case 'alpha': d.alpha = argFloat(args, 1, 1);
									case 'x': d.x = argFloat(args, 1, d.x);
									case 'y': d.y = argFloat(args, 1, d.y);
									case 'antialiasing': d.antialiasing = argBool(args, 1, true);
									case 'flipX': d.flipX = argBool(args, 1, false);
									case 'scale.x': d.scaleX = argFloat(args, 1, 1);
									case 'scale.y': d.scaleY = argFloat(args, 1, 1);
									case 'scrollFactor.x': d.scrollX = argFloat(args, 1, 1);
									case 'scrollFactor.y': d.scrollY = argFloat(args, 1, 1);
								}
							}
						}

					case 'addLuaSprite':
						var d:EditorStageSprite = made.get(tag);
						if(d != null && !addOrder.contains(tag))
						{
							d.front = argBool(args, 1, false);
							addOrder.push(tag);
						}
				}
			}
		}

		var result:Array<EditorStageSprite> = [];
		for (tag in addOrder)
		{
			var d:EditorStageSprite = made.get(tag);
			if(sizeW.exists(tag) && (sizeW.get(tag) > 0 || sizeH.get(tag) > 0) && d.image.length > 0)
			{
				var fw:Float = 0;
				var fh:Float = 0;
				if(d.animated == true)
				{
					var frames:FlxAtlasFrames = findFrames(d.image);
					if(frames != null && frames.frames.length > 0)
					{
						fw = frames.frames[0].sourceSize.x;
						fh = frames.frames[0].sourceSize.y;
					}
				}
				if(fw <= 0)
				{
					var g:FlxGraphic = findGraphic(d.image);
					if(g != null) { fw = g.width; fh = g.height; }
				}
				if(fw > 0 && fh > 0)
				{
					var w:Float = sizeW.get(tag);
					var h:Float = sizeH.get(tag);
					d.scaleX = w / fw;
					d.scaleY = h / fh;
					if(w <= 0) d.scaleX = d.scaleY;
					else if(h <= 0) d.scaleY = d.scaleX;
				}
			}
			result.push(d);
		}
		return result;
	}

	function builtinSprite(image:String, x:Float, y:Float, scroll:Float, scale:Float = 1, flip:Bool = false, animated:Bool = false):EditorStageSprite
	{
		var d:EditorStageSprite = newSprite(image, image, x, y, animated);
		d.scrollX = d.scrollY = scroll;
		d.scaleX = d.scaleY = scale;
		d.flipX = flip;
		return d;
	}

	// image, x, y, scrollX, scrollY, scale, animated, front, pixel
	function bi(image:String, x:Float, y:Float, scrollX:Float, scrollY:Float, scale:Float = 1, animated:Bool = false, front:Bool = false, pixel:Bool = false):EditorStageSprite
	{
		var d:EditorStageSprite = builtinSprite(image, x, y, scrollX, scale, false, animated);
		d.scrollY = scrollY;
		d.front = front;
		if(pixel) d.antialiasing = false;
		return d;
	}

	function graphicWidth(key:String):Float
	{
		var g:FlxGraphic = findGraphic(key);
		return g != null ? g.width : 0;
	}

	// like setGraphicSize, `fallback` if missing
	function fitScale(key:String, targetW:Float, fallback:Float, animated:Bool = false):Float
	{
		var w:Float = 0;
		if(animated)
		{
			var frames:FlxAtlasFrames = findFrames(key);
			if(frames != null && frames.frames.length > 0) w = frames.frames[0].sourceSize.x;
		}
		else w = graphicWidth(key);
		return w > 0 ? targetW / w : fallback;
	}

	// base game stages are in Haxe, so they're listed here by hand
	function builtinStageSprites(name:String):Array<EditorStageSprite>
	{
		switch(name)
		{
			case 'stage':
				return [
					builtinSprite('stageback', -600, -200, 0.9),
					builtinSprite('stagefront', -650, 600, 0.9, 1.1),
					builtinSprite('stage_light', -125, -100, 0.9, 1.1),
					builtinSprite('stage_light', 1225, -100, 0.9, 1.1, true),
					builtinSprite('stagecurtains', -500, -300, 1.3, 0.9)
				];
			case 'spooky':
				return [builtinSprite('halloween_bg', -200, -100, 1, 1, false, true)];

			case 'philly':
				var win:EditorStageSprite = bi('philly/window', -10, 0, 0.3, 0.3, 0.85); // flashes in game
				win.alpha = 0.4;
				return [
					bi('philly/sky', -100, 0, 0.1, 0.1),
					bi('philly/city', -10, 0, 0.3, 0.3, 0.85),
					win,
					bi('philly/behindTrain', -40, 50, 1, 1),
					bi('philly/street', -40, 50, 1, 1)
				];

			case 'limo':
				var limo:Array<EditorStageSprite> = [
					bi('limo/limoSunset', -120, -50, 0.1, 0.1),
					bi('limo/bgLimo', -150, 480, 0.4, 0.4, 1, true)
				];
				for (i in 0...5) limo.push(bi('limo/limoDancer', (370 * i) + 320 - 150, 80, 0.4, 0.4, 1, true));
				limo.push(bi('limo/limoDrive', -120, 550, 1, 1, 1, true));
				return limo;

			case 'mall':
				return [
					bi('christmas/bgWalls', -1000, -500, 0.2, 0.2, 0.8),
					bi('christmas/upperBop', -240, -90, 0.33, 0.33, 0.85, true),
					bi('christmas/bgEscalator', -1100, -600, 0.3, 0.3, 0.9),
					bi('christmas/christmasTree', 370, -250, 0.4, 0.4),
					bi('christmas/bottomBop', -300, 140, 0.9, 0.9, 1, true),
					bi('christmas/fgSnow', -600, 700, 1, 1),
					bi('christmas/santa', -840, 150, 1, 1, 1, true)
				];

			case 'mallEvil':
				return [
					bi('christmas/evilBG', -400, -500, 0.2, 0.2, 0.8),
					bi('christmas/evilTree', 300, -300, 0.2, 0.2),
					bi('christmas/evilSnow', -200, 700, 1, 1)
				];

			case 'school':
				// sized from the sky width
				var full:Float = graphicWidth('weeb/weebSky') * 6;
				if(full <= 0) full = 1920;
				return [
					bi('weeb/weebSky', 0, 0, 0.1, 0.1, fitScale('weeb/weebSky', full, 6), false, false, true),
					bi('weeb/weebSchool', -200, 0, 0.6, 0.9, fitScale('weeb/weebSchool', full, 6), false, false, true),
					bi('weeb/weebStreet', -200, 0, 0.95, 0.95, fitScale('weeb/weebStreet', full, 6), false, false, true),
					bi('weeb/weebTreesBack', -30, 130, 0.9, 0.9, fitScale('weeb/weebTreesBack', full * 0.8, 4.8), false, false, true),
					bi('weeb/petals', -200, -40, 0.85, 0.85, fitScale('weeb/petals', full, 6, true), true, false, true),
					bi('weeb/bgFreaks', -100, 190, 0.9, 0.9, 6, true, false, true)
				];

			case 'schoolEvil':
				return [bi('weeb/animatedEvilSchool', 400, 200, 0.8, 0.9, 6, true, false, true)];

			case 'tank':
				return [
					bi('tankSky', -400, -400, 0, 0),
					bi('tankClouds', -400, 0, 0.1, 0.1),
					bi('tankMountains', -300, -20, 0.2, 0.2, 1.2),
					bi('tankBuildings', -200, 0, 0.3, 0.3, 1.1),
					bi('tankRuins', -200, 0, 0.35, 0.35, 1.1),
					bi('smokeLeft', -200, -100, 0.4, 0.4, 1, true),
					bi('smokeRight', 1100, -100, 0.4, 0.4, 1, true),
					bi('tankWatchtower', 100, 50, 0.5, 0.5, 1, true),
					bi('tankGround', -420, -150, 1, 1, 1.15),
					bi('tank0', -500, 650, 1.7, 1.5, 1, true, true),
					bi('tank1', -300, 750, 2, 0.2, 1, true, true),
					bi('tank2', 450, 940, 1.5, 1.5, 1, true, true),
					bi('tank4', 1300, 900, 1.5, 1.5, 1, true, true),
					bi('tank5', 1620, 700, 1.5, 1.5, 1, true, true),
					bi('tank3', 1300, 1200, 3.5, 2.5, 1, true, true)
				];
		}
		return null;
	}

	function loadStage(name:String):Void
	{
		if(name == null || name.length < 1) { message('Type the name of a stage to load.'); return; }

		var loaded:StageFile = null;
		var jsonMod:String = null;
		#if sys
		var jsonPath:String = findStagePath(name, 'json');
		jsonMod = foundMod;
		if(jsonPath != null)
		{
			try
			{
				loaded = cast tjson.TJSON.parse(File.getContent(jsonPath));
			}
			catch(e:Dynamic)
			{
				message('Could not read ' + jsonPath + ': ' + Std.string(e));
				return;
			}
		}
		#end
		if(loaded == null) loaded = StageData.getStageFile(name);

		// so the mod's images load
		#if MODS_ALLOWED
		if(jsonMod != null) Mods.currentModDirectory = jsonMod;
		#end

		var luaCode:String = null;
		#if sys
		var luaPath:String = findStagePath(name, 'lua');
		if(luaPath != null)
		{
			#if MODS_ALLOWED
			if(foundMod != null) Mods.currentModDirectory = foundMod;
			#end
			try { luaCode = File.getContent(luaPath); } catch(e:Dynamic) {}
		}
		#end

		var builtin:Array<EditorStageSprite> = builtinStageSprites(name);
		if(loaded == null && luaCode == null && builtin == null) { message('Could not find stages/' + name + '.json'); return; }
		if(loaded == null) loaded = StageData.dummy();

		file = StageData.dummy();
		if(Reflect.hasField(loaded, 'defaultZoom')) file.defaultZoom = loaded.defaultZoom;
		if(Reflect.hasField(loaded, 'isPixelStage')) file.isPixelStage = loaded.isPixelStage;
		file.stageUI = loaded.stageUI != null ? loaded.stageUI : 'normal';
		if(loaded.boyfriend != null) file.boyfriend = loaded.boyfriend;
		if(loaded.girlfriend != null) file.girlfriend = loaded.girlfriend;
		if(loaded.opponent != null) file.opponent = loaded.opponent;
		if(Reflect.hasField(loaded, 'hide_girlfriend')) file.hide_girlfriend = loaded.hide_girlfriend;
		if(loaded.camera_boyfriend != null) file.camera_boyfriend = loaded.camera_boyfriend;
		if(loaded.camera_opponent != null) file.camera_opponent = loaded.camera_opponent;
		if(loaded.camera_girlfriend != null) file.camera_girlfriend = loaded.camera_girlfriend;
		file.camera_speed = loaded.camera_speed != null ? loaded.camera_speed : 1;

		sprites = [];
		var source:String = '';
		var saved:Dynamic = Reflect.field(loaded, 'editorSprites');
		if(saved != null)
		{
			var list:Array<Dynamic> = cast saved;
			for (raw in list)
			{
				var d:EditorStageSprite = {
					tag: raw.tag, image: raw.image, x: raw.x, y: raw.y, scaleX: raw.scaleX, scaleY: raw.scaleY,
					scrollX: raw.scrollX, scrollY: raw.scrollY, alpha: raw.alpha, antialiasing: raw.antialiasing,
					flipX: raw.flipX, front: raw.front
				};
				if(raw.animated == true) d.animated = true;
				if(raw.boxW != null) { d.boxW = Std.int(raw.boxW); d.boxH = Std.int(raw.boxH); d.boxColor = Std.int(raw.boxColor); }
				sprites.push(d);
			}
			source = ' (editor sprites)';
		}
		else if(luaCode != null)
		{
			sprites = parseLuaStage(luaCode);
			source = ' (' + sprites.length + ' sprites imported from ' + name + '.lua)';
		}
		else if(builtin != null)
		{
			sprites = builtin;
			var seen:Map<String, Int> = new Map<String, Int>();
			for (d in sprites)
			{
				var n:Int = seen.exists(d.tag) ? seen.get(d.tag) + 1 : 1;
				seen.set(d.tag, n);
				if(n > 1) d.tag = d.tag + n;
			}
			source = ' (base game stage)';
		}
		else source = ' (no sprites found, only the stage settings were loaded)';

		var savedChars:Dynamic = Reflect.field(loaded, 'editorCharacters');
		if(savedChars != null)
		{
			var names:Array<Dynamic> = cast savedChars;
			for (slot in 0...Std.int(Math.min(3, names.length)))
				if(names[slot] != null && names[slot] != loadedCharNames[slot]) loadCharacter(slot, Std.string(names[slot]));
		}

		stageName = name;
		selected = -1;
		rebuildWorld();
		syncAll();
		message('Loaded ' + name + source);
	}

	function num(v:Float):String
		return Std.string(FlxMath.roundDecimal(v, 3));

	function luaString(s:String):String
		return s.replace('\\', '/').replace("'", "\\'");

	function buildLua():String
	{
		var lines:Array<String> = [];
		lines.push('-- Generated by the Stage Editor: ' + stageName);
		lines.push('-- Characters, zoom and camera settings are in ' + stageName + '.json');
		lines.push('');
		lines.push('function onCreate()');
		var backs:Array<EditorStageSprite> = [for (d in sprites) if(!d.front) d];
		var fronts:Array<EditorStageSprite> = [for (d in sprites) if(d.front) d];
		for (group in [backs, fronts])
		{
			for (d in group)
			{
				var tag:String = luaString(d.tag.length > 0 ? d.tag : 'sprite');
				var isBox:Bool = (d.image == null || d.image.length < 1) && d.boxW != null && d.boxW > 0;
				var make:String = d.animated == true ? 'makeAnimatedLuaSprite' : 'makeLuaSprite';
				lines.push("\t" + make + "('" + tag + "', '" + luaString(d.image == null ? '' : d.image) + "', " + num(d.x) + ', ' + num(d.y) + ')');
				if(isBox)
				{
					var rgb:Int = d.boxColor != null ? d.boxColor : 0xFFFFFF;
					var bh:Int = (d.boxH != null && d.boxH > 0) ? d.boxH : d.boxW;
					lines.push("\tmakeGraphic('" + tag + "', " + d.boxW + ', ' + bh + ", '" + StringTools.hex(rgb & 0xFFFFFF, 6) + "')");
				}
				if(d.scrollX != 1 || d.scrollY != 1)
					lines.push("\tsetScrollFactor('" + tag + "', " + num(d.scrollX) + ', ' + num(d.scrollY) + ')');
				if(d.scaleX != 1 || d.scaleY != 1)
					lines.push("\tscaleObject('" + tag + "', " + num(d.scaleX) + ', ' + num(d.scaleY) + ')');
				if(d.alpha != 1)
					lines.push("\tsetProperty('" + tag + ".alpha', " + num(d.alpha) + ')');
				if(!d.antialiasing)
					lines.push("\tsetProperty('" + tag + ".antialiasing', false)");
				if(d.flipX)
					lines.push("\tsetProperty('" + tag + ".flipX', true)");
				lines.push("\taddLuaSprite('" + tag + "', " + (d.front ? 'true' : 'false') + ')');
				lines.push('');
			}
		}
		lines.push('end');
		lines.push('');
		return lines.join('\n');
	}

	function buildJson():String
	{
		var out:Dynamic = {
			directory: '',
			defaultZoom: file.defaultZoom,
			isPixelStage: file.isPixelStage,
			stageUI: file.stageUI,

			boyfriend: file.boyfriend,
			girlfriend: file.girlfriend,
			opponent: file.opponent,
			hide_girlfriend: file.hide_girlfriend,

			camera_boyfriend: file.camera_boyfriend,
			camera_opponent: file.camera_opponent,
			camera_girlfriend: file.camera_girlfriend,
			camera_speed: file.camera_speed,

			// editor only, the game ignores these
			editorSprites: sprites,
			editorCharacters: charNames
		};
		return Json.stringify(out, null, '\t');
	}

	function exportStage():Void
	{
		pollWidgets();
		var name:String = stageName;
		var invalid:EReg = ~/[^A-Za-z0-9_\-]/;
		if(name == null || name.length < 1 || invalid.match(name))
		{
			message('Stage name: use only letters, numbers, - and _');
			return;
		}

		#if sys
		try
		{
			var dir:String = stagesDir();
			ensureDir(dir);
			File.saveContent(dir + name + '.json', buildJson());
			File.saveContent(dir + name + '.lua', buildLua());
			message('Saved ' + name + '.json and ' + name + '.lua to ' + dir);
		}
		catch(e:Dynamic)
		{
			message('Export failed: ' + Std.string(e));
		}
		#else
		message('Exporting needs a desktop build.');
		#end
	}
}
