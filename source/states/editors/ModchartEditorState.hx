package states.editors;

import backend.Modchart;
import backend.Song;
import objects.Note;
import objects.StrumNote;
import flixel.addons.ui.FlxUIInputText;
import flixel.ui.FlxButton;
import openfl.geom.Rectangle;

class ModchartEditorState extends MusicBeatState
{
	static var lastName:String = null;
	static var stash:{json:String, time:Float, dirty:Bool, undo:Array<String>} = null;

	static var SNAPS:Array<Float> = [4, 2, 1, 0.5, 0.25]; // in steps
	static var GRIDS:Array<Int> = [0, 8, 16, 28, 56]; // in pixels
	static var ZOOMS:Array<Int> = [1, 2, 4, 8]; // sections per timeline page
	static inline var PX = 20; // panel left
	static inline var LABEL = 40;
	static inline var PW = 1240;
	static inline var RULER = 18;
	static inline var FXH = 14;
	static inline var SAME = 0.01; // seconds

	var chart = new Modchart();
	var strums:FlxTypedGroup<StrumNote>;
	var ghosts:FlxTypedGroup<StrumNote>;
	var noteGroup:FlxTypedGroup<Note>;
	var noteList:Array<{time:Float, lane:Int, data:Int, player:Bool}> = [];
	var noteSprites:Map<Int, Note> = new Map();
	var defs:Array<FlxPoint> = [];
	var vocals:Array<FlxSound> = [];
	var hasAudio = false;

	var gridSprite:FlxSprite;
	var input:FlxUIInputText;
	var status:FlxText;
	var help:FlxText;
	var message:FlxText;
	var panel:FlxSprite;
	var playhead:FlxSprite;
	var labels:Array<FlxText> = [];
	var ui:Array<FlxSprite> = [];
	var picker:Array<FlxSprite> = [];
	var pickerItems:Array<{t:FlxText, ease:String}> = [];
	var snapButton:FlxButton;
	var gridButton:FlxButton;
	var showUI = true;

	var songName = '';
	var folder = '';
	var time = 0.0;
	var songLength = 180.0;
	var crochet = 600.0;
	var playing = false;
	var sections:Array<Float> = [0]; // first step of every section
	var snap = 2;
	var grid = 2;
	var zoom = 1;
	var durSteps = 4.0;
	var easeName = 'circOut';
	var selected:Array<Int> = []; // strums
	var picked:Array<ModKey> = []; // timeline blocks
	var pickedFx:ModFx = null;
	var paramIndex = 0;
	var undo:Array<String> = [];
	var redo:Array<String> = [];
	var dirty = false;
	var leaving = false;
	var redraw = true;
	var pageStart = 0.0;
	var pageSteps = 32.0;
	var panelY = 0;
	var panelH = 0;
	var rowH = 14;

	var drag = ''; // '', strum, move, resize, scrub
	var dragMoved = false;
	var dragStart = new FlxPoint();
	var dragLane = 0;
	var dragKeys:Array<{k:ModKey, x:Float, y:Float, from:Float, to:Float}> = [];

	override function create()
	{
		FlxG.camera.bgColor = 0xFF1B1B22;
		persistentUpdate = true;
		PlayState.stageUI = "normal";
		PlayState.chartingMode = false;
		Modchart.preview = null;
		ClientPrefs.toggleVolumeKeys(false);
		FlxG.mouse.visible = true;

		gridSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT, true);
		add(gridSprite);
		ghosts = new FlxTypedGroup<StrumNote>();
		add(ghosts);
		strums = new FlxTypedGroup<StrumNote>();
		add(strums);
		noteGroup = new FlxTypedGroup<Note>();
		add(noteGroup);

		addUI(new FlxSprite().makeGraphic(FlxG.width, 30, 0xCC000000));
		input = new FlxUIInputText(8, 7, 190, lastName != null ? lastName : (PlayState.SONG != null ? Paths.formatToSongPath(PlayState.SONG.song) : 'stellar'), 8);
		addUI(input);
		var buttons:Array<{label:String, run:Void->Void}> = [
			{label: 'Load Song', run: function()
			{
				if (!confirm()) return;
				loadSong(input.text);
				if (panelH != RULER + FXH + rowH * strums.length)
				{
					leaving = true;
					MusicBeatState.resetState();
				}
			}},
			{label: 'Open Chart', run: openChart},
			{label: 'Save', run: save},
			{label: 'Playtest', run: playtest},
			{label: 'Tween', run: function() togglePicker()},
			{label: '+ Wave', run: function() addFx('wave')},
			{label: '+ Scroll', run: function() addFx('scroll')},
			{label: '+ Bounce', run: function() addFx('bounce')},
			{label: 'Snap', run: function() cycleSnap(1)},
			{label: 'Grid', run: cycleGrid}
		];
		for (i in 0...buttons.length)
		{
			var b = new FlxButton(208 + i * 86, 5, buttons[i].label, buttons[i].run);
			addUI(b);
			if (buttons[i].label == 'Snap') snapButton = b;
			if (buttons[i].label == 'Grid') gridButton = b;
		}

		loadSong(input.text);
		if (stash != null)
		{
			chart.loadJson(stash.json);
			time = stash.time;
			dirty = stash.dirty;
			undo = stash.undo;
			stash = null;
		}

