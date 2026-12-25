--!strict
-- Alle Spielwerte an einer Stelle. Quelle: Konzept Abschnitte 05 und 06.
local Config = {
	version = "M7.1",
	schemaVersion = 2,

	player = {
		maxHealth = 100, walkSpeed = 16, radius = 1.2,
		attackDamage = 12, attackInterval = 0.55, attackRange = 9,
		dodgeDistance = 12, dodgeCooldown = 3, dodgeCooldownWings = 2, dodgeProtection = 0.25,
		armorHealth = 25, vitalHeal = 15,
		altarRange = 16,
	},

	companion = { interval = 1.5, baseDamage = 5, damagePerLevel = 2, range = 22, stormEvery = 4, stormFactor = 2 },

	minion = { health = 36, damage = 6, interval = 2, warning = 0.8, speed = 9, radius = 1.6, reach = 6, hitRadius = 4.2 },
	waves = { 2, 3 },
	boss = {
		health = 360, circleDamage = 14, coneDamage = 18, interval = 3.5, warning = 1.2,
		speed = 5, radius = 4, keepDistance = 9, pauseAt = 0.35, pauseTime = 1.2,
	},
	crystal = { health = 36, radius = 1.8, count = 2 },

	-- Tiefenstufen
	depth = {
		max = 20, healthPerStep = 0.12, damagePerStep = 0.04, goldPerStep = 0.10,
		coresTwoFrom = 5, coresThreeFrom = 15, patternFrom = 5, patternHardFrom = 12,
	},

	economy = {
		winsToUnlockNext = 3, shardsPerDuplicate = 5, shardsPerUpgrade = 5, goldPerLevel = 25, maxLevel = 10,
		surplusShards = 5, surplusGold = 50, forgeCores = 3, forgeGold = 200,
	},

	server = { arenaSlots = 6, tick = 1 / 20, snapshotInterval = 0.1, arenaSpacing = 400, arenaHeight = 600, intentsPerSecond = 15, intentBurst = 25, moveTolerance = 1.35, moveSlack = 6 },

	storage = {
		-- "DataStore" speichert dauerhaft. "Memory" ist der bewusst gewählte Testmodus.
		live = "DataStore",
		studio = "Memory",
		-- Vor einer echten Veröffentlichung auf "Live" stellen. Test- und Livedaten bleiben getrennt.
		environment = "Test",
		names = { Test = "RoYMG_Test_Profiles", Live = "RoYMG_Live_Profiles" },
		lockSeconds = 180, saveInterval = 60, attempts = 5, backoff = 1.5, loadAttempts = 9, loadWait = 4,
	},
}
return Config
