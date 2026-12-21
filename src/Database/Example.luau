local DB = require(script.Parent.DatabaseModule)
local Schema = DB.Schema()

local gameDB = DB.createDatabase("GameData", {
	useDataStore = true,
	storeName = "PlayerData_v1",
	saveInterval = 30,
})

gameDB:createTable("players", {
	username = Schema.string({ required = true, maxLength = 20 }),
	level = Schema.number({ required = true, min = 1, max = 100 }),
	coins = Schema.number({ min = 0 }),
	class = Schema.string({ enum = { "warrior", "mage", "archer" } }),
	isVIP = Schema.boolean(),
	inventory = Schema.table(),
})

local players = gameDB:getTable("players")
players:createIndex("username")
players:createIndex("class")

local player = players:insert({
	username = "TestPlayer",
	level = 5,
	coins = 1000,
	class = "warrior",
	isVIP = false,
	inventory = { "sword", "potion" },
})
print("Inserted", player.username, player.id)

local _, err = players:insert({ username = "ThisUsernameIsTooLongToBeValid", level = 150 })
print("Rejected:", err)

for _, data in {
	{ username = "Warrior1", level = 10, coins = 500, class = "warrior", isVIP = false },
	{ username = "Mage1", level = 15, coins = 1200, class = "mage", isVIP = true },
	{ username = "Archer1", level = 8, coins = 300, class = "archer", isVIP = false },
	{ username = "Warrior2", level = 25, coins = 2500, class = "warrior", isVIP = true },
} do
	players:insert(data)
end

print("Warriors:", #players:find({ class = "warrior" }))
print("Level 10+ with over 500 coins:", #players:find({ level = { ["$gte"] = 10 }, coins = { ["$gt"] = 500 } }))
print("Names containing 'Warrior':", #players:find({ username = { ["$regex"] = "Warrior" } }))

for _, vip in players:find({ isVIP = true }, { sort = { field = "level", order = "desc" }, limit = 2 }) do
	print(`  {vip.username}: level {vip.level}`)
end

print("Updated:", players:update({ class = "warrior" }, { coins = 1500 }))
print("Deleted:", players:delete({ level = { ["$lt"] = 10 } }))

-- Moving coins between two players, rolled back if either side fails
local tx = gameDB:beginTransaction()
local fromCount = tx:update("players", { username = "Mage1" }, { coins = 1000 })
local toCount = tx:update("players", { username = "Warrior2" }, { coins = 2700 })
if fromCount == 1 and toCount == 1 then
	tx:commit()
else
	tx:rollback()
end

local tx2 = gameDB:beginTransaction()
tx2:update("players", { class = "mage" }, { level = 50 })
tx2:rollback()
print("Mage level after rollback:", players:find({ username = "Mage1" })[1].level)

local stats = players:aggregate({
	count = {},
	sum = { field = "coins" },
	avg = { field = "level" },
	min = { field = "level" },
	max = { field = "coins" },
})
print(`{stats.count} players, {stats.sum} coins total, avg level {string.format("%.2f", stats.avg)}`)

local backup = gameDB:backup()
local before = players:count()
players:delete({})
gameDB:restore(backup)
players = gameDB:getTable("players")
print("Restored:", players:count() == before)

if gameDB.dataStore then
	local ok, saveErr = gameDB:save()
	print("Saved to DataStore:", ok, saveErr)
end
