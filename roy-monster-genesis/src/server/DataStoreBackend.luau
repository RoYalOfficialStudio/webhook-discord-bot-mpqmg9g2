--!nonstrict
-- Einziger Zugriff auf DataStoreService. Fehler werden vom ProfileStore behandelt.
local DataStoreService = game:GetService("DataStoreService")
local DataStoreBackend = {}

function DataStoreBackend.dataStore(name)
	local store
	return {
		update = function(key, transform)
			-- erst beim Zugriff öffnen: ein nicht veröffentlichter Place meldet so einen Ladefehler
			store = store or DataStoreService:GetDataStore(name)
			return store:UpdateAsync(key, transform)
		end,
	}
end

-- Bewusst gewählter Testmodus ohne dauerhaften Speicher
function DataStoreBackend.memory()
	local data = {}
	return {
		update = function(key, transform)
			local value = transform(data[key])
			if value ~= nil then
				data[key] = value
			end
			return value
		end,
	}
end

return DataStoreBackend
