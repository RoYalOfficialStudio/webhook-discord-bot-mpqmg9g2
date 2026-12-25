--!nonstrict
-- Profile mit Sitzungssperre, geordneten Schreibvorgängen und begrenzten Wiederholungen.
-- Der Speicher wird übergeben: DataStoreService im Spiel, Attrappen im Test, localStorage in der Vorschau.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local ProfileRules = require(Shared.ProfileRules)

local ProfileStore = {}
ProfileStore.__index = ProfileStore
local S = Config.storage

-- deps: backend.update(key, transform), clock(), wait(seconds), serverId, onStatus(session)
function ProfileStore.new(deps: any): any
	return setmetatable({ d = deps, count = 0 }, ProfileStore) :: any
end

function ProfileStore:setStatus(session: any, status: string)
	if session.status ~= status then
		session.status = status
		self.d.onStatus(session)
	end
end

-- Liefert eine Sitzung oder nil und den Grund: "locked", "newer", "damaged", "error"
function ProfileStore:open(key: string): (any?, string?)
	self.count += 1
	local owner = self.d.serverId .. "#" .. self.count
	local reason = "error"
	for attempt = 1, S.loadAttempts do
		local profile: any = nil
		local problem: string? = nil
		local ok = pcall(function()
			self.d.backend.update(key, function(stored: any): any
				profile, problem = nil, nil
				local now = self.d.clock()
				if stored ~= nil and (type(stored) ~= "table" or stored.data == nil) then
					problem = "damaged"
					return nil
				end
				if stored ~= nil and stored.lock ~= nil and stored.lock.owner ~= owner and stored.lock.expires > now then
					problem = "locked"
					return nil
				end
				local p, err = ProfileRules.load(if stored ~= nil then stored.data else nil)
				if p == nil then
					problem = err
					return nil
				end
				profile = p
				return { data = ProfileRules.copy(p), lock = { owner = owner, expires = now + S.lockSeconds } }
			end)
		end)
		if ok and profile ~= nil then
			return {
				key = key, owner = owner, profile = profile, savedRevision = profile.revision, status = "saved",
				lastWrite = self.d.clock(), writing = false, lost = false, closed = false,
			}, nil
		end
		reason = if ok then (problem or "error") else "error"
		if reason == "newer" or reason == "damaged" then
			return nil, reason
		end
		if attempt < S.loadAttempts then
			self.d.wait(S.loadWait)
		end
	end
	return nil, reason
end

-- Ein Schreibversuch. Der ganze Stand wird geschrieben, daher ist jede Wiederholung gefahrlos.
function ProfileStore:writeOnce(session: any, release: boolean): boolean
	local data = ProfileRules.copy(session.profile)
	local foreign = false
	local ok = pcall(function()
		self.d.backend.update(session.key, function(stored: any): any
			foreign = false
			local lock = if type(stored) == "table" then stored.lock else nil
			if lock ~= nil and lock.owner ~= session.owner then
				foreign = true
				return nil
			end
			if lock == nil and type(stored) == "table" and type(stored.data) == "table" and stored.data.revision > data.revision then
				foreign = true
				return nil
			end
			return {
				data = ProfileRules.copy(data),
				lock = if release then nil else { owner = session.owner, expires = self.d.clock() + S.lockSeconds },
			}
		end)
	end)
	if ok and foreign then
		session.lost = true
		self:setStatus(session, "lost")
		return false
	end
	if ok then
		session.savedRevision = data.revision
		session.lastWrite = self.d.clock()
	end
	return ok
end

-- Schreibt bis der aktuelle Stand bestätigt ist oder die Versuche erschöpft sind.
function ProfileStore:flush(session: any, force: boolean?): boolean
	if session.writing or session.lost or session.closed then
		return false
	end
	session.writing = true
	local tries = 0
	local need = force == true
	while (need or session.savedRevision < session.profile.revision) and not session.lost do
		if session.savedRevision < session.profile.revision then
			self:setStatus(session, "pending")
		end
		if self:writeOnce(session, false) then
			tries = 0
			need = false
		else
			tries += 1
			if tries >= S.attempts then
				break
			end
			self.d.wait(S.backoff * tries)
		end
	end
	session.writing = false
	local done = not session.lost and session.savedRevision >= session.profile.revision
	if done then
		self:setStatus(session, "saved")
	elseif not session.lost then
		self:setStatus(session, "pending")
	end
	return done
end

function ProfileStore:tick(session: any)
	if not session.writing and not session.lost and not session.closed and self.d.clock() - session.lastWrite >= S.saveInterval then
		self:flush(session, true)
	end
end

function ProfileStore:close(session: any): boolean
	if session.closed then
		return true
	end
	local waited = 0
	while session.writing and waited < 20 do
		self.d.wait(0.25)
		waited += 0.25
	end
	session.closed = true
	if session.lost then
		return false
	end
	for attempt = 1, S.attempts do
		if self:writeOnce(session, true) then
			return true
		end
		if session.lost then
			return false
		end
		self.d.wait(S.backoff * attempt)
	end
	return false
end

return ProfileStore
