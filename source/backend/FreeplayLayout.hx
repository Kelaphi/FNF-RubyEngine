package backend;

import flixel.graphics.FlxGraphic;
import haxe.Json;

/**
 * Custom Freeplay layout, made in the Freeplay Editor and read by FreeplayState.
 * Saved as data/freeplayLayout.json, no file = just the normal Freeplay menu
**/

typedef FreeplayElement = {
	var tag:String;
	var kind:String;
	var image:String;
	var text:String;
	var size:Int;
	var color:Int;
	var x:Float;
	var y:Float;
	var scaleX:Float;
	var scaleY:Float;
	var alpha:Float;
	var antialiasing:Bool;
	var flipX:Bool;
	var front:Bool;
}

typedef FreeplayCategory = {
	var name:String;
	var type:String;
	var image:String; // images/<name>.png (image only)
	var scale:Float;
	var align:String; // 'left', 'center' or 'right'
	var hasCaption:Bool; // caption under the image, horizontal scroll only
	var caption:String;
	var hasColor:Bool; // if false, the BG keeps the song's color
	var color:Int; // rgb
	var songs:Array<String>; // song names, in order
}

typedef FreeplayLayoutFile = {
	// menu positions (you drag these around in the editor)
	var songsX:Float;
	var songsY:Float;
	var catX:Float; // left of the category column, the selected one goes at catY
	var catY:Float;
	var catWidth:Float; // used for aligning
	var scoreRight:Float;
	var scoreY:Float;
	var bottomX:Float;
	var bottomY:Float;

	// categories
	var catScroll:String; // 'vertical' or 'horizontal' (songs are always vertical)
	var catSpacing:Float; // vertical only
	var captionSize:Int;
	var showUncategorized:Bool; // dumps songs without a category into "Other"

	var bgImage:String;
	var elements:Array<FreeplayElement>;
	var categories:Array<FreeplayCategory>;
}

class FreeplayLayout
{
	public static inline var FILE:String = 'data/freeplayLayout.json';

	public static function defaults():FreeplayLayoutFile
	{
		return {
			songsX: 90,
			songsY: 320,
			catX: 800,
			catY: 140,
			catWidth: 440,
			scoreRight: FlxG.width,
			scoreY: 0,
			bottomX: 0,
			bottomY: FlxG.height - 26,

			catScroll: 'vertical',
			catSpacing: 20,
			captionSize: 32,
			showUncategorized: true,

			bgImage: 'menuDesat',
			elements: [],
			categories: []
		};
	}

	public static function newCategory(n:Int):FreeplayCategory
	{
		return {
			name: 'Category ' + n,
			type: 'text',
			image: '',
			scale: 1,
			align: 'left',
			hasCaption: false,
			caption: '',
			hasColor: false,
			color: 0x9271FD,
			songs: []
		};
	}

	public static function newElement(kind:String, n:Int):FreeplayElement
	{
		var isText:Bool = (kind == 'text');
		return {
			tag: (isText ? 'text' : 'image') + n,
			kind: isText ? 'text' : 'image',
			image: isText ? '' : 'menuDesat',
			text: isText ? 'New text' : '',
			size: 32,
			color: 0xFFFFFF,
			x: 100,
			y: 100,
			scaleX: isText ? 1 : 0.3,
			scaleY: isText ? 1 : 0.3,
			alpha: 1,
			antialiasing: true,
			flipX: false,
			front: false
		};
	}

	public static function copyElement(e:FreeplayElement):FreeplayElement
	{
		return {
			tag: e.tag, kind: e.kind, image: e.image, text: e.text, size: e.size, color: e.color,
			x: e.x, y: e.y, scaleX: e.scaleX, scaleY: e.scaleY, alpha: e.alpha,
			antialiasing: e.antialiasing, flipX: e.flipX, front: e.front
		};
	}

	// reading

	static function getF(o:Dynamic, key:String, def:Float):Float
	{
		if(o == null || !Reflect.hasField(o, key)) return def;
		var v:Dynamic = Reflect.field(o, key);
		if(v == null) return def;
		var n:Float = Std.parseFloat(Std.string(v));
		return Math.isNaN(n) ? def : n;
	}

	static function getS(o:Dynamic, key:String, def:String):String
	{
		if(o == null || !Reflect.hasField(o, key)) return def;
		var v:Dynamic = Reflect.field(o, key);
		return v == null ? def : Std.string(v);
	}

	static function getB(o:Dynamic, key:String, def:Bool):Bool
	{
		if(o == null || !Reflect.hasField(o, key)) return def;
		var v:Dynamic = Reflect.field(o, key);
		if(v == null) return def;
		if(Std.isOfType(v, Bool)) return v == true;
		return Std.string(v).toLowerCase() == 'true';
	}

	static function getList(o:Dynamic, key:String):Array<Dynamic>
	{
		if(o == null || !Reflect.hasField(o, key)) return [];
		var v:Dynamic = Reflect.field(o, key);
		if(v == null || !Std.isOfType(v, Array)) return [];
		return cast v;
	}

