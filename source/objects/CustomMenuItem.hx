package objects;

import backend.CustomMenu;
import backend.MenuConfig;
import flixel.graphics.FlxGraphic;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxSpriteUtil.LineStyle;

/**
 * One element of a custom menu (see backend/CustomMenu.hx), used by the menu editor and CustomMenuState
 * so both look exactly the same and I only had to write this shit once.
**/
class CustomMenuItem extends FlxTypedGroup<FlxSprite>
{
	public var e:MenuElement;
	public var body:FlxSprite;
	public var label:FlxText;
	public var selected(default, set):Bool = false;

	var hasAnims:Bool = false;
	var missing:Bool = false;
	var lastSig:String = null;

	public function new(e:MenuElement)
	{
		super();
		this.e = e;
		build();
	}

	public var interactive(get, never):Bool;
	inline function get_interactive():Bool
		return e.kind == 'button';

	// the box of what you actually see: [x, y, width, height]
	public function getBounds():Array<Float>
	{
		if(body == null) return [e.x, e.y, 1, 1];
		return [body.x, body.y, body.width, body.height];
	}

	public function hits(px:Float, py:Float):Bool
	{
		var b:Array<Float> = getBounds();
		return px >= b[0] && px <= b[0] + b[2] && py >= b[1] && py <= b[1] + b[3];
	}

	// call this after the element changes, only rebuilds if it really has to
	public function refresh():Void
	{
		var sig:String = signature();
		if(sig != lastSig) rebuild();
		else place();
	}

	public function rebuild():Void
	{
		for(m in members)
			if(m != null) m.destroy();
		clear();
		body = null;
		label = null;
		build();
		if(selected) applySelected();
	}

	function signature():String
	{
		var parts:Array<Dynamic> = [e.kind];
		switch(e.kind)
		{
			case 'text':
				parts = parts.concat([e.text, e.font, e.size, e.align, e.border, e.color, e.w]);
			case 'shape':
				parts = parts.concat([e.w, e.h, e.color, e.shape, e.radius, e.outline, e.outlineColor]);
			case 'button':
				parts = parts.concat([e.image, e.w, e.h, e.color, e.shape, e.radius, e.outline, e.outlineColor,
					e.hoverColor, e.text, e.font, e.size, e.textColor, e.border]);
			default:
				parts = parts.concat([e.image]);
				if(missing) parts = parts.concat([e.w, e.h]);
		}
		return parts.join('|');
	}

	function build():Void
	{
		lastSig = signature();
		hasAnims = false;
		missing = false;

		switch(e.kind)
		{
			case 'text':
				body = makeText(e.text, e.w, e.color, e.align);
				add(body);

			case 'shape':
				body = new FlxSprite();
				drawShape(false);
				add(body);

			case 'button':
				if(e.image.length > 0) body = makeImage();
				else
				{
					body = new FlxSprite();
					drawShape(false);
				}
				add(body);
				place(); // size first, the label needs it
				if(e.text.length > 0)
				{
					label = makeText(e.text, Math.max(1, body.width), e.textColor, 'center');
					add(label);
				}

			default:
				body = makeImage();
				add(body);
		}

		lastSig = signature(); // ok now we know if it's `missing`
		place();
	}

	function makeImage():FlxSprite
	{
		var s:FlxSprite = new FlxSprite();
		var g:FlxGraphic = null;
		if(e.image.length > 0)
		{
			try { g = Paths.image(e.image); }
			catch(err:Dynamic) { g = null; }
		}

		if(g == null)
		{
			missing = true;
			var w:Int = Std.int(e.w > 0 ? Math.min(e.w, 4096) : 200);
			var h:Int = Std.int(e.h > 0 ? Math.min(e.h, 4096) : 120);
			s.makeGraphic(w, h, e.image.length < 1 ? 0x66888888 : 0x99CC3333);
			return s;
		}

		if(MenuConfig.hasSpritesheet(e.image))
		{
			s.frames = Paths.getSparrowAtlas(e.image);
			MenuConfig.setupButtonAnims(s, '');
			s.animation.play('idle');
			hasAnims = true;
		}
		else s.loadGraphic(g);
		return s;
	}

