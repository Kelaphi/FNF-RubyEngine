package backend;

import haxe.Json;

/**
 * Custom menus, made in the Custom Menu Editor (Engine Settings > Custom Menus)
 * and shown by states.CustomMenuState. Whole menu in one json, pretty neat honestly
 *
 * Saved as data/custommenus/<name>.json (in the loaded mod, or mods/data if there is no mod)
 *
 * Every element has a `kind`, pick one:
 *  image  - a PNG from images/ (or PNG + XML spritesheet, it loops)
 *  text   - text in any font from fonts/
 *  shape  - rectangle / rounded rectangle / ellipse with an optional outline
 *  button - a shape (or image) with a label, it can do something (see MenuConfig.run)
**/

typedef MenuElement = {
	var id:String;
	var kind:String;
	var x:Float;
	var y:Float;
	var w:Float; // image: 0 = whatever size the image is, text: 0 = no wrapping at all
	var h:Float;
	var angle:Float;
	var alpha:Float;
	var color:Int; // fill for shapes/buttons, color for text, tint for images. all rgb
	var image:String; // images/<n>.png, for image + button
	var text:String; // text / button label, \n = new line (yes the literal \n, dont @ me)
	var font:String; // file in fonts/, empty = vcr.ttf like everything else
	var size:Int;
	var align:String; // text: left / center / right
	var border:Bool; // text outline
	var shape:String; // rect / round / ellipse
	var radius:Float; // how round the corners get
	var outline:Float; // thickness, 0 = no outline
	var outlineColor:Int;
	var hoverColor:Int; // button color when selected
	var textColor:Int; // button label color
	var action:String; // button only, see MenuConfig.actionTypes
	var target:String;
	var flipX:Bool;
	var antialiasing:Bool;
}

typedef CustomMenuFile = {
	var bgColor:Int;
	var bgImage:String;
	var gridSize:Int;
	var snap:Bool;
	var showGrid:Bool;
	var elements:Array<MenuElement>;
}

class CustomMenu
{
	public static inline var FOLDER:String = 'data/custommenus/';
	public static inline var MAX_ELEMENTS:Int = 500;

	public static function defaults():CustomMenuFile
	{
		return {
			bgColor: 0x202028,
			bgImage: '',
			gridSize: 20,
			snap: true,
			showGrid: true,
			elements: []
		};
	}

	public static function newElement(kind:String, n:Int):MenuElement
	{
		var e:MenuElement = {
			id: kind + n,
			kind: kind,
			x: 540, y: 300,
			w: 0, h: 0,
			angle: 0,
			alpha: 1,
			color: 0xFFFFFF,
			image: '',
			text: '',
			font: '',
			size: 32,
			align: 'left',
			border: true,
			shape: 'rect',
			radius: 24,
			outline: 0,
			outlineColor: 0xFFFFFF,
			hoverColor: 0x6A6AC8,
			textColor: 0xFFFFFF,
			action: 'state',
			target: '',
			flipX: false,
			antialiasing: true
		};

		switch(kind)
		{
			case 'text':
				e.text = 'New text';
				e.w = 0;
			case 'shape':
				e.w = 200;
				e.h = 120;
				e.color = 0x4A4A8C;
			case 'button':
				e.id = 'button' + n;
				e.w = 320;
				e.h = 70;
				e.color = 0x33334D;
				e.text = 'Button';
				e.align = 'center';
				e.shape = 'round';
				e.radius = 20;
				e.outline = 3;
				e.size = 32;
			default:
				e.kind = 'image';
				e.image = 'menuDesat';
				e.w = 320;
				e.h = 180;
		}
		return e;
	}

	public static function copyElement(e:MenuElement):MenuElement
		return cast Json.parse(Json.stringify(e));

	public static function copyFile(f:CustomMenuFile):CustomMenuFile
		return cast Json.parse(Json.stringify(f));

	// reading the json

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

