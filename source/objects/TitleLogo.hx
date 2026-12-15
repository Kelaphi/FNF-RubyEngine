package objects;

import backend.MenuConfig;

/**
 * Title screen logo, also used by the Engine Settings preview
 *
 * logoBumpin or one from mods/images/logos, scaled to match.
 * bump, squish and spin are done in code, spritesheet logos play their own anim.
 * Only the visible part counts, so empty space around it doesn't matter at all
**/
class TitleLogo extends FlxSprite
{
	// bump scales from logoBumpin.xml
	static var BUMP:Array<Float> = [0.988, 1.037, 1.037, 1.007, 1.007, 1.0];
	static inline var BUMP_FPS:Float = 24;

	// heights from the squish gif
	static var SQUISH:Array<Float> = [0.167, 0.513, 0.764, 0.875, 0.937, 0.955, 0.983, 1.0];
	static inline var SQUISH_FRAME_TIME:Float = 0.04;

	public var info:LogoInfo;
	public var isSheet(get, never):Bool;

	var titleX:Float;
	var titleY:Float;
	var sinceBeat:Float = 999;
	var spin:Float = 0;

	// visible part, unscaled
	var contentX:Float = 17;
	var contentY:Float = 12;
	var contentW:Float = 905;
	var contentH:Float = 679;

	public function new(titleX:Float, titleY:Float)
	{
		super();
		this.titleX = titleX;
		this.titleY = titleY;
		antialiasing = ClientPrefs.data.antialiasing;

		info = MenuConfig.getLogoInfo(ClientPrefs.data.logoImage);
		if(info == null)
		{
			frames = Paths.getSparrowAtlas('logoBumpin');
			animation.addByPrefix('bump', 'logo bumpin', 24, false);
			restPose();
		}
		else
		{
			if(info.sheet)
			{
				frames = Paths.getSparrowAtlas(info.key);
				animation.addByPrefix('bump', info.prefix, 24, false);
				if(animation.getByName('bump') == null) animation.add('bump', [0], 24, false);
				restPose();
			}
			else loadGraphic(Paths.image(info.key));

			contentX = info.contentX;
			contentY = info.contentY;
			contentW = info.contentW;
			contentH = info.contentH;
		}

		layout(0);
	}

	// show the resting frame
	function restPose()
	{
		animation.play('bump');
		var bump = animation.getByName('bump');
		if(bump != null) animation.play('bump', true, false, bump.numFrames - 1);
	}

	inline function get_isSheet():Bool
		return info != null && info.sheet;

	public function beat()
	{
		sinceBeat = 0;
		if(isSheet) animation.play('bump', true);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		sinceBeat += elapsed;
		layout(elapsed);
	}

	function layout(elapsed:Float)
	{
		var d = ClientPrefs.data;
		var base:Float = (d.logoScale / 100) * (info != null ? info.scale : 1);
		var sx:Float = base;
		var sy:Float = base;
		var bottomShift:Float = 0;
		var ang:Float = d.logoAngle;

		if(!isSheet)
		{
			switch(d.logoAnim)
			{
				case 'bump':
					var m:Float = sample(BUMP, sinceBeat * BUMP_FPS);
					sx = base * m;
					sy = base * m;
				case 'squish':
					var f:Float = sample(SQUISH, sinceBeat / SQUISH_FRAME_TIME);
					sy = base * f;
					bottomShift = (1 - f) * base * contentH / 2;
				case 'spin':
					spin = (spin + elapsed * 45) % 360;
					ang += spin;
				default:
			}
		}

		// rotate around the visible middle
		var pivotX:Float = contentX + contentW / 2;
		var pivotY:Float = contentY + contentH / 2;
		origin.set(pivotX, pivotY);
		scale.set(sx, sy);
		angle = ang;

		// centered in logoBumpin's 939x703 box
		x = titleX + d.logoX + MenuConfig.LOGO_BOX_W / 2 - pivotX;
		y = titleY + d.logoY + MenuConfig.LOGO_BOX_H / 2 - pivotY + bottomShift;
	}

	// keyframe lerp, the last one is the resting pose
	static function sample(frames:Array<Float>, frame:Float):Float
	{
		var last:Int = frames.length - 1;
		if(frame >= last) return frames[last];
		var i:Int = Std.int(Math.max(Math.floor(frame), 0));
		return FlxMath.lerp(frames[i], frames[i + 1], frame - i);
	}
}
