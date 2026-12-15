package backend;

import flixel.input.keyboard.FlxKey;
import objects.Note;

/**
 * Extra Keys, 1 to 30 keys per side (yes thirty, we are insane)
 *
 * Each key count gets its own lanes and binds ("ek<K>_<lane>"), 4K just uses the classic ones.
 * Charts use SONG.keyCount (default 4), noteData 0...K-1 is the section's main side
 * and K...2K-1 is the other one.
**/
class Mania
{
	public static inline var MIN_KEYS:Int = 1;
	public static inline var MAX_KEYS:Int = 30;
	public static inline var BASE_WIDTH:Float = 160 * 0.7;
	public static inline var SIDE_BUDGET:Float = 600; // pixels each side can use

	public static var keyCount:Int = 4;
	// opponent key count, can be different (like Triple Trouble)
	public static var opponentKeys:Int = 4;
	public static var noteScale:Float = 1;
	public static var noteScaleOpp:Float = 1;

	public static inline function scaleOf(player:Bool):Float
		return player ? noteScale : noteScaleOpp;

	public static inline function widthOf(player:Bool):Float
		return BASE_WIDTH * scaleOf(player);
	// left / down / up / right / circle / rombus
	public static var shapes:Array<String> = ['left', 'down', 'up', 'right'];
	public static var shapesOpp:Array<String> = ['left', 'down', 'up', 'right'];

	// set this BEFORE making a Note or shit breaks
	public static var buildPlayerSide:Bool = true;

	public static inline function keysFor(player:Bool):Int
		return player ? keyCount : opponentKeys;

	// 30K layout: top, home and bottom row
	public static final LAYOUT_30:Array<FlxKey> = [
		Q, W, E, R, T, Y, U, I, O, P,
		A, S, D, F, G, H, J, K, L, SEMICOLON,
		Z, X, C, V, B, N, M, COMMA, PERIOD, SLASH
	];

	// colors for circle and rombus
	static final extraRGB:Array<Array<FlxColor>> = [
		[0xFFFFE23D, 0xFFFFFFFF, 0xFF6B5600],
		[0xFFFF8F3F, 0xFFFFFFFF, 0xFF6B2E00]
	];
	static final extraRGBPixel:Array<Array<FlxColor>> = [
		[0xFFFFEE70, 0xFFFFFFF0, 0xFF5A4A00],
		[0xFFFFA870, 0xFFFFF8F0, 0xFF5C2800]
	];

	public static function clampKeys(k:Int):Int
		return Std.int(Math.max(MIN_KEYS, Math.min(MAX_KEYS, k)));

	// call this before making any Notes/StrumNotes
	public static function setKeyCount(k:Int, opponent:Int = -1):Void
	{
		k = clampKeys(k);
		opponent = opponent < 0 ? k : clampKeys(opponent);
		keyCount = k;
		opponentKeys = opponent;
		shapes = shapesFor(k);
		shapesOpp = shapesFor(opponent);
		noteScale = scaleFor(k);
		noteScaleOpp = scaleFor(opponent);
		Note.swagWidth = BASE_WIDTH * noteScale;
		Note.swagWidthOpp = BASE_WIDTH * noteScaleOpp;
		Note.globalRgbShaders = [];
	}

	public static inline function reset():Void
		setKeyCount(4);

	public static function scaleFor(k:Int):Float
		return Math.min(1, SIDE_BUDGET / (k * BASE_WIDTH));

	public static function keysOf(song:Dynamic):Int
	{
		var k:Dynamic = (song != null) ? Reflect.field(song, 'keyCount') : null;
		return (k == null) ? 4 : clampKeys(Std.int(k));
	}

	public static function opponentKeysOf(song:Dynamic):Int
	{
		var k:Dynamic = (song != null) ? Reflect.field(song, 'opponentKeyCount') : null;
		return (k == null) ? keysOf(song) : clampKeys(Std.int(k));
	}

	public static inline function setFromSong(song:Dynamic):Void
		setKeyCount(keysOf(song), opponentKeysOf(song));

	// shapes

	public static function shapesFor(k:Int):Array<String>
	{
		switch(k)
		{
			case 1: return ['circle'];
			case 2: return ['left', 'right'];
			case 3: return ['left', 'circle', 'right'];
			case 4: return ['left', 'down', 'up', 'right'];
			case 5: return ['left', 'down', 'circle', 'up', 'right'];
			case 6: return ['left', 'up', 'right', 'left', 'down', 'right'];
			case 7: return ['left', 'up', 'right', 'circle', 'left', 'down', 'right'];
			case 8: return ['left', 'down', 'up', 'right', 'left', 'down', 'up', 'right'];
			case 9: return ['left', 'down', 'up', 'right', 'circle', 'left', 'down', 'up', 'right'];
		}
		var cycle:Array<String> = ['left', 'down', 'up', 'right', 'circle', 'rombus'];
		return [for (i in 0...k) cycle[i % cycle.length]];
	}