	public static function normalize(raw:Dynamic):CustomMenuFile
	{
		var d:CustomMenuFile = defaults();
		if(raw == null) return d;

		d.bgColor = Std.int(getF(raw, 'bgColor', d.bgColor)) & 0xFFFFFF;
		d.bgImage = getS(raw, 'bgImage', d.bgImage);
		d.gridSize = Std.int(FlxMath.bound(getF(raw, 'gridSize', d.gridSize), 2, 400));
		d.snap = getB(raw, 'snap', d.snap);
		d.showGrid = getB(raw, 'showGrid', d.showGrid);

		for(r in getList(raw, 'elements'))
		{
			if(d.elements.length >= MAX_ELEMENTS) break;
			var kind:String = getS(r, 'kind', 'image');
			if(!['image', 'text', 'shape', 'button'].contains(kind)) kind = 'image';
			var b:MenuElement = newElement(kind, d.elements.length + 1);

			var shape:String = getS(r, 'shape', b.shape);
			if(!['rect', 'round', 'ellipse'].contains(shape)) shape = 'rect';
			var align:String = getS(r, 'align', b.align);
			if(!['left', 'center', 'right'].contains(align)) align = 'left';
			var action:String = getS(r, 'action', b.action);
			if(!MenuConfig.actionTypes.contains(action)) action = 'state';

			d.elements.push({
				id: getS(r, 'id', b.id),
				kind: kind,
				x: getF(r, 'x', b.x),
				y: getF(r, 'y', b.y),
				w: Math.max(0, getF(r, 'w', b.w)),
				h: Math.max(0, getF(r, 'h', b.h)),
				angle: getF(r, 'angle', b.angle),
				alpha: FlxMath.bound(getF(r, 'alpha', b.alpha), 0, 1),
				color: Std.int(getF(r, 'color', b.color)) & 0xFFFFFF,
				image: getS(r, 'image', b.image),
				text: getS(r, 'text', b.text),
				font: getS(r, 'font', b.font),
				size: Std.int(Math.max(4, getF(r, 'size', b.size))),
				align: align,
				border: getB(r, 'border', b.border),
				shape: shape,
				radius: Math.max(0, getF(r, 'radius', b.radius)),
				outline: Math.max(0, getF(r, 'outline', b.outline)),
				outlineColor: Std.int(getF(r, 'outlineColor', b.outlineColor)) & 0xFFFFFF,
				hoverColor: Std.int(getF(r, 'hoverColor', b.hoverColor)) & 0xFFFFFF,
				textColor: Std.int(getF(r, 'textColor', b.textColor)) & 0xFFFFFF,
				action: action,
				target: getS(r, 'target', b.target),
				flipX: getB(r, 'flipX', b.flipX),
				antialiasing: getB(r, 'antialiasing', b.antialiasing)
			});
		}
		return d;
	}

	// file shit

	public static function safeName(name:String):String
		return ~/[^A-Za-z0-9_\- ]/g.replace(name, '').trim();

	public static function saveDir():String
	{
		#if MODS_ALLOWED
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			return Paths.mods(Mods.currentModDirectory + '/' + FOLDER);
		return Paths.mods(FOLDER);
		#else
		return Paths.getSharedPath(FOLDER);
		#end
	}

	public static function savePath(name:String):String
		return saveDir() + safeName(name) + '.json';

	public static function exists(name:String):Bool
	{
		if(name == null || safeName(name).length < 1) return false;
		return Paths.fileExists(FOLDER + safeName(name) + '.json', TEXT);
	}

	public static function load(name:String):CustomMenuFile
	{
		var text:String = null;
		try { text = Paths.getTextFromFile(FOLDER + safeName(name) + '.json'); }
		catch(e:Dynamic) { text = null; }

		if(text == null || text.trim().length < 1) return null;
		if(text.charCodeAt(0) == 0xFEFF) text = text.substr(1);
		try
		{
			return normalize(tjson.TJSON.parse(text));
		}
		catch(e:Dynamic)
		{
			trace('Could not read custom menu ' + name + ': ' + Std.string(e));
		}
		return null;
	}

	static function ensureDir(path:String):Void
	{
		#if sys
		var parts:Array<String> = path.replace('\\', '/').split('/');
		var cur:String = '';
		for(part in parts)
		{
			if(part.length < 1) continue;
			cur += (cur.length > 0 ? '/' : '') + part;
			if(part == '.' || part == '..' || part.endsWith(':')) continue;
			if(!FileSystem.exists(cur)) FileSystem.createDirectory(cur);
		}
		#end
	}

