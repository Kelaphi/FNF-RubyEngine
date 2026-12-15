package backend;

/**
 * Ruby Engine version, change it in Project.xml (RUBY_ENGINE_VERSION), not here dummy
**/
class RubyVersion
{
	public static macro function get():haxe.macro.Expr
	{
		var v:String = haxe.macro.Context.definedValue('RUBY_ENGINE_VERSION');
		if(v == null || v.length < 1) v = '0.0.0';
		return macro $v{v};
	}
}