	public static function shapeOf(lane:Int, player:Bool = true):String
	{
		var list:Array<String> = player ? shapes : shapesOpp;
		return list[Std.int(Math.abs(lane)) % list.length];
	}

	// animation name on the note sheet
	public static function colorName(lane:Int, player:Bool = true):String
	{
		var shape:String = shapeOf(lane, player);
		return switch(shape)
		{
			case 'left': 'purple';
			case 'down': 'blue';
			case 'up': 'green';
			case 'right': 'red';
			default: shape; // circle / rombus
		}
	}

	// 0-3 = left, down, up, right (pixel sheets, splashes, sing anims)
	public static function direction(lane:Int, player:Bool = true):Int
	{
		return switch(shapeOf(lane, player))
		{
			case 'left': 0;
			case 'down': 1;
			case 'up': 2;
			case 'right': 3;
			case 'circle': 2;
			default: 1; // rombus
		}
	}

	/** 0-3 arrows, 4 circle, 5 rombus */
	public static function colorIndex(lane:Int, player:Bool = true):Int
	{
		return switch(shapeOf(lane, player))
		{
			case 'left': 0;
			case 'down': 1;
			case 'up': 2;
			case 'right': 3;
			case 'circle': 4;
			default: 5;
		}
	}

	// Shaggy mod 9K colors for lanes 6-9
	static final shaggy9:Array<FlxColor> = [0xFFFFE438, 0xFF9B3DE0, 0xFFC4263F, 0xFF3E5CC8];

	static function derive(fill:FlxColor):Array<FlxColor>
	{
		var outline:FlxColor = FlxColor.fromHSB(fill.hue, fill.saturation, fill.brightness * 0.33);
		return [fill, FlxColor.WHITE, outline];
	}

	// default [fill, highlight, outline] of a lane
	public static function defaultColor(k:Int, lane:Int, pixel:Bool):Array<FlxColor>
	{
		var base:Array<Array<FlxColor>> = pixel ? ClientPrefs.defaultData.arrowRGBPixel : ClientPrefs.defaultData.arrowRGB;
		if(k == 4) return base[lane % 4].copy();
		if(k == 9 && lane >= 5) return derive(shaggy9[lane - 5]);

		var shape:String = shapes_of(k)[lane % k];
		return switch(shape)
		{
			case 'left': base[0].copy();
			case 'down': base[1].copy();
			case 'up': base[2].copy();
			case 'right': base[3].copy();
			case 'circle': [FlxColor.WHITE, FlxColor.WHITE, 0xFF4D4D4D];
			default: derive(0xFFFFE438); // rombus
		}
	}

	static inline function shapes_of(k:Int):Array<String>
		return shapesFor(k);

	public static function colors(k:Int, pixel:Bool):Array<Array<FlxColor>>
	{
		if(k == 4) return pixel ? ClientPrefs.data.arrowRGBPixel : ClientPrefs.data.arrowRGB;

		var key:String = k + (pixel ? 'p' : '');
		var map:Map<String, Array<Array<FlxColor>>> = ClientPrefs.data.arrowRGBEK;
		var arr:Array<Array<FlxColor>> = map.get(key);
		if(arr == null || arr.length != k)
		{
			arr = [for (i in 0...k) defaultColor(k, i, pixel)];
			map.set(key, arr);
		}
		return arr;
	}

	public static function rgb(lane:Int, pixel:Bool, player:Bool = true):Array<FlxColor>
	{
		var arr:Array<Array<FlxColor>> = colors(keysFor(player), pixel);
		return arr[Std.int(Math.abs(lane)) % arr.length];
	}

	// each side gets its own slots
	public static inline function shaderSlot(lane:Int, player:Bool = true):Int
		return lane + (player ? 0 : MAX_KEYS);

	// binds

	// which keys of a row get used for n lanes, hands split at 5
	static function rowPick(n:Int):Array<Int>
	{
		if(n >= 10) return [for (i in 0...10) i];
		var m:Int = Std.int(n / 2);
		var out:Array<Int> = [for (i in (4 - m)...4) i];
		if(n % 2 == 1) out.push(4);
		for (i in 0...m) out.push(6 + i);
		return out;
	}