		// opposite side of the strums
		var count = strums.length;
		rowH = Std.int(Math.max(7, Math.min(15, 130 / count)));
		panelH = RULER + FXH + rowH * count;
		panelY = ClientPrefs.data.downScroll ? 32 : FlxG.height - panelH - 4;
		panel = new FlxSprite(PX, panelY).makeGraphic(PW, panelH, FlxColor.BLACK, true);
		addUI(panel);
		for (i in 0...80)
		{
			var t = text(0, 0, 0, 8);
			addUI(t);
			labels.push(t);
		}
		playhead = new FlxSprite(0, panelY).makeGraphic(2, panelH, FlxColor.YELLOW);
		addUI(playhead);

		var below = ClientPrefs.data.downScroll ? panelY + panelH + 6 : panelY - 44;
		status = text(PX, below, PW, 14);
		addUI(status);
		help = text(PX, 230, 600, 14);
		help.text = 'SPACE play/pause    ENTER playtest (does not save)\n'
			+ 'Wheel / Left / Right  move by snap     PageUp / PageDown  section\n'
			+ 'UP / DOWN  snap size    - / +  timeline zoom    G  grid size\n\n'
			+ 'Drag strums to pose them (SHIFT while dragging = no snapping)\n'
			+ '1 / 2 / 3 select opponent / player / all\n'
			+ 'WASD nudge   Q/E angle   Z/X direction   C/V alpha\n'
			+ 'K hold pose   R back to the ghost position\n\n'
			+ 'Timeline: drag a block to move it, drag its left edge to resize\n'
			+ 'RIGHT CLICK a block, effect or strum to delete it\n'
			+ 'DEL / BACKSPACE delete selection    [ ] tween length    T tweens\n\n'
			+ 'Effects: click in FX row, N param, , . change, I start, O end, P side\n\n'
			+ 'Ctrl+S save  Ctrl+O open  Ctrl+Z undo  Ctrl+Y redo  Ctrl+N clear\n'
			+ 'H hide UI    F1 close this help    ESC exit';
		help.visible = false;
		add(help);
		message = text(0, 360, FlxG.width, 18);
		message.alignment = CENTER;
		message.color = FlxColor.YELLOW;
		add(message);

