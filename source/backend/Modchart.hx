package backend;

import haxe.Json;

/**
 * Modchart data for the Modchart Editor
 *
 * Everything runs off song time so lag can't fuck up the strums.
 * stateAt and the Lua RUNTIME use the same math, change BOTH or it's fucked!!
**/
typedef ModKey = {
	var t:Float;
	var lane:Int; // opponent lanes first
	var x:Float;
	var y:Float; // offset, flipped on downscroll
	var a:Float; // strum angle
	var d:Float;
	var al:Float; // alpha
	var dur:Float;
	var ease:String;
}

typedef ModFx = {
	var type:String; // wave, scroll, bounce
	var from:Float;
	var to:Float; // <= from means until the end
	var side:String; // all, opponent, player
	var p:Dynamic;
}

typedef ModState = {
	var x:Float;
	var y:Float;
	var angle:Float;
	var dir:Float;
	var alpha:Float;
}

class Modchart
{
	public static var FAMILIES:Array<String> = ['quad', 'cube', 'quart', 'quint', 'sine', 'circ', 'expo', 'back', 'bounce', 'elastic', 'smoothStep', 'smootherStep'];
	public static var EASES:Array<String> = ['linear'].concat([for (f in FAMILIES) for (m in ['In', 'Out', 'InOut']) f + m]);

	public static var preview:String = null;

	public var keys:Array<ModKey> = [];
	public var fx:Array<ModFx> = [];

	var bounceCache:Map<String, {step:Int, x:Float, y:Float, a:Float}> = new Map();

	public function new() {}

	public function changed()
	{
		keys.sort(function(a, b) return a.lane != b.lane ? a.lane - b.lane : (a.t < b.t ? -1 : (a.t > b.t ? 1 : 0)));
		bounceCache = new Map();
	}

	public static function ease(name:String, p:Float):Float
	{
		if (p <= 0) return 0;
		if (p >= 1) return 1;
		var kind = name;
		var mode = 'In';
		for (m in ['InOut', 'In', 'Out'])
			if (StringTools.endsWith(name, m))
			{
				kind = name.substr(0, name.length - m.length);
				mode = m;
				break;
			}
		if (mode == 'In') return easeIn(kind, p);
		if (mode == 'Out') return 1 - easeIn(kind, 1 - p);
		return p < 0.5 ? easeIn(kind, p * 2) / 2 : 1 - easeIn(kind, 2 - p * 2) / 2;
	}

	static function easeIn(kind:String, p:Float):Float
	{
		return switch (kind)
		{
			case 'quad': p * p;
			case 'cube': p * p * p;
			case 'quart': p * p * p * p;
			case 'quint': p * p * p * p * p;
			case 'bounce': 1 - bounceOut(1 - p);
			case 'elastic': -Math.pow(2, 10 * (p - 1)) * Math.sin((p - 1.1) * Math.PI * 5);
			case 'smoothStep': p * p * (3 - p) / 2;
			case 'smootherStep': var h = p / 2; 2 * h * h * h * (h * (h * 6 - 15) + 10);
			case 'sine': 1 - Math.cos(p * Math.PI / 2);
			case 'circ': 1 - Math.sqrt(Math.max(0, 1 - p * p));
			case 'expo': p <= 0 ? 0 : Math.pow(2, 10 * (p - 1));
			case 'back': p * p * (2.70158 * p - 1.70158);
			default: p;
		}
	}

	static function bounceOut(p:Float):Float
	{
		if (p < 1 / 2.75) return 7.5625 * p * p;
		if (p < 2 / 2.75) { p -= 1.5 / 2.75; return 7.5625 * p * p + 0.75; }
		if (p < 2.5 / 2.75) { p -= 2.25 / 2.75; return 7.5625 * p * p + 0.9375; }
		p -= 2.625 / 2.75;
		return 7.5625 * p * p + 0.984375;
	}

	static inline function lerp(a:Float, b:Float, r:Float):Float
		return a + (b - a) * r;

