# Luau Modules

A few modules I've written for Roblox projects.

| Module | What it does |
| --- | --- |
| [Cryptographic](src/Cryptographic/) | SHA-256, HMAC-SHA256 and AES-256-CBC written in pure Luau |
| [Database](src/Database/) | In-memory tables with schemas, indexes, queries, transactions and DataStore saving |
| [GuiClickOutside](src/GuiClickOutside/) | Closes a ScreenGui when the player clicks or taps outside of it |

## Cryptographic

```luau
local Crypto = require(path.to.CryptoModule)

local encrypted = Crypto.encryptString("Hello, World!", "password123")
local decrypted, err = Crypto.decryptString(encrypted, "password123")

print(Crypto.sha256Hex("hello world"))
```

## Database

```luau
local DB = require(path.to.DatabaseModule)
local Schema = DB.Schema()

local database = DB.createDatabase("GameData", { useDataStore = true })

database:createTable("users", {
	username = Schema.string({ required = true, maxLength = 20 }),
	level = Schema.number({ min = 1, max = 100 }),
	coins = Schema.number({ min = 0 }),
})

local users = database:getTable("users")
users:insert({ username = "Player1", level = 5, coins = 1000 })
users:update({ username = "Player1" }, { coins = 1500 })
local highLevel = users:find({ level = { ["$gte"] = 10 } })
```

## GuiClickOutside

```luau
local GuiClickOutside = require(path.to.GuiClickOutside)
local playerGui = game.Players.LocalPlayer:WaitForChild("PlayerGui")

GuiClickOutside.register(playerGui:WaitForChild("Store"), "animate_up")
GuiClickOutside.register(playerGui:WaitForChild("Notification"), "fade_out")
```

Each folder has its own README with the full API and an `Example.luau`.

## License

MIT, see [LICENSE](LICENSE).