	public static function normalize(raw:Dynamic):FreeplayLayoutFile
	{
		var d:FreeplayLayoutFile = defaults();
		if(raw == null) return d;

		d.songsX = getF(raw, 'songsX', d.songsX);
		d.songsY = getF(raw, 'songsY', d.songsY);
		d.catX = getF(raw, 'catX', d.catX);
		d.catY = getF(raw, 'catY', d.catY);
		d.catWidth = Math.max(1, getF(raw, 'catWidth', d.catWidth));
		d.scoreRight = getF(raw, 'scoreRight', d.scoreRight);
		d.scoreY = getF(raw, 'scoreY', d.scoreY);
		d.bottomX = getF(raw, 'bottomX', d.bottomX);
		d.bottomY = getF(raw, 'bottomY', d.bottomY);

		d.catScroll = getS(raw, 'catScroll', d.catScroll) == 'horizontal' ? 'horizontal' : 'vertical';
		d.catSpacing = getF(raw, 'catSpacing', d.catSpacing);
		d.captionSize = Std.int(Math.max(8, getF(raw, 'captionSize', d.captionSize)));
		d.showUncategorized = getB(raw, 'showUncategorized', d.showUncategorized);
		d.bgImage = getS(raw, 'bgImage', d.bgImage);

		for (r in getList(raw, 'elements'))
		{
			var kind:String = getS(r, 'kind', 'image') == 'text' ? 'text' : 'image';
			var base:FreeplayElement = newElement(kind, d.elements.length + 1);
			d.elements.push({
				tag: getS(r, 'tag', base.tag),
				kind: kind,
				image: getS(r, 'image', base.image),
				text: getS(r, 'text', base.text),
				size: Std.int(Math.max(4, getF(r, 'size', base.size))),
				color: Std.int(getF(r, 'color', base.color)) & 0xFFFFFF,
				x: getF(r, 'x', base.x),
				y: getF(r, 'y', base.y),
				scaleX: getF(r, 'scaleX', base.scaleX),
				scaleY: getF(r, 'scaleY', base.scaleY),
				alpha: getF(r, 'alpha', base.alpha),
				antialiasing: getB(r, 'antialiasing', base.antialiasing),
				flipX: getB(r, 'flipX', base.flipX),
				front: getB(r, 'front', base.front)
			});
		}

		for (r in getList(raw, 'categories'))
		{
			var base:FreeplayCategory = newCategory(d.categories.length + 1);
			var align:String = getS(r, 'align', base.align).toLowerCase();
			if(align != 'center' && align != 'right') align = 'left';

			var songs:Array<String> = [];
			for (s in getList(r, 'songs')) songs.push(Std.string(s));

			d.categories.push({
				name: getS(r, 'name', base.name),
				type: getS(r, 'type', base.type) == 'image' ? 'image' : 'text',
				image: getS(r, 'image', base.image),
				scale: Math.max(0.01, getF(r, 'scale', base.scale)),
				align: align,
				hasCaption: getB(r, 'hasCaption', base.hasCaption),
				caption: getS(r, 'caption', base.caption),
				hasColor: getB(r, 'hasColor', base.hasColor),
				color: Std.int(getF(r, 'color', base.color)) & 0xFFFFFF,
				songs: songs
			});
		}
		return d;
	}

	public static function load():FreeplayLayoutFile
	{
		var text:String = null;
		try { text = Paths.getTextFromFile(FILE); }
		catch(e:Dynamic) { text = null; }

		if(text == null || text.trim().length < 1) return null;
		try
		{
			return normalize(tjson.TJSON.parse(text));
		}
		catch(e:Dynamic)
		{
			trace('Could not read ' + FILE + ': ' + Std.string(e));
		}
		return null;
	}

	// writing

	public static function toJson(layout:FreeplayLayoutFile):String
		return Json.stringify(layout, null, '\t');

	public static function saveDir():String
	{
		#if MODS_ALLOWED
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			return Paths.mods(Mods.currentModDirectory + '/data/');
		return Paths.mods('data/');
		#else
		return Paths.getSharedPath('data/');
		#end
	}

	public static function savePath():String
		return saveDir() + 'freeplayLayout.json';

	static function ensureDir(path:String):Void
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

	// returns the path, throws if it can't write
	public static function save(layout:FreeplayLayoutFile):String
	{
		#if sys
		ensureDir(saveDir());
		var path:String = savePath();
		File.saveContent(path, toJson(layout));
		return path;
		#else
		throw 'Saving needs a desktop build.';
		#end
	}

	// helpers for the editor and the menu

	// "Dad Battle" == "dad-battle" == "DAD BATTLE", capitals can fuck off
	public static function sameSong(a:String, b:String):Bool
		return Paths.formatToSongPath(a) == Paths.formatToSongPath(b);

	public static function makeElementSprite(e:FreeplayElement):FlxSprite
	{
		var s:FlxSprite = null;
		if(e.kind == 'text')
		{
			var t:FlxText = new FlxText(0, 0, 0, e.text.length > 0 ? e.text : ' ', e.size);
			t.setFormat(Paths.font('vcr.ttf'), e.size, FlxColor.fromInt(0xFF000000 | e.color), LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			s = t;
		}
		else
		{
			if(e.image == null || e.image.length < 1) return null;
			var g:FlxGraphic = Paths.image(e.image);
			if(g == null) return null;
			s = new FlxSprite().loadGraphic(g);
		}
		applyElement(s, e);
		return s;
	}

	public static function applyElement(s:FlxSprite, e:FreeplayElement):Void
	{
		s.scale.set(e.scaleX, e.scaleY);
		s.updateHitbox();
		s.setPosition(e.x, e.y);
		s.alpha = e.alpha;
		s.flipX = e.flipX;
		s.antialiasing = e.antialiasing && ClientPrefs.data.antialiasing;
	}
}
