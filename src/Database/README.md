# Database

A small in-memory database for Roblox, with optional DataStore saving. Tables have optional schemas, indexes, Mongo-style queries and transactions.

## Usage

```luau
local DB = require(script.Parent.DatabaseModule)
local Schema = DB.Schema()

local database = DB.createDatabase("GameData", {
	useDataStore = true,
	storeName = "GameData_v1",
	saveInterval = 30,
})

database:createTable("players", {
	username = Schema.string({ required = true, maxLength = 20 }),
	level = Schema.number({ required = true, min = 1, max = 100 }),
	class = Schema.string({ enum = { "warrior", "mage", "archer" } }),
	isVIP = Schema.boolean(),
	inventory = Schema.table(),
})

local players = database:getTable("players")
players:createIndex("username")

local player, err = players:insert({ username = "Player1", level = 5, class = "mage" })

players:find({ level = { ["$gte"] = 10 } }, { sort = { field = "level", order = "desc" }, limit = 10 })
players:update({ username = "Player1" }, { level = 6 })
players:delete({ level = { ["$lt"] = 2 } })
```

## Database options

| Option | Default | |
| --- | --- | --- |
| `useDataStore` | `false` | Save to a DataStore. Server only. |
| `storeName` | database name | DataStore name |
| `autoSave` | `true` | Save every `saveInterval` seconds when something changed |
| `saveInterval` | `30` | Seconds |
| `loadOnStart` | `true` | Load saved data inside `createDatabase`. This yields. |
| `retryAttempts` / `retryDelay` | `3` / `2` | Retry count and base delay for DataStore calls |

Unsaved changes are also saved on `BindToClose`.

## Tables

| Method | Returns |
| --- | --- |
| `insert(data)` | `record?, error?`. Adds `id` (GUID unless you pass one), `_createdAt`, `_updatedAt` |
| `findById(id)` | `record?` |
| `find(query?, { sort?, limit?, offset? })` | `{record}` |
| `update(query, changes)` | `count, error?`. All matches are validated before any are changed |
| `delete(query)` | `count` |
| `count(query?)` | `number` |
| `aggregate({ count = {}, sum = { field = "coins" }, ... })` | supports `count`, `sum`, `avg`, `min`, `max` |
| `createIndex(field)` | `ok, error?` |

Records are copied on the way in and out, so changing a returned record doesn't change the stored one.

### Query operators

A plain value means equality. A table can use `$eq`, `$ne`, `$gt`, `$gte`, `$lt`, `$lte`, `$in`, `$nin` and `$regex` (a Lua pattern, not a real regex). If a query field has an index and an equality condition, the index is used instead of scanning the whole table.

## Transactions

```luau
local tx = database:beginTransaction()
tx:update("players", { username = "A" }, { coins = 100 })
tx:update("players", { username = "B" }, { coins = 300 })
tx:commit() -- or tx:rollback()
```

`beginTransaction` takes a snapshot of every table, and `rollback` restores it. Any changes made outside the transaction in the meantime get rolled back too, so keep transactions short.

## Persistence

`save`, `load`, `saveTable`, `loadTable`, `backup`, `restore(backup)` and `enableAutoSave(bool)` are all on the database object.

The whole database is stored under one DataStore key, so it has to fit within the 4 MB value limit. Use it for shared game data like leaderboards, config or server logs. Per-player save data should use a key per player.