		buildPicker();
		drawGrid();
		refreshButtons();
		super.create();
		say('F1 for controls. Nothing is saved until you press Save.');
	}

	function text(x:Float, y:Float, width:Float, size:Int):FlxText
	{
		var t = new FlxText(x, y, width, '', size);
		t.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		t.scrollFactor.set();
		return t;
	}

	function addUI(s:FlxSprite)
	{
		s.scrollFactor.set();
		ui.push(s);
		add(s);
	}

	function say(msg:String)
	{
		if (message == null) return;
		message.text = msg;
		message.alpha = 1;
		FlxTween.cancelTweensOf(message);
		FlxTween.tween(message, {alpha: 0}, 1, {startDelay: 3});
	}

	// press twice to throw away unsaved work
	var confirmed = false;
	function confirm():Bool
	{
		if (!dirty || confirmed)
		{
			confirmed = false;
			return true;
		}
		confirmed = true;
		say('Unsaved changes! Do that again to discard them.');
		return false;
	}

	// loading

	function loadSong(name:String)
	{
		songName = Paths.formatToSongPath(name.trim());
		lastName = songName;
		folder = songName;
		for (suffix in ['-easy', '-normal', '-hard'])
			if (folder.endsWith(suffix)) folder = folder.substr(0, folder.length - suffix.length);

		playing = false;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		for (v in vocals) { v.stop(); FlxG.sound.list.remove(v, true); v.destroy(); }
		vocals = [];
		for (n in noteSprites) n.destroy();
		noteSprites = new Map();
		noteGroup.clear();

		PlayState.SONG = null;
		if (FileSystem.exists(Paths.modsJson('$folder/$songName')) || FileSystem.exists(Paths.json('$folder/$songName')))
		{
			try PlayState.SONG = Song.loadFromJson(songName, folder)
			catch (e:Dynamic) say('Could not read the chart: $e');
		}
		var song = PlayState.SONG;
		Mania.setFromSong(song);
		Conductor.bpm = song != null ? song.bpm : 100;
		if (song != null) Conductor.mapBPMChanges(song);
		else Conductor.bpmChangeMap = [];
		crochet = Conductor.crochet;

		buildStrums();
		buildNoteList();

		hasAudio = false;
		songLength = 180;
		try
		{
			var audioName = song != null ? song.song : folder;
			var inst:Dynamic = Paths.inst(audioName);
			if (inst != null)
			{
				FlxG.sound.playMusic(inst, 0.8, false);
				FlxG.sound.music.pause();
				songLength = FlxG.sound.music.length / 1000;
				hasAudio = true;
				var voices:Array<Dynamic> = [Paths.voices(audioName, 'Player'), Paths.voices(audioName, 'Opponent')];
				if (voices[0] == null && voices[1] == null) voices = [Paths.voices(audioName)];
				for (sound in voices)
					if (sound != null)
					{
						var v = new FlxSound().loadEmbedded(sound);
						FlxG.sound.list.add(v);
						vocals.push(v);
					}
			}
		}
		catch (e:Dynamic) say('No audio: $e');

		// keeps going until the audio ends
		sections = [0.0];
		var end = Conductor.getStep(songLength * 1000) + 16;
		var i = 0;
		while (sections[sections.length - 1] < end)
		{
			var beats:Null<Float> = (song != null && song.notes[i] != null) ? song.notes[i].sectionBeats : null;
			var len:Float = Math.round((beats != null ? beats : 4) * 4);
			sections.push(sections[sections.length - 1] + Math.max(1, len));
			i++;
		}

		chart = new Modchart();
		undo = [];
		redo = [];
		picked = [];
		pickedFx = null;
		time = 0;
		dirty = false;
		redraw = true;
		if (panel != null) drawGrid();
		say('Loaded "$songName"' + (song == null ? ' (no chart)' : '') + (hasAudio ? '' : ' (no audio)'));
	}

	// where this song's scripts go
	function dataDir():String
	{
		var current = Mods.currentModDirectory;
		if (current != null && current.length > 0 && FileSystem.exists(Paths.mods('$current/data/$folder')))
			return Paths.mods('$current/data/$folder/');
		return Paths.mods('data/$folder/');
	}

	function buildStrums()
	{
		strums.clear();
		ghosts.clear();
		defs = [];
		selected = [];
		var middle = ClientPrefs.data.middleScroll;
		var baseX = middle ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X;
		var baseY:Float = ClientPrefs.data.downScroll ? FlxG.height - 150 : 50;
		for (player in 0...2)
		{
			var count = Mania.keysFor(player == 1);
			for (i in 0...count)
			{
				var x = baseX + Mania.centerShift(count, player == 1);
				for (group in [ghosts, strums])
				{
					var s = new StrumNote(x, baseY, i, player);
					s.downScroll = ClientPrefs.data.downScroll;
					if (player == 0 && middle)
						s.x = i < Std.int(count / 2) ? baseX + 310 : 1145 - Mania.widthOf(false) * count;
					group.add(s);
					s.postAddedToGroup();
					if (group == ghosts) s.alpha = 0.25;
					else defs.push(FlxPoint.get(s.x, s.y));
				}
			}
		}
	}

	function buildNoteList()
	{
		noteList = [];
		var song = PlayState.SONG;
		if (song == null) return;
		for (section in song.notes)
			for (n in section.sectionNotes)
			{
				var raw = Std.int(n[1]);
				if (raw < 0) continue;
				var first = section.mustHitSection ? Mania.keyCount : Mania.opponentKeys;
				var second = raw >= first;
				var player = section.mustHitSection != second;
				var data = Std.int(Math.min(second ? raw - first : raw, Mania.keysFor(player) - 1));
				noteList.push({time: n[0], data: data, player: player, lane: player ? Mania.opponentKeys + data : data});
			}
	}

	// steps

	function stepOf(sec:Float):Float
		return Conductor.getStep(sec * 1000);

	function secOf(step:Float):Float
	{
		var c = Conductor.getBPMFromStep(step);
		return (c.songTime + (step - c.stepTime) * c.stepCrochet) / 1000;
	}

	function snapStep(step:Float):Float
		return Math.round(step / SNAPS[snap]) * SNAPS[snap];

	function sectionAt(step:Float):Int
	{
		var i = sections.length - 2;
		while (i > 0 && sections[i] > step + 0.001) i--;
		return i;
	}

	// editing

	function snapshot()
	{
		undo.push(chart.toJson());
		if (undo.length > 100) undo.shift();
		redo = [];
		dirty = true;
		confirmed = false;
	}

	function edited()
	{
		chart.changed();
		redraw = true;
	}

	function history(from:Array<String>, to:Array<String>)
	{
		if (from.length == 0) return;
		to.push(chart.toJson());
		chart.loadJson(from.pop());
		picked = [];
		pickedFx = null;
		dirty = true;
		redraw = true;
	}

	function settle()
	{
		stopAudio();
		time = secOf(snapStep(stepOf(time)));
	}

	function keysAtCursor():Array<ModKey>
		return chart.keys.filter(function(k) return selected.contains(k.lane) && Math.abs(k.t + k.dur - time) < SAME);

	// keyframe ending at the cursor, makes one if there isn't any
	function keyAt(lane:Int):ModKey
	{
		for (k in chart.keys)
			if (k.lane == lane && Math.abs(k.t + k.dur - time) < SAME) return k;
		var start = secOf(stepOf(time) - durSteps);
		// dont cut the last tween
		for (k in chart.keys)
			if (k.lane == lane && k.t + k.dur < time && k.t + k.dur > start) start = k.t + k.dur;
		var s = chart.keyState(lane, time);
		var k:ModKey = {t: start, lane: lane, x: s[0], y: s[1], a: s[2], d: s[3], al: s[4], dur: time - start, ease: easeName};
		chart.keys.push(k);
		return k;
	}

	function editKeys(change:ModKey->Void)
	{
		if (selected.length == 0) return say('Select a strum first (click it, or 1 / 2 / 3).');
		settle();
		snapshot();
		picked = [for (lane in selected) keyAt(lane)];
		pickedFx = null;
		for (k in picked) change(k);
		edited();
	}

	function deleteKeys(list:Array<ModKey>)
	{
		if (list.length == 0) return;
		snapshot();
		for (k in list) chart.keys.remove(k);
		picked = [];
		edited();
		say('Deleted ${list.length} keyframe(s)  (Ctrl+Z undoes)');
	}

	function deleteFx(f:ModFx)
	{
		snapshot();
		chart.fx.remove(f);
		pickedFx = null;
		edited();
		say('Deleted ${f.type} effect  (Ctrl+Z undoes)');
	}

	function deleteSelection()
	{
		if (pickedFx != null) deleteFx(pickedFx);
		else deleteKeys(picked.length > 0 ? picked.copy() : keysAtCursor());
	}

	function targets():Array<ModKey>
		return picked.length > 0 ? picked.copy() : keysAtCursor();

	// keeps the arrival times
	function retime(length:Bool)
	{
		var list = targets();
		if (list.length == 0) return;
		snapshot();
		for (k in list)
		{
			if (length)
			{
				var arrive = k.t + k.dur;
				k.t = secOf(stepOf(arrive) - durSteps);
				k.dur = arrive - k.t;
			}
			else k.ease = easeName;
		}
		edited();
	}

	function addFx(type:String)
	{
		settle();
		snapshot();
		var side = 'all';
		if (selected.length > 0)
		{
			var opp = selected.filter(function(l) return l < Mania.opponentKeys).length;
			if (opp == selected.length) side = 'opponent';
			else if (opp == 0) side = 'player';
		}
		var p:Dynamic = switch (type)
		{
			case 'wave': {axis: 'y', amp: 50, period: crochet * 2 / 1000, phase: 0.5};
			case 'scroll': {crossTime: 3.0, left: -120, right: 1300, mirror: true};
			default: {speed: 4.0, turn: 0.5, size: 55};
		}
		pickedFx = {type: type, from: time, to: 0.0, side: side, p: p};
		chart.fx.push(pickedFx);
		picked = [];
		paramIndex = 0;
		edited();
		say('Added $type on $side strums');
	}

	function paramNames(f:ModFx):Array<String>
		return switch (f.type)
		{
			case 'wave': ['amp', 'period', 'phase', 'axis'];
			case 'scroll': ['crossTime', 'left', 'right', 'mirror'];
			default: ['speed', 'turn', 'size'];
		}

	function changeParam(dir:Int)
	{
		var f = pickedFx;
		snapshot();
		var names = paramNames(f);
		var name = names[paramIndex % names.length];
		var v:Dynamic = Reflect.field(f.p, name);
		var step = switch (name)
		{
			case 'amp' | 'left' | 'right' | 'size': 10.0;
			case 'speed': 0.5;
			default: 0.1;
		}
		if (FlxG.keys.pressed.SHIFT) step *= 5;
		if (name == 'axis') v = v == 'x' ? 'y' : 'x';
		else if (name == 'mirror') v = v != true;
		else
		{
			v = round((v == null ? 0.0 : (v : Float)) + step * dir);
			if (name == 'period' || name == 'crossTime') v = Math.max(0.05, v);
		}
		Reflect.setField(f.p, name, v);
		edited();
	}

	// files

	function openChart()
	{
		if (!confirm()) return;
		var typed = input.text.trim();
		var path = dataDir() + 'modchart.json';
		if (!FileSystem.exists(path)) path = dataDir() + 'modchart.lua';
		if (typed.endsWith('.lua') || typed.endsWith('.json'))
		{
			path = typed;
			if (!FileSystem.exists(path)) path = Paths.mods('data/' + typed);
		}
		if (!FileSystem.exists(path)) return say('No modchart found for "$songName"');
		try
		{
			var raw = File.getContent(path);
			var before = chart.toJson();
			if (path.endsWith('.json')) chart.loadJson(raw);
			else if (chart.importLua(raw) == 0)
				return say('That Lua has no noteTween keyframes the editor can read.');
			undo.push(before);
			redo = [];
			picked = [];
			pickedFx = null;
			dirty = false;
			redraw = true;
			say('Opened $path');
		}
		catch (e:Dynamic) say('Open failed: $e');
	}

	function save()
	{
		if (songName.length == 0) return say('Load a song first.');
		try
		{
			var dir = dataDir();
			if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
			var json = dir + 'modchart.json';
			var lua = dir + 'modchart.lua';
			if (FileSystem.exists(json)) File.saveContent(json + '.bak', File.getContent(json));
			if (FileSystem.exists(lua))
			{
				var old = File.getContent(lua);
				// dont overwrite hand written scripts, people get pissed
				if (old.indexOf('Ruby Engine Modchart Editor') < 0)
					File.saveContent(lua + '.' + Std.int(Date.now().getTime() / 1000) + '.bak', old);
			}
			File.saveContent(json, chart.toJson());
			File.saveContent(lua, chart.toLua());
			dirty = false;
			say('Saved $lua');
		}
		catch (e:Dynamic) say('Save failed: $e');
	}

	// uses a temp file
	function playtest()
	{
		if (PlayState.SONG == null) return say('Playtest needs a chart for this song.');
		var temp = Sys.getEnv('TEMP');
		var path = (temp != null ? temp : '.') + '/ruby_modchart_preview.lua';
		try File.saveContent(path, chart.toLua())
		catch (e:Dynamic) return say('Playtest failed: $e');
		stopAudio();
		stash = {json: chart.toJson(), time: time, dirty: dirty, undo: undo};
		leaving = true;
		Modchart.preview = path;
		PlayState.isStoryMode = false;
		PlayState.chartingMode = true;
		PlayState.startOnTime = Math.max(0, time * 1000);
		FlxG.mouse.visible = false;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	// transport

	function stopAudio()
	{
		playing = false;
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		for (v in vocals) v.pause();
	}

	function seek(to:Float)
	{
		stopAudio();
		time = Math.max(-crochet * 5 / 1000, Math.min(songLength, to));
		picked = [];
		redraw = true;
	}

	function seekSteps(amount:Float)
		seek(secOf(snapStep(stepOf(time)) + amount));

	function updateClock(elapsed:Float)
	{
		if (!playing) return;
		var music = FlxG.sound.music;
		if (hasAudio && time >= 0)
		{
			if (!music.playing)
			{
				if (time >= songLength - 0.1) return stopAudio();
				music.play(true, time * 1000);
				for (v in vocals) v.play(true, time * 1000);
			}
			time = music.time / 1000;
		}
		else time += elapsed;
		if (time >= songLength) stopAudio();
	}

	function cycleSnap(dir:Int)
	{
		snap = (snap + dir + SNAPS.length) % SNAPS.length;
		redraw = true;
		refreshButtons();
	}

	function cycleGrid()
	{
		grid = (grid + 1) % GRIDS.length;
		drawGrid();
		refreshButtons();
	}

	function refreshButtons()
	{
		snapButton.text = 'Snap ' + SNAPS[snap] + 'st';
		gridButton.text = GRIDS[grid] == 0 ? 'Grid off' : 'Grid ${GRIDS[grid]}px';
	}

	function drawGrid()
	{
		var g = gridSprite.pixels;
		g.fillRect(g.rect, 0);
		var size = GRIDS[grid];
		if (size > 0 && defs.length > 0)
		{
			var x = defs[0].x % size;
			while (x < FlxG.width) { g.fillRect(new Rectangle(x, 0, 1, FlxG.height), 0x18FFFFFF); x += size; }
			var y = defs[0].y % size;
			while (y < FlxG.height) { g.fillRect(new Rectangle(0, y, FlxG.width, 1), 0x18FFFFFF); y += size; }
		}
		gridSprite.dirty = true;
	}

	// tween picker

	function buildPicker()
	{
		function item(x:Float, y:Float, name:String)
		{
			var t = text(x, y, 190, 16);
			t.text = name;
			add(t);
			picker.push(t);
			pickerItems.push({t: t, ease: name});
		}
		var back = new FlxSprite(320, 200).makeGraphic(640, 340, 0xF0101018);
		add(back);
		picker.push(back);
		item(340, 212, 'linear');
		for (row in 0...Modchart.FAMILIES.length)
		{
			var modes = ['In', 'Out', 'InOut'];
			for (col in 0...3)
				item(340 + col * 205, 244 + row * 24, Modchart.FAMILIES[row] + modes[col]);
		}
		for (s in picker) s.visible = false;
	}

	function togglePicker()
	{
		var show = !picker[0].visible;
		for (s in picker) s.visible = show;
		for (i in pickerItems) i.t.color = i.ease == easeName ? FlxColor.YELLOW : FlxColor.WHITE;
	}

	// update

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;
		updateClock(elapsed);
		if (!input.hasFocus)
		{
			keyboard();
			if (leaving) return;
		}
		else if (FlxG.keys.justPressed.ENTER) input.hasFocus = false;
		mouse();
		Conductor.songPosition = time * 1000;
		updateStrums();
		updateNotes();
		updateTimeline();
		updateText();
	}

	function keyboard()
	{
		var k = FlxG.keys.justPressed;
		var shift = FlxG.keys.pressed.SHIFT;

		if (k.ESCAPE)
		{
			if (picker[0].visible) return togglePicker();
			if (!confirm()) return;
			leaving = true;
			stopAudio();
			FlxG.mouse.visible = false;
			MusicBeatState.switchState(new MasterEditorMenu());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
			return;
		}
		if (FlxG.keys.pressed.CONTROL)
		{
			if (k.S) save();
			else if (k.O) openChart();
			else if (k.Z) history(undo, redo);
			else if (k.Y) history(redo, undo);
			else if (k.N)
			{
				snapshot();
				chart.keys = [];
				chart.fx = [];
				picked = [];
				pickedFx = null;
				edited();
			}
			return;
		}

		if (k.SPACE)
		{
			if (playing) settle();
			else
			{
				playing = true;
				picked = [];
			}
			redraw = true;
		}
		if (k.ENTER) return playtest();
		if (k.F1) help.visible = !help.visible;
		if (k.H)
		{
			showUI = !showUI;
			for (s in ui) s.visible = s.active = showUI;
			redraw = true;
		}
		if (k.T) togglePicker();
		if (k.G) cycleGrid();
		if (k.LEFT) seekSteps(-SNAPS[snap]);
		if (k.RIGHT) seekSteps(SNAPS[snap]);
		if (FlxG.mouse.wheel != 0) seekSteps(FlxG.mouse.wheel > 0 ? -SNAPS[snap] : SNAPS[snap]);
		if (k.PAGEUP) seek(secOf(sections[Std.int(Math.max(0, sectionAt(stepOf(time) - 0.01)))]));
		if (k.PAGEDOWN) seek(secOf(sections[sectionAt(stepOf(time)) + 1]));
		if (k.HOME) seek(0);
		if (k.UP) cycleSnap(-1);
		if (k.DOWN) cycleSnap(1);
		if (k.MINUS) { zoom = Std.int(Math.min(ZOOMS.length - 1, zoom + 1)); redraw = true; }
		if (k.PLUS) { zoom = Std.int(Math.max(0, zoom - 1)); redraw = true; }

		var opp = Mania.opponentKeys;
		if (k.ONE) selected = [for (i in 0...opp) i];
		if (k.TWO) selected = [for (i in opp...strums.length) i];
		if (k.THREE) selected = [for (i in 0...strums.length) i];

		var move = shift || GRIDS[grid] == 0 ? 1 : GRIDS[grid];
		var down = ClientPrefs.data.downScroll ? -1 : 1;
		if (k.A) editKeys(function(key) key.x -= move);
		if (k.D) editKeys(function(key) key.x += move);
		if (k.W) editKeys(function(key) key.y -= move * down);
		if (k.S) editKeys(function(key) key.y += move * down);
		if (k.Q) editKeys(function(key) key.a -= shift ? 45 : 5);
		if (k.E) editKeys(function(key) key.a += shift ? 45 : 5);
		if (k.Z) editKeys(function(key) key.d -= shift ? 90 : 15);
		if (k.X) editKeys(function(key) key.d += shift ? 90 : 15);
		if (k.C) editKeys(function(key) key.al = round(Math.max(0, key.al - 0.1)));
		if (k.V) editKeys(function(key) key.al = round(Math.min(1, key.al + 0.1)));
		if (k.K) editKeys(function(key) {});
		if (k.R) editKeys(function(key) { key.x = key.y = key.a = 0; key.d = 90; key.al = 1; });

		if (k.LBRACKET || k.RBRACKET)
		{
			durSteps = Math.max(0, durSteps + (k.RBRACKET ? SNAPS[snap] : -SNAPS[snap]));
			retime(true);
		}
		if (k.DELETE || k.BACKSPACE) deleteSelection();

		var f = pickedFx;
		if (f != null)
		{
			if (k.N) paramIndex = (paramIndex + 1) % paramNames(f).length;
			if (k.PERIOD) changeParam(1);
			if (k.COMMA) changeParam(-1);
			if (k.I) { snapshot(); f.from = time; edited(); }
			if (k.O) { snapshot(); f.to = time; edited(); }
			if (k.P) { snapshot(); f.side = f.side == 'all' ? 'opponent' : (f.side == 'opponent' ? 'player' : 'all'); edited(); }
		}
	}

	// mouse

	function xOfStep(step:Float):Float
		return PX + LABEL + (step - pageStart) / pageSteps * (PW - LABEL);

	function stepOfX(x:Float):Float
		return pageStart + (x - PX - LABEL) / (PW - LABEL) * pageSteps;

	function strumUnder(mx:Float, my:Float):Int
	{
		var hit = -1;
		for (i in 0...strums.length)
		{
			var mid = strums.members[i].getMidpoint();
			var half = Mania.widthOf(i >= Mania.opponentKeys) / 2;
			if (Math.abs(mid.x - mx) <= half && Math.abs(mid.y - my) <= half) hit = i;
			mid.put();
		}
		return hit;
	}

	function mouse()
	{
		var mx = FlxG.mouse.screenX;
		var my = FlxG.mouse.screenY;
		var left = FlxG.mouse.justPressed;
		var right = FlxG.mouse.justPressedRight;

		if (picker[0].visible)
		{
			if (left && my >= 32)
			{
				for (i in pickerItems)
					if (mx >= i.t.x && mx < i.t.x + 190 && my >= i.t.y && my < i.t.y + 22)
					{
						easeName = i.ease;
						retime(false);
						say('Tween: $easeName');
					}
				togglePicker();
			}
			return;
		}

		if (left || right)
		{
			if (showUI && my < 32) return;
			input.hasFocus = false;
			if (showUI && my >= panelY && my < panelY + panelH) timelineClick(mx, my, right);
			else strumClick(mx, my, right);
		}
		if (drag != '' && FlxG.mouse.pressed) dragUpdate(mx, my);
		if (FlxG.mouse.justReleased) drag = '';
	}

	function strumClick(mx:Float, my:Float, right:Bool)
	{
		var hit = strumUnder(mx, my);
		var add = FlxG.keys.pressed.SHIFT || FlxG.keys.pressed.CONTROL;
		if (hit < 0)
		{
			if (!add && !right) selected = [];
			picked = [];
			redraw = true;
			return;
		}
		if (right)
		{
			settle();
			if (!selected.contains(hit)) selected = [hit];
			var list = keysAtCursor();
			if (list.length == 0) say('No keyframe on this step. Right click its block in the timeline.');
			else deleteKeys(list);
			return;
		}
		if (add && selected.contains(hit))
		{
			selected.remove(hit);
			return;
		}
		if (add) selected.push(hit);
		else if (!selected.contains(hit)) selected = [hit];
		settle();
		pickedFx = null;
		picked = keysAtCursor();
		redraw = true;
		drag = 'strum';
		dragLane = hit;
		dragMoved = false;
		dragStart.set(mx, my);
	}

	function timelineClick(mx:Float, my:Float, right:Bool)
	{
		var step = stepOfX(mx);
		var sec = secOf(step);
		var add = FlxG.keys.pressed.SHIFT || FlxG.keys.pressed.CONTROL;
		var local = my - panelY;
		if (local < RULER)
		{
			drag = 'scrub';
			seek(secOf(snapStep(step)));
			return;
		}
		if (local < RULER + FXH)
		{
			var hits = chart.fx.filter(function(f) return sec >= f.from && (f.to <= f.from || sec < f.to));
			if (hits.length == 0) pickedFx = null;
			else if (right) return deleteFx(hits[hits.length - 1]);
			else pickedFx = hits[(hits.indexOf(pickedFx) + 1) % hits.length];
			picked = [];
			paramIndex = 0;
			redraw = true;
			return;
		}
		var lane = Std.int((local - RULER - FXH) / rowH);
		if (lane >= strums.length) return;
		var hit:ModKey = null;
		for (k in chart.keys)
			if (k.lane == lane && mx >= xOfStep(stepOf(k.t)) - 3 && mx <= xOfStep(stepOf(k.t + k.dur)) + 5) hit = k;

		pickedFx = null;
		if (hit == null)
		{
			if (!right)
			{
				selected = [lane];
				seek(secOf(snapStep(step)));
			}
			return;
		}
		if (right) return deleteKeys(picked.contains(hit) ? picked.copy() : [hit]);

		stopAudio();
		if (add)
		{
			if (picked.contains(hit)) picked.remove(hit);
			else picked.push(hit);
		}
		else if (!picked.contains(hit)) picked = [hit];
		selected = [for (k in picked) k.lane];
		time = hit.t + hit.dur;
		easeName = hit.ease;
		durSteps = round(stepOf(hit.t + hit.dur) - stepOf(hit.t));
		redraw = true;

		var x0 = xOfStep(stepOf(hit.t));
		drag = (xOfStep(stepOf(time)) - x0 > 10 && mx < x0 + 5) ? 'resize' : 'move';
		dragMoved = false;
		dragStart.set(mx, my);
		dragKeys = [for (k in picked) {k: k, x: k.x, y: k.y, from: stepOf(k.t), to: stepOf(k.t + k.dur)}];
		if (drag == 'resize') dragKeys = dragKeys.filter(function(d) return d.k == hit);
	}

	// snap to grid or ghosts
	function snapOffset(lane:Int, x:Float, y:Float):FlxPoint
	{
		var result = FlxPoint.get(Math.round(x), Math.round(y));
		if (FlxG.keys.pressed.SHIFT) return result;
		var size = GRIDS[grid];
		if (size > 0) result.set(Math.round(x / size) * size, Math.round(y / size) * size);
		var best = 28.0;
		var down = ClientPrefs.data.downScroll ? -1 : 1;
		for (d in defs)
		{
			var gx = d.x - defs[lane].x;
			var gy = (d.y - defs[lane].y) * down;
			var dist = Math.sqrt((x - gx) * (x - gx) + (y - gy) * (y - gy));
			if (dist < best)
			{
				best = dist;
				result.set(gx, gy);
			}
		}
		return result;
	}

	function dragUpdate(mx:Float, my:Float)
	{
		if (drag == 'scrub')
		{
			var t = secOf(snapStep(stepOfX(Math.max(PX + LABEL, Math.min(PX + PW - 1, mx)))));
			if (Math.abs(t - time) > 0.001) seek(t);
			return;
		}
		var dx = mx - dragStart.x;
		var dy = my - dragStart.y;
		if (!dragMoved)
		{
			if (Math.abs(dx) + Math.abs(dy) <= 4) return;
			dragMoved = true;
			snapshot();
			if (drag == 'strum')
			{
				dragKeys = [for (lane in selected) { var k = keyAt(lane); {k: k, x: k.x, y: k.y, from: 0.0, to: 0.0}; }];
				picked = [for (d in dragKeys) d.k];
				edited();
			}
		}

		if (drag == 'strum')
		{
			var down = ClientPrefs.data.downScroll ? -1 : 1;
			var main = dragKeys[0];
			for (d in dragKeys) if (d.k.lane == dragLane) main = d;
			var to = snapOffset(dragLane, main.x + dx, main.y + dy * down);
			var mx2 = to.x - main.x;
			var my2 = to.y - main.y;
			for (d in dragKeys)
			{
				d.k.x = d.x + mx2;
				d.k.y = d.y + my2;
			}
			to.put();
			return;
		}

		var delta = dx / (PW - LABEL) * pageSteps;
		for (d in dragKeys)
		{
			var from = d.from;
			var to = d.to;
			if (drag == 'move')
			{
				to = snapStep(d.to + delta);
				from = to - (d.to - d.from);
			}
			else from = Math.min(to, snapStep(d.from + delta));
			d.k.t = secOf(from);
			d.k.dur = secOf(to) - d.k.t;
		}
		if (dragKeys.length > 0)
		{
			time = dragKeys[0].k.t + dragKeys[0].k.dur;
			durSteps = round(stepOf(time) - stepOf(dragKeys[0].k.t));
		}
		edited();
	}

	// drawing

	function updateStrums()
	{
		var down = ClientPrefs.data.downScroll;
		for (i in 0...strums.length)
		{
			var s = strums.members[i];
			var st = chart.stateAt(i, time, defs[i].x, defs[i].y, Mania.opponentKeys, down);
			s.setPosition(st.x, st.y);
			s.angle = st.angle;
			s.direction = st.dir;
			s.alpha = st.alpha;
			s.color = selected.contains(i) ? 0xFF55FF88 : FlxColor.WHITE;
			ghosts.members[i].color = s.color;
		}
	}

	function updateNotes()
	{
		if (PlayState.SONG == null) return;
		var now = time * 1000;
		var speed = PlayState.SONG.speed;
		var ahead = 1600 / Math.max(0.1, speed);
		noteGroup.forEach(function(n) n.visible = false);
		for (i in 0...noteList.length)
		{
			var data = noteList[i];
			if (data.time < now || data.time > now + ahead) continue;
			var note = noteSprites.get(i);
			if (note == null)
			{
				Mania.buildPlayerSide = data.player;
				note = new Note(data.time, data.data, null, false, true);
				noteSprites.set(i, note);
				noteGroup.add(note);
			}
			note.visible = true;
			note.followStrumNote(strums.members[data.lane], crochet, speed);
		}
	}

	// whole sections so it doesn't move around
	function updateTimeline()
	{
		var step = stepOf(time);
		var per = ZOOMS[zoom];
		var first = Std.int(sectionAt(step) / per) * per;
		var last = Std.int(Math.min(sections.length - 1, first + per));
		var start = step < 0 ? -16.0 : sections[first];
		var length = step < 0 ? 16.0 * per : sections[last] - sections[first];
		// no page flips while dragging
		if ((drag == '' || drag == 'scrub') && (start != pageStart || length != pageSteps))
		{
			pageStart = start;
			pageSteps = length;
			redraw = true;
		}
		if (redraw && showUI) drawTimeline();
		playhead.x = xOfStep(step) - 1;
		playhead.visible = showUI && step >= pageStart && step <= pageStart + pageSteps;
	}

	function box(x0:Float, y:Float, x1:Float, h:Float, color:FlxColor)
	{
		x0 = Math.max(LABEL, x0 - PX);
		x1 = Math.min(PW, x1 - PX);
		if (x1 > x0) panel.pixels.fillRect(new Rectangle(x0, y, x1 - x0, h), color);
	}

	function drawTimeline()
	{
		redraw = false;
		var g = panel.pixels;
		g.fillRect(g.rect, 0xF0101016);
		for (t in labels) t.visible = false;
		var used = 0;
		function label(x:Float, y:Float, value:String, color:FlxColor)
		{
			if (used >= labels.length) return;
			var t = labels[used++];
			t.setPosition(x, panelY + y);
			t.text = value;
			t.color = color;
			t.visible = true;
		}

		var opp = Mania.opponentKeys;
		label(PX + 2, RULER + 1, 'FX', FlxColor.GRAY);
		for (lane in 0...strums.length)
		{
			var y = RULER + FXH + lane * rowH;
			if (lane % 2 == 0) g.fillRect(new Rectangle(LABEL, y, PW - LABEL, rowH), 0xFF1A1A24);
			if (lane == opp) g.fillRect(new Rectangle(0, y, PW, 1), FlxColor.WHITE);
			label(PX + 2, y + (rowH - 12) / 2, lane < opp ? 'OPP ${lane + 1}' : 'PLR ${lane - opp + 1}', FlxColor.GRAY);
		}

		// step lines: bright on sections, medium on beats
		var every = pageSteps <= 20 ? 1 : (pageSteps <= 40 ? 2 : (pageSteps <= 80 ? 4 : 16));
		var step = Math.ceil(pageStart);
		while (step < pageStart + pageSteps)
		{
			var sec = step < 0 ? -1 : sectionAt(step);
			var inside = Std.int(step - (sec < 0 ? -16 : sections[sec]));
			var color:FlxColor = inside == 0 ? 0xFFDDDDDD : (inside % 4 == 0 ? 0xFF666677 : 0xFF2E2E3A);
			box(xOfStep(step), 0, xOfStep(step) + 1, panelH, color);
			if (inside % every == 0)
				label(xOfStep(step) + 1, 2, inside == 0 ? (sec < 0 ? 'IN' : 'S${sec + 1}') : '$inside', inside == 0 ? FlxColor.YELLOW : FlxColor.WHITE);
			step++;
		}

		for (f in chart.fx)
		{
			var x0 = xOfStep(stepOf(f.from));
			var x1 = f.to > f.from ? xOfStep(stepOf(f.to)) : PX + PW;
			box(x0, RULER + 2, x1, FXH - 4, f == pickedFx ? 0xFFFFDD55 : 0xFFAA66DD);
			box(x0, RULER, x0 + 2, FXH, FlxColor.WHITE);
		}
		for (k in chart.keys)
		{
			var y = RULER + FXH + k.lane * rowH;
			var x0 = xOfStep(stepOf(k.t));
			var x1 = xOfStep(stepOf(k.t + k.dur));
			var on = picked.contains(k);
			box(x0, y + 2, x1, rowH - 4, on ? 0xFFBBA033 : 0xFF2F7799);
			box(x1 - 3, y + 1, x1 + 4, rowH - 2, on ? 0xFFFFEE66 : 0xFF66DDFF);
		}
		panel.dirty = true;
	}

	static function round(v:Float):Float
		return Math.round(v * 1000) / 1000;

	function updateText()
	{
		var step = stepOf(time);
		var sec = step < 0 ? -1 : sectionAt(step);
		var where = sec < 0 ? 'countdown ${round(step)}' : 'section ${sec + 1}  step ${round(step - sections[sec])}';
		var line = '$songName   $where   ${round(time)}s   |   tween $easeName, ${durSteps} steps' + (dirty ? '   *unsaved*' : '') + '\n';
		var f = pickedFx;
		if (f != null)
		{
			var names = paramNames(f);
			line += '${f.type} (${f.side}):  '
				+ [for (i in 0...names.length) (i == paramIndex % names.length ? '>' : '') + names[i] + ' ' + Reflect.field(f.p, names[i])].join('   ');
		}
		else if (selected.length > 0)
		{
			var s = chart.keyState(selected[0], time);
			line += 'strum ${selected[0] + 1}:  x ${round(s[0])}  y ${round(s[1])}  angle ${round(s[2])}  dir ${round(s[3])}  alpha ${round(s[4])}';
		}
		else line += 'F1 controls';
		status.text = line;
	}

	override function destroy()
	{
		for (v in vocals) { v.stop(); FlxG.sound.list.remove(v, true); }
		ClientPrefs.toggleVolumeKeys(true);
		super.destroy();
	}
}