	// returns the path, throws if it can't write (so catch it)
	public static function save(name:String, file:CustomMenuFile):String
	{
		#if sys
		if(safeName(name).length < 1) throw 'The menu needs a name.';
		ensureDir(saveDir());
		var path:String = savePath(name);
		File.saveContent(path, Json.stringify(file, null, '\t'));
		return path;
		#else
		throw 'Saving needs a desktop build.';
		#end
	}

	public static function delete(name:String):Bool
	{
		#if sys
		var removed:Bool = false;
		for(folder in folders())
		{
			var path:String = folder + safeName(name) + '.json';
			if(FileSystem.exists(path))
			{
				FileSystem.deleteFile(path);
				removed = true;
			}
		}
		return removed;
		#else
		return false;
		#end
	}

	static function folders():Array<String>
	{
		var out:Array<String> = [];
		#if MODS_ALLOWED
		out.push(Paths.mods(FOLDER));
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			out.push(Paths.mods(Mods.currentModDirectory + '/' + FOLDER));
		for(mod in Mods.getGlobalMods())
			out.push(Paths.mods(mod + '/' + FOLDER));
		#end
		return out;
	}

	public static function list():Array<String>
	{
		var found:Array<String> = [];
		#if MODS_ALLOWED
		for(folder in folders())
		{
			if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			for(file in FileSystem.readDirectory(folder))
			{
				if(!file.toLowerCase().endsWith('.json')) continue;
				var name:String = file.substr(0, file.length - 5);
				if(!found.contains(name)) found.push(name);
			}
		}
		found.sort(function(a, b) return a.toLowerCase() < b.toLowerCase() ? -1 : (a.toLowerCase() > b.toLowerCase() ? 1 : 0));
		#end
		return found;
	}

	// asset lists for the editor dropdowns

	// image names (no images/ and no .png) found in the mods folders, spritesheets too
	public static function scanImages():Array<String>
	{
		var found:Array<String> = [];
		#if MODS_ALLOWED
		var roots:Array<String> = [Paths.mods('images/')];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			roots.push(Paths.mods(Mods.currentModDirectory + '/images/'));
		for(mod in Mods.getGlobalMods())
			roots.push(Paths.mods(mod + '/images/'));

		for(root in roots) scanImageFolder(root, '', found, 0);
		found.sort(function(a, b) return a.toLowerCase() < b.toLowerCase() ? -1 : (a.toLowerCase() > b.toLowerCase() ? 1 : 0));
		#end
		return found;
	}

	#if MODS_ALLOWED
	static function scanImageFolder(root:String, sub:String, found:Array<String>, depth:Int):Void
	{
		if(depth > 4 || found.length > 3000) return;
		var dir:String = root + sub;
		if(!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return;
		for(file in FileSystem.readDirectory(dir))
		{
			var full:String = dir + file;
			if(FileSystem.isDirectory(full))
			{
				scanImageFolder(root, sub + file + '/', found, depth + 1);
				continue;
			}
			if(!file.toLowerCase().endsWith('.png')) continue;
			var name:String = sub + file.substr(0, file.length - 4);
			if(!found.contains(name)) found.push(name);
		}
	}
	#end

	// font file names, from assets/fonts and the mods fonts folders
	public static function scanFonts():Array<String>
	{
		var found:Array<String> = ['vcr.ttf'];
		function add(file:String)
		{
			var l:String = file.toLowerCase();
			if((l.endsWith('.ttf') || l.endsWith('.otf')) && !found.contains(file)) found.push(file);
		}

		try
		{
			for(path in openfl.utils.Assets.list(FONT))
			{
				var i:Int = path.lastIndexOf('/');
				add(i >= 0 ? path.substr(i + 1) : path);
			}
		}
		catch(e:Dynamic) {}

		#if MODS_ALLOWED
		var roots:Array<String> = [Paths.mods('fonts/')];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			roots.push(Paths.mods(Mods.currentModDirectory + '/fonts/'));
		for(mod in Mods.getGlobalMods())
			roots.push(Paths.mods(mod + '/fonts/'));
		for(root in roots)
		{
			if(!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
			for(file in FileSystem.readDirectory(root)) add(file);
		}
		#end
		return found;
	}
}
