package objects;

import backend.FreeplayLayout;
import flixel.graphics.FlxGraphic;

/**
 * A Freeplay category (text or image + caption), shared with the Freeplay Editor
**/
class FreeplayCategoryItem
{
	public static inline var CAPTION_GAP:Float = 10;

	public var data:FreeplayCategory;
	public var image:FlxSprite = null;
	public var text:Alphabet = null;
	public var caption:FlxText = null;

	public var x(default, null):Float = 0;
	public var y(default, null):Float = 0;
	public var w(default, null):Float = 0;
	public var h(default, null):Float = 0;
	public var shown(default, null):Bool = true;

	var mainW:Float = 0;
	var mainH:Float = 0;
	var textOffX:Float = 0;
	var textOffY:Float = 0;
	var lastAlpha:Float = -1;

	public function new(data:FreeplayCategory, allowCaption:Bool, captionSize:Int)
	{
		this.data = data;
		var s:Float = data.scale > 0 ? data.scale : 1;

		if(data.type == 'image' && data.image != null && data.image.length > 0)
		{
			var g:FlxGraphic = Paths.image(data.image);
			if(g != null)
			{
				image = new FlxSprite().loadGraphic(g);
				image.antialiasing = ClientPrefs.data.antialiasing;
				image.scale.set(s, s);
				image.updateHitbox();
				mainW = image.width;
				mainH = image.height;
			}
		}

		// text, or just the name if the image is missing
		if(image == null)
		{
			text = new Alphabet(0, 0, (data.name != null && data.name.length > 0) ? data.name : '?', true);
			if(s != 1) text.setScale(s);
			var b:Array<Float> = measureText(text);
			textOffX = b[0] - text.x;
			textOffY = b[1] - text.y;
			mainW = Math.max(1, b[2]);
			mainH = Math.max(1, b[3]);
		}

		w = mainW;
		h = mainH;

		// captions are for images only
		if(allowCaption && image != null && data.hasCaption && data.caption != null && data.caption.length > 0)
		{
			caption = new FlxText(0, 0, 0, data.caption, captionSize);
			caption.setFormat(Paths.font('vcr.ttf'), captionSize, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			caption.antialiasing = ClientPrefs.data.antialiasing;
			w = Math.max(mainW, caption.width);
			h = mainH + CAPTION_GAP + caption.height;
		}

		setPos(0, 0);
	}

	public function setPos(px:Float, py:Float):Void
	{
		x = px;
		y = py;
		var mx:Float = px + (w - mainW) / 2;
		if(image != null) image.setPosition(mx, py);
		if(text != null) text.setPosition(mx - textOffX, py - textOffY);
		if(caption != null) caption.setPosition(px + (w - caption.width) / 2, py + mainH + CAPTION_GAP);
	}

	public function setAlpha(a:Float):Void
	{
		if(a == lastAlpha) return;
		lastAlpha = a;
		for (o in objects()) o.alpha = a;
	}

	public function setVisible(v:Bool):Void
	{
		if(v == shown) return;
		shown = v;
		for (o in objects()) o.visible = v;
	}

	public function objects():Array<FlxSprite>
	{
		var out:Array<FlxSprite> = [];
		if(image != null) out.push(image);
		if(text != null) out.push(text);
		if(caption != null) out.push(caption);
		return out;
	}

	public function destroy():Void
	{
		for (o in objects()) o.destroy();
		image = null;
		text = null;
		caption = null;
	}

	// layout maths

	// real [x, y, width, height] of an Alphabet
	public static function measureText(a:Alphabet):Array<Float>
	{
		var left:Float = Math.POSITIVE_INFINITY;
		var top:Float = Math.POSITIVE_INFINITY;
		var right:Float = Math.NEGATIVE_INFINITY;
		var bottom:Float = Math.NEGATIVE_INFINITY;
		for (l in a.letters)
		{
			if(l == null) continue;
			var lx:Float = l.x - l.offset.x;
			var ly:Float = l.y - l.offset.y;
			if(lx < left) left = lx;
			if(ly < top) top = ly;
			if(lx + l.width > right) right = lx + l.width;
			if(ly + l.height > bottom) bottom = ly + l.height;
		}
		if(left == Math.POSITIVE_INFINITY) return [a.x, a.y, 10, 10];
		return [left, top, right - left, bottom - top];
	}

	public static function alignedX(align:String, colX:Float, colW:Float, itemW:Float):Float
	{
		if(align == 'right') return colX + colW - itemW;
		if(align == 'center') return colX + (colW - itemW) / 2;
		return colX;
	}

	// `cur` is the selected category, can be a decimal while scrolling
	// Vertical: stacked around catY, Horizontal: the others wait off screen
	public static function layoutItems(items:Array<FreeplayCategoryItem>, layout:FreeplayLayoutFile, cur:Float):Void
	{
		if(items.length < 1) return;

		if(layout.catScroll == 'horizontal')
		{
			for (i in 0...items.length)
			{
				var it:FreeplayCategoryItem = items[i];
				var px:Float = alignedX(it.data.align, layout.catX, layout.catWidth, it.w) + (i - cur) * FlxG.width;
				it.setPos(px, layout.catY);
			}
			return;
		}

		var offsets:Array<Float> = [];
		var run:Float = 0;
		for (it in items)
		{
			offsets.push(run);
			run += it.h + layout.catSpacing;
		}

		var base:Float = offsets[offsets.length - 1];
		if(cur <= 0) base = offsets[0];
		else
		{
			var i0:Int = Math.floor(cur);
			if(i0 < offsets.length - 1) base = FlxMath.lerp(offsets[i0], offsets[i0 + 1], cur - i0);
		}

		for (i in 0...items.length)
		{
			var it:FreeplayCategoryItem = items[i];
			it.setPos(alignedX(it.data.align, layout.catX, layout.catWidth, it.w), layout.catY + offsets[i] - base);
		}
	}
}