	// which of the 30 slots a key count uses
	public static function slotsFor(k:Int):Array<Int>
	{
		var counts:Array<Int>;
		if(k <= 10) counts = [0, k, 0];
		else if(k <= 20)
		{
			var top:Int = Std.int(k / 2);
			counts = [top, k - top, 0];
		}
		else
		{
			var base:Int = Std.int(k / 3);
			var rem:Int = k % 3;
			counts = [base + (rem >= 2 ? 1 : 0), base + (rem >= 1 ? 1 : 0), base];
		}

		var out:Array<Int> = [];
		for (row in 0...3)
			for (i in rowPick(counts[row]))
				out.push(row * 10 + i);
		return out;
	}

	public static function bindName(k:Int, lane:Int):String
	{
		if(k == 4) return ['note_left', 'note_down', 'note_up', 'note_right'][lane];
		return 'ek' + k + '_' + lane;
	}

	public static function bindNames(k:Int):Array<String>
		return [for (i in 0...k) bindName(k, i)];

	// default keys, "_" is space
	static final DEFAULT_KEYS:Array<String> = [
		null,
		'_',                          // 1
		'DK',                         // 2
		'D_K',                        // 3
		null,                         // 4 (classic binds)
		'DF_JK',                      // 5
		'SDFJKL',                     // 6
		'SDF_JKL',                    // 7
		'ASDFJKL;',                   // 8
		'ASDF_JKL;',                  // 9
		'ASDFGHJKL;',                 // 10
		'ASDFG_HJKL;',                // 11
		'QWERFGHJUIOP',               // 12
		'QWERFG_HJUIOP',              // 13
		'QWERDFGHJKUIOP',             // 14
		'QWERUIOPSDF_JKL',            // 15
		'QWERUIOPASDFJKL;',           // 16
		'QWERUIOPASDF_JKL;',          // 17
		'QWERTYUIOPASDFJKL;',         // 18
		'QWERTYUIOPASDF_JKL;',        // 19
		'QWERTYUIOPASDFGHJKL;',       // 20
		'QWERTYUIOP_ASDFGHJKL;',      // 21
		'QWERTYUIOPVNASDFGHJKL;',     // 22
		'QWERTYUIOPV_NASDFGHJKL;',    // 23
		'QWERTYUIOPVBNMASDFGHJKL;',   // 24
		'QWERTYUIOPCV_NMASDFGHJKL;',  // 25
		'QWERTYUIOPASDFGHJKL;CVBNM,', // 26
		'QWERTYUIOPASDFGHJKL;ZXCVBNM', // 27
		'QWERTYUIOPASDFGHJKL;ZXCVBNM,', // 28
		'QWERTYUIOPASDFGHJKL;ZXCVBNM,.', // 29
		'QWERTYUIOPASDFGHJKL;ZXCVBNM,./' // 30
	];

	static function charToKey(c:String):FlxKey
	{
		return switch(c)
		{
			case '_': SPACE;
			case ';': SEMICOLON;
			case ',': COMMA;
			case '.': PERIOD;
			case '/': SLASH;
			default: FlxKey.fromString(c.toUpperCase());
		}
	}

	public static function defaultKey(k:Int, lane:Int):FlxKey
	{
		var layout:String = (k >= 0 && k < DEFAULT_KEYS.length) ? DEFAULT_KEYS[k] : null;
		if(layout != null && layout.length == k) return charToKey(layout.charAt(lane));
		return LAYOUT_30[slotsFor(k)[lane]]; // fallback
	}

	public static function addDefaultBinds(map:Map<String, Array<FlxKey>>):Map<String, Array<FlxKey>>
	{
		for (k in MIN_KEYS...(MAX_KEYS + 1))
		{
			if(k == 4) continue;
			for (lane in 0...k)
				map.set(bindName(k, lane), [defaultKey(k, lane), NONE]);
		}
		return map;
	}

	// true if `control` shares a key with a lane
	public static function bindConflicts(control:String, laneBinds:Array<String>):Bool
	{
		var binds = ClientPrefs.keyBinds;
		var mine:Array<FlxKey> = binds.get(control);
		if(mine == null) return false;
		for (name in laneBinds)
		{
			var other:Array<FlxKey> = binds.get(name);
			if(other == null) continue;
			for (key in other)
				if(key != NONE && mine.contains(key)) return true;
		}
		return false;
	}

	// strum layout

	// x offset of a side's strums (see PlayState.generateStaticArrows)
	public static inline function centerShift(k:Int, player:Bool = true):Float
		return (4 * BASE_WIDTH - k * widthOf(player)) / 2;
}