	function makeText(text:String, width:Float, color:Int, align:String):FlxText
	{
		var t:FlxText = new FlxText(0, 0, width > 0 ? width : 0, fixText(text), e.size);
		var alignment:FlxTextAlign = switch(align)
		{
			case 'center': CENTER;
			case 'right': RIGHT;
			default: LEFT;
		}
		var fontFile:String = (e.font != null && e.font.length > 0) ? e.font : 'vcr.ttf';
		try
		{
			t.setFormat(Paths.font(fontFile), e.size, FlxColor.fromInt(0xFF000000 | color), alignment,
				e.border ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, FlxColor.BLACK);
		}
		catch(err:Dynamic)
		{
			trace('Could not use the font $fontFile: $err');
			t.setFormat(Paths.font('vcr.ttf'), e.size, FlxColor.fromInt(0xFF000000 | color), alignment,
				e.border ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, FlxColor.BLACK);
		}
		return t;
	}

	inline function fixText(s:String):String
		return (s == null) ? '' : s.replace('\\n', '\n');

	function drawShape(sel:Bool):Void
	{
		var w:Int = Std.int(Math.max(2, Math.min(4096, e.w)));
		var h:Int = Std.int(Math.max(2, Math.min(4096, e.h)));
		body.makeGraphic(w, h, FlxColor.TRANSPARENT, true);

		var rgb:Int = (e.kind == 'button' && sel) ? e.hoverColor : e.color;
		var fill:FlxColor = FlxColor.fromInt(0xFF000000 | rgb);
		var t:Float = Math.max(0, e.outline);
		var ls:LineStyle = null;
		if(t > 0) ls = {thickness: t, color: FlxColor.fromInt(0xFF000000 | e.outlineColor)};

		var o:Float = t / 2;
		var dw:Float = Math.max(1, w - t);
		var dh:Float = Math.max(1, h - t);
		switch(e.shape)
		{
			case 'ellipse':
				FlxSpriteUtil.drawEllipse(body, o, o, dw, dh, fill, ls);
			case 'round':
				var r:Float = Math.min(e.radius * 2, Math.min(dw, dh));
				FlxSpriteUtil.drawRoundRect(body, o, o, dw, dh, r, r, fill, ls);
			default:
				FlxSpriteUtil.drawRect(body, o, o, dw, dh, fill, ls);
		}
	}

	// position, size, alpha... all the stuff that doesn't need a brand new sprite
	public function place():Void
	{
		if(body == null) return;

		var isImage:Bool = (e.kind == 'image' || (e.kind == 'button' && e.image.length > 0)) && !missing;
		if(isImage)
		{
			body.scale.set(1, 1);
			body.updateHitbox();
			if(e.w > 0 && e.h > 0) body.setGraphicSize(Std.int(e.w), Std.int(e.h));
			body.updateHitbox();
		}

		body.setPosition(e.x, e.y);
		body.alpha = e.alpha;
		body.angle = e.angle;
		body.flipX = e.flipX;
		body.antialiasing = e.antialiasing && ClientPrefs.data.antialiasing;
		if(e.kind == 'image' && !missing) body.color = FlxColor.fromInt(0xFF000000 | e.color);

		if(label != null)
		{
			if(label.fieldWidth != body.width) label.fieldWidth = body.width;
			label.setPosition(body.x, body.y + (body.height - label.height) / 2);
			label.alpha = e.alpha;
			label.angle = e.angle;
			label.antialiasing = body.antialiasing;
		}
	}

	function set_selected(v:Bool):Bool
	{
		if(selected == v) return v;
		selected = v;
		applySelected();
		return v;
	}

	function applySelected():Void
	{
		if(e.kind != 'button' || body == null) return;

		if(e.image.length > 0 && !missing)
		{
			if(hasAnims) body.animation.play(selected ? 'selected' : 'idle', true);
			else body.color = selected ? FlxColor.fromInt(0xFF000000 | e.hoverColor) : FlxColor.WHITE;
		}
		else if(e.image.length < 1) drawShape(selected);
		place();
	}
}
