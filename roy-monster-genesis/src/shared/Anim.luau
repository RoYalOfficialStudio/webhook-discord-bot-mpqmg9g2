--!nonstrict
-- Bewegungen als Gelenkdrehungen in Grad. Reine Rechnung, von Spiel und Vorschau gemeinsam benutzt.
local Anim = {}
local sin, cos, max, min = math.sin, math.cos, math.max, math.min

local function set(out, name, rx, ry, rz, x, y, z)
	local j = out[name]
	if j == nil then
		j = { rx = 0, ry = 0, rz = 0, x = 0, y = 0, z = 0 }
		out[name] = j
	end
	j.rx, j.ry, j.rz, j.x, j.y, j.z = rx, ry or 0, rz or 0, x or 0, y or 0, z or 0
end

-- s = { t, move 0..1, act, p 0..1, hit 0..1, bossMove, open 0..1 }
function Anim.pose(spec, s, out)
	local t, kind = s.t, spec.kind
	local act, p, move, hit = s.act or "idle", s.p or 0, s.move or 0, s.hit or 0
	out.glow = 0.5 + 0.5 * sin(t * 2.4)
	if kind == "beast" then
		local egg = spec.egg
		local stride = t * (if spec.boss then 6 else 11)
		local windup = if act == "windup" then sin(min(p * 1.15, 1) * math.pi / 2) else 0
		local strike = if act == "strike" or act == "bite" then sin(min(p, 1) * math.pi) else 0
		local breath = sin(t * 2.1)
		local hop = if move > 0.05 then math.abs(sin(stride)) * 0.12 * move else breath * 0.03
		local scratch = 0
		if egg == "frost" and act == "windup" then
			scratch = max(0, sin(p * math.pi * 8)) * 46
		end
		local crouch = windup * (if egg == "frost" then 0.42 else 0.18)
		set(out, "body", windup * -5 + strike * 9 + hit * -7, 0, sin(stride) * 3 * move, 0, hop - crouch + strike * 0.2, windup * 0.25 - strike * 0.55)
		set(out, "neck", breath * 2 + windup * 16 - strike * 22, sin(t * 0.7) * 6 * (1 - move), 0)
		set(out, "head", -breath * 2 - windup * 4 + strike * 8, sin(t * 0.7 + 0.5) * 8 * (1 - move), sin(t * 0.9) * 3)
		set(out, "jaw", -(windup * 16 + strike * 30 + max(0, sin(t * 1.3) - 0.9) * 40), 0, 0)
		local a = sin(stride) * 32 * move
		set(out, "legFL", a + scratch, 0, 0)
		set(out, "legFR", -a, 0, 0)
		set(out, "legBL", -a - windup * 10, 0, 0)
		set(out, "legBR", a - windup * 10, 0, 0)
		if egg == "shadow" then
			-- Schweif bäumt sich auf und sticht, die Spitze leuchtet vor jedem Angriff
			for i = 1, 5 do
				set(out, "tail" .. i, sin(t * 1.6 + i * 0.5) * 3 + windup * 9 - strike * 17, sin(t * 1.2 + i * 0.6) * 5, 0)
			end
			set(out, "tip", -strike * 24, 0, 0)
			out.tipGlow = max(windup, strike)
		else
			-- Drache: der ganze Schweif schlägt. Wolf: ruhiges Wedeln.
			local whip = if egg == "glut" then windup * 26 - strike * 48 else 0
			for i = 1, 4 do
				set(out, "tail" .. i, sin(t * 1.7 - i * 0.5) * 4, sin(t * 2.2 - i * 0.7) * (9 + move * 6) + whip * (if s.bossMove == "slam" then 1 else 0.6), 0)
			end
		end
		local flap = sin(t * (if spec.boss then 2.6 else 5.5))
		local lift = flap * (if spec.boss then 9 else 14) + windup * 22 - strike * 34
		set(out, "wingL", 0, flap * 6 + strike * -20, -lift)
		set(out, "wingR", 0, -flap * 6 + strike * 20, lift)
		set(out, "wingL2", 0, 0, -lift * 0.7)
		set(out, "wingR2", 0, 0, lift * 0.7)
		set(out, "shell", 0, 0, 0, 0, breath * 0.02, 0)
		set(out, "heart", 0, (t * 90) % 360, 0, 0, sin(t * 2.4) * 0.08, 0)
	elseif kind == "minion" then
		local windup = if act == "windup" then p else 0
		local strike = if act == "strike" then sin(p * math.pi) else 0
		local stride = t * 13
		local float = if spec.egg == "glut" then math.abs(sin(stride)) * 0.25 * move else sin(t * 3) * 0.22
		set(out, "body", -windup * 14 + strike * 30 - hit * 22, 0, sin(stride) * 7 * move + sin(t * 1.8) * 2, 0, float - windup * 0.25 + strike * 0.3, windup * 0.4 - strike * 0.7)
		local flap = if spec.egg == "shadow" then sin(t * 11) * 32 else 0
		set(out, "armL", windup * 130 - strike * 60 + sin(stride) * 34 * move, 0, -flap)
		set(out, "armR", windup * 130 - strike * 60 - sin(stride) * 34 * move, 0, flap)
		set(out, "legL", sin(stride) * 42 * move, 0, 0)
		set(out, "legR", -sin(stride) * 42 * move, 0, 0)
		set(out, "tuft", sin(t * 7) * 8, 0, cos(t * 5.3) * (if spec.egg == "frost" then 24 else 8))
	elseif kind == "crystal" then
		set(out, "core", sin(t * 30) * hit * 5, 0, cos(t * 26) * hit * 5, 0, 0.12 + sin(t * 1.7) * 0.12, 0)
	elseif kind == "shell" then
		-- open 0..0.6 wackeln, danach fliegen die acht Bruchstücke auseinander
		local o = s.open or 0
		local shake = if o < 0.6 then sin(t * 34) * o * 9 else 0
		set(out, "body", 0, 0, shake)
		local fly = max(0, (o - 0.6) / 0.4)
		local e = 1 - (1 - fly) * (1 - fly)
		for i = 1, 8 do
			local a = ((i - 1) % 4 + 0.5) * math.pi / 2 + math.pi
			local up = if i > 4 then 1 else 0
			set(out, "piece" .. i, e * 140 * (if i % 2 == 0 then 1 else -1), e * 60, e * 80, -sin(a) * e * 6, (up * 3 + 1.5) * e - fly * fly * 6, -cos(a) * e * 6)
		end
		out.coreScale = max(0, 1 - fly * 1.6)
	elseif kind == "hero" then
		local stride = t * 10
		local a = sin(stride) * 42 * move
		local swing = if act == "swing" then p else 1
		local roll = if act == "dodge" then p else 0
		set(out, "body", -move * 7 - (if act == "dodge" then sin(p * math.pi) * 38 else 0), if swing < 1 then cos(swing * math.pi) * 34 else 0, 0, 0, math.abs(cos(stride)) * 0.14 * move + sin(t * 2) * 0.03 - (if act == "dodge" then sin(p * math.pi) * 0.7 else 0), 0)
		set(out, "head", move * 5, 0, 0)
		set(out, "armL", -a, 0, -7)
		if swing < 1 then
			local k = 1 - (1 - swing) * (1 - swing)
			set(out, "armR", 165 - k * 150, 0, 26 - k * 60)
		else
			set(out, "armR", a + 14, 0, 9)
		end
		set(out, "legL", a, 0, 0)
		set(out, "legR", -a, 0, 0)
		set(out, "scarf", -move * 26 + sin(t * 6) * 5, 0, 0)
		set(out, "blade", 0, 0, 0)
	end
	return out
end

return Anim