	static function tween(from:Array<Float>, k:ModKey, t:Float):Array<Float>
	{
		var r = k.dur <= 0 ? 1.0 : ease(k.ease, (t - k.t) / k.dur);
		return [lerp(from[0], k.x, r), lerp(from[1], k.y, r), lerp(from[2], k.a, r), lerp(from[3], k.d, r), lerp(from[4], k.al, r)];
	}

	public function keyState(lane:Int, t:Float):Array<Float>
	{
		var from:Array<Float> = [0, 0, 0, 90, 1];
		var last:ModKey = null;
		for (k in keys)
		{
			if (k.lane != lane || k.t > t) continue;
			if (last != null) from = tween(from, last, k.t);
			last = k;
		}
		return last == null ? from : tween(from, last, t);
	}

	public static function inSide(side:String, lane:Int, oppKeys:Int):Bool
		return side == 'all' || (side == 'opponent') == (lane < oppKeys);

	static function num(p:Dynamic, name:String, def:Float):Float
	{
		var v:Dynamic = Reflect.field(p, name);
		return v == null ? def : v;
	}

	// defX/defY = normal strum position
	public function stateAt(lane:Int, t:Float, defX:Float, defY:Float, oppKeys:Int, down:Bool):ModState
	{
		var k = keyState(lane, t);
		var offY = down ? -k[1] : k[1];
		var s:ModState = {x: defX + k[0], y: defY + offY, angle: down ? -k[2] : k[2], dir: down ? 180 - k[3] : k[3], alpha: k[4]};

		for (i in 0...fx.length)
		{
			var f = fx[i];
			if (!inSide(f.side, lane, oppKeys) || t < f.from || (f.to > f.from && t >= f.to)) continue;
			switch (f.type)
			{
				case 'wave':
					var v = num(f.p, 'amp', 50) * Math.sin(Math.PI * 2 * (t - f.from) / num(f.p, 'period', 1) + lane * num(f.p, 'phase', 0.5));
					var abs:Bool = Reflect.field(f.p, 'absolute') == true;
					if (Reflect.field(f.p, 'axis') == 'x')
						s.x = abs ? num(f.p, 'center', 640) + v + k[0] : s.x + v;
					else if (abs)
					{
						var yy = num(f.p, 'center', 210) + v + k[1];
						s.y = down ? (720 - 110) - yy : yy;
					}
					else
						s.y += down ? -v : v;

				case 'scroll':
					var left = num(f.p, 'left', -120);
					var w = num(f.p, 'right', 1300) - left;
					var starts:Array<Float> = Reflect.field(f.p, 'startX');
					var sx:Float = (starts != null && lane < starts.length) ? starts[lane] : defX;
					var dir:Float = Reflect.field(f.p, 'mirror') == true ? (lane < oppKeys ? -1 : 1) : num(f.p, 'dir', 1);
					var m = (sx - left + dir * (w / num(f.p, 'crossTime', 2)) * (t - f.from)) % w;
					if (m < 0) m += w;
					s.x = left + m + k[0];

				case 'bounce':
					var b = bounce(i, f, lane, t, defX, defY);
					s.x = b.x + k[0];
					s.y = b.y + offY;
					s.angle += b.a;
			}
		}
		return s;
	}

	// DVD logo bounce, fixed 60fps steps so it always plays the same
	function bounce(index:Int, f:ModFx, lane:Int, t:Float, defX:Float, defY:Float):{x:Float, y:Float, a:Float}
	{
		var step = Std.int(Math.floor((t - f.from) * 60));
		var id = index + '_' + lane;
		var c = bounceCache.get(id);
		if (c == null || c.step > step)
		{
			var heads:Array<Float> = Reflect.field(f.p, 'headings');
			if (heads == null || heads.length == 0) heads = [0, 45, 90, 135, 180, 225, 270, 315];
			c = {step: 0, x: defX, y: defY, a: heads[lane % heads.length]};
			bounceCache.set(id, c);
		}
		var speed = num(f.p, 'speed', 4);
		var turn = num(f.p, 'turn', 0.5);
		var size = num(f.p, 'size', 55);
		while (c.step < step)
		{
			var rad = (90 - c.a) * Math.PI / 180;
			var dx = Math.cos(rad) * speed;
			var dy = Math.sin(rad) * speed;
			c.x += dx;
			c.y += dy;
			c.a += turn;
			if (c.x > 1280 - size || c.x < 0)
			{
				c.x = c.x < 0 ? 0 : 1280 - size;
				dx = -dx;
				c.a = Math.atan2(-dy, dx) * 180 / Math.PI + 90;
			}
			if (c.y > 720 - size || c.y < 0)
			{
				c.y = c.y < 0 ? 0 : 720 - size;
				dy = -dy;
				c.a = Math.atan2(-dy, dx) * 180 / Math.PI + 90;
			}
			c.step++;
		}
		return {x: c.x, y: c.y, a: c.a};
	}

	// save / load

	public function toJson():String
		return Json.stringify({version: 1, keys: keys, fx: fx}, null, '\t');

	public function loadJson(raw:String)
	{
		var data:Dynamic = Json.parse(raw);
		if (data.keys == null || data.fx == null) throw 'not a modchart file';
		keys = data.keys;
		fx = data.fx;
		changed();
	}

	// imports the data/example_modchart.lua format, returns keyframe count
	public function importLua(raw:String):Int
	{
		var timeLine = ~/^\s*notetime\s*=\s*([0-9.]+)\s*\*\s*([0-9.]+)/;
		var call = ~/^\s*noteTween(X|Y|Angle|Direction|Alpha)\s*\(\s*'[^']*'\s*,\s*([0-9]+)\s*,(.*),\s*([0-9.]+)\s*,\s*'([A-Za-z]+)'\s*\)/;
		var plus = ~/\+\s*(-?[0-9.]+)/;
		var paren = ~/\(\s*(-?[0-9.]+)/;
		var lead = ~/^\s*(-?[0-9.]+)/;
		var found:Map<String, ModKey> = new Map();
		var order:Array<ModKey> = [];
		var time = -1.0;
		for (line in raw.split('\n'))
		{
			if (timeLine.match(line))
				time = Std.parseFloat(timeLine.matched(1)) * Std.parseFloat(timeLine.matched(2)) / 1000;
			else if (time >= 0 && call.match(line))
			{
				var prop = call.matched(1);
				var lane = Std.parseInt(call.matched(2));
				var expr = call.matched(3);
				var id = time + ':' + lane;
				var k = found.get(id);
				if (k == null)
				{
					k = {t: time, lane: lane, x: 0, y: 0, a: 0, d: 90, al: 1, dur: Std.parseFloat(call.matched(4)), ease: call.matched(5)};
					found.set(id, k);
					order.push(k);
				}
				var rule = prop == 'X' ? plus : ((prop == 'Y' || prop == 'Direction') ? paren : lead);
				if (!rule.match(expr)) continue;
				var v = Std.parseFloat(rule.matched(1));
				switch (prop)
				{
					case 'X': k.x = v;
					case 'Y': k.y = v * 0.7;
					case 'Angle': k.a = v;
					case 'Direction': k.d = 180 - v;
					default: k.al = v;
				}
			}
		}
		if (order.length > 0)
		{
			keys = order;
			fx = [];
			changed();
		}
		return order.length;
	}

	// Lua export

	static function lua(v:Dynamic):String
	{
		if (v == null) return 'nil';
		if (Std.isOfType(v, String))
			return '"' + StringTools.replace(StringTools.replace(v, '\\', '\\\\'), '"', '\\"') + '"';
		if (Std.isOfType(v, Bool) || Std.isOfType(v, Float)) return Std.string(v);
		if (Std.isOfType(v, Array))
			return '{' + [for (e in (v : Array<Dynamic>)) lua(e)].join(', ') + '}';
		return '{' + [for (n in Reflect.fields(v)) n + ' = ' + lua(Reflect.field(v, n))].join(', ') + '}';
	}

	public function toLua():String
	{
		var out = new StringBuf();
		out.add('-- Made with the Ruby Engine Modchart Editor. Edit modchart.json in the editor, not this file.\n');
		out.add('local KEYS = {\n');
		for (k in keys) out.add('\t' + lua(k) + ',\n');
		out.add('}\nlocal FX = {\n');
		for (f in fx) out.add('\t' + lua(f) + ',\n');
		out.add('}\n');
		out.add(RUNTIME);
		return out.toString();
	}

	static var RUNTIME:String = '
local lanes, defs, total, oppKeys = {}, nil, 0, 4
local hasDirection = false

local function bounceOut(p)
	if p < 1 / 2.75 then return 7.5625 * p * p end
	if p < 2 / 2.75 then p = p - 1.5 / 2.75 return 7.5625 * p * p + 0.75 end
	if p < 2.5 / 2.75 then p = p - 2.25 / 2.75 return 7.5625 * p * p + 0.9375 end
	p = p - 2.625 / 2.75
	return 7.5625 * p * p + 0.984375
end

local function easeIn(kind, p)
	if kind == "quart" then return p ^ 4 end
	if kind == "quint" then return p ^ 5 end
	if kind == "bounce" then return 1 - bounceOut(1 - p) end
	if kind == "elastic" then return -(2 ^ (10 * (p - 1))) * math.sin((p - 1.1) * math.pi * 5) end
	if kind == "smoothStep" then return p * p * (3 - p) / 2 end
	if kind == "smootherStep" then local h = p / 2 return 2 * h * h * h * (h * (h * 6 - 15) + 10) end
	if kind == "quad" then return p * p end
	if kind == "cube" then return p * p * p end
	if kind == "sine" then return 1 - math.cos(p * math.pi / 2) end
	if kind == "circ" then return 1 - math.sqrt(math.max(0, 1 - p * p)) end
	if kind == "expo" then if p <= 0 then return 0 end return 2 ^ (10 * (p - 1)) end
	if kind == "back" then return p * p * (2.70158 * p - 1.70158) end
	return p
end

local function ease(name, p)
	if p <= 0 then return 0 end
	if p >= 1 then return 1 end
	local kind, mode = name, "In"
	for _, m in ipairs({"InOut", "In", "Out"}) do
		if name:sub(-#m) == m then kind, mode = name:sub(1, -#m - 1), m break end
	end
	if mode == "In" then return easeIn(kind, p) end
	if mode == "Out" then return 1 - easeIn(kind, 1 - p) end
	if p < 0.5 then return easeIn(kind, p * 2) / 2 end
	return 1 - easeIn(kind, 2 - p * 2) / 2
end

local PROPS = {"x", "y", "a", "d", "al"}

local function tween(from, k, t)
	local r = 1
	if k.dur > 0 then r = ease(k.ease, (t - k.t) / k.dur) end
	local out = {}
	for i, n in ipairs(PROPS) do out[i] = from[i] + (k[n] - from[i]) * r end
	return out
end

-- keys are already sorted by lane, then time
local previous = {}
for _, k in ipairs(KEYS) do
	local list = lanes[k.lane]
	if list == nil then list = {} lanes[k.lane] = list end
	local last = previous[k.lane]
	if last == nil then k.from = {0, 0, 0, 90, 1} else k.from = tween(last.from, last, k.t) end
	previous[k.lane] = k
	list[#list + 1] = k
	if k.d ~= 90 then hasDirection = true end
end

local function keyState(lane, t)
	local list = lanes[lane]
	if list == nil then return {0, 0, 0, 90, 1}, false end
	for i = #list, 1, -1 do
		if list[i].t <= t then return tween(list[i].from, list[i], t), true end
	end
	return {0, 0, 0, 90, 1}, false
end

local function inSide(side, lane)
	return side == "all" or (side == "opponent") == (lane < oppKeys)
end

local function bounce(f, lane, t, def)
	local step = math.floor((t - f.from) * 60)
	f.cache = f.cache or {}
	local c = f.cache[lane]
	local p = f.p
	if c == nil or c.step > step then
		local heads = p.headings or {0, 45, 90, 135, 180, 225, 270, 315}
		c = {step = 0, x = def.x, y = def.y, a = heads[lane % #heads + 1]}
		f.cache[lane] = c
	end
	local speed, turn, size = p.speed or 4, p.turn or 0.5, p.size or 55
	while c.step < step do
		local rad = (90 - c.a) * math.pi / 180
		local dx, dy = math.cos(rad) * speed, math.sin(rad) * speed
		c.x, c.y, c.a = c.x + dx, c.y + dy, c.a + turn
		if c.x > 1280 - size or c.x < 0 then
			if c.x < 0 then c.x = 0 else c.x = 1280 - size end
			dx = -dx
			c.a = math.deg(math.atan2(-dy, dx)) + 90
		end
		if c.y > 720 - size or c.y < 0 then
			if c.y < 0 then c.y = 0 else c.y = 720 - size end
			dy = -dy
			c.a = math.deg(math.atan2(-dy, dx)) + 90
		end
		c.step = c.step + 1
	end
	return c
end

local function apply(t)
	for lane = 0, total - 1 do
		local def = defs[lane]
		local k, keyed = keyState(lane, t)
		local offY, angle, dir = k[2], k[3], k[4]
		if downscroll then offY, angle, dir = -offY, -angle, 180 - dir end
		local x, y = def.x + k[1], def.y + offY
		local touched = keyed

		for _, f in ipairs(FX) do
			local p = f.p
			if inSide(f.side, lane) and t >= f.from then
				touched = true
				if f.to <= f.from or t < f.to then
					if f.type == "wave" then
						local v = (p.amp or 50) * math.sin(math.pi * 2 * (t - f.from) / (p.period or 1) + lane * (p.phase or 0.5))
						if p.axis == "x" then
							if p.absolute then x = (p.center or 640) + v + k[1] else x = x + v end
						elseif p.absolute then
							local yy = (p.center or 210) + v + k[2]
							if downscroll then y = (720 - 110) - yy else y = yy end
						else
							if downscroll then y = y - v else y = y + v end
						end
					elseif f.type == "scroll" then
						local left = p.left or -120
						local w = (p.right or 1300) - left
						local sx = (p.startX and p.startX[lane + 1]) or def.x
						local sign = p.dir or 1
						if p.mirror then if lane < oppKeys then sign = -1 else sign = 1 end end
						x = left + (sx - left + sign * (w / (p.crossTime or 2)) * (t - f.from)) % w + k[1]
					elseif f.type == "bounce" then
						local c = bounce(f, lane, t, def)
						x, y, angle = c.x + k[1], c.y + offY, angle + c.a
					end
				end
			end
		end

		if touched then
			setPropertyFromGroup("strumLineNotes", lane, "x", x)
			setPropertyFromGroup("strumLineNotes", lane, "y", y)
			setPropertyFromGroup("strumLineNotes", lane, "angle", angle)
			setPropertyFromGroup("strumLineNotes", lane, "direction", dir)
		end
		if keyed then setPropertyFromGroup("strumLineNotes", lane, "alpha", k[5]) end
	end
end

function onCountdownStarted()
	oppKeys = getProperty("opponentStrums.length")
	total = oppKeys + getProperty("playerStrums.length")
	defs = {}
	for lane = 0, total - 1 do
		defs[lane] = {x = getPropertyFromGroup("strumLineNotes", lane, "x"), y = getPropertyFromGroup("strumLineNotes", lane, "y")}
	end
end

function onUpdate(elapsed)
	if defs ~= nil then apply((getSongPosition() + elapsed * 1000 * playbackRate) / 1000) end
end

function onUpdatePost()
	if defs == nil or not hasDirection then return end
	for i = 0, getProperty("notes.length") - 1 do
		if getPropertyFromGroup("notes", i, "isSustainNote") then
			local group = "opponentStrums"
			if getPropertyFromGroup("notes", i, "mustPress") then group = "playerStrums" end
			local lane = getPropertyFromGroup("notes", i, "noteData")
			setPropertyFromGroup("notes", i, "angle", getPropertyFromGroup(group, lane, "direction") - 90)
		end
	end
end
';
}
