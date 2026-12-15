package objects;

import flixel.addons.ui.FlxUICheckBox;

/**
 * FlxUICheckBox but you can only click the box and its text,
 * since the normal one is stupidly wide and they overlap
**/
class TightCheckBox extends FlxUICheckBox
{
	public function new(X:Float = 0, Y:Float = 0, ?Box:Dynamic, ?Check:Dynamic, ?Label:String, ?LabelW:Int = 100, ?Params:Array<Dynamic>, ?Callback:Void->Void)
	{
		super(X, Y, Box, Check, Label, LabelW, Params, Callback);
		checkbox_dirty = true; // shrink the hitbox
	}

	override public function update(elapsed:Float):Void
	{
		var refit:Bool = checkbox_dirty;
		super.update(elapsed);

		// textWidth skips the 2px gutter
		if (refit && !checkbox_dirty && button != null)
			button.width += 2;
	}
}