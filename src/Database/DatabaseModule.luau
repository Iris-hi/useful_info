local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local DatabaseModule = {}

local Database = {}
Database.__index = Database

local Table = {}
Table.__index = Table

local Index = {}
Index.__index = Index

local Transaction = {}
Transaction.__index = Transaction

local DataStoreAdapter = {}
DataStoreAdapter.__index = DataStoreAdapter

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function validateData(data, schema)
	if not schema then
		return true, nil
	end

	for field, rules in schema do
		local value = data[field]

		if value == nil then
			if rules.required then
				return false, `Field '{field}' is required`
			end
			continue
		end

		if rules.type and type(value) ~= rules.type then
			return false, `Field '{field}' must be of type {rules.type}, got {type(value)}`
		end
		if rules.maxLength and type(value) == "string" and #value > rules.maxLength then
			return false, `Field '{field}' exceeds maximum length of {rules.maxLength}`
		end
		if rules.min and type(value) == "number" and value < rules.min then
			return false, `Field '{field}' must be at least {rules.min}`
		end
		if rules.max and type(value) == "number" and value > rules.max then
			return false, `Field '{field}' must be at most {rules.max}`
		end
		if rules.enum and not table.find(rules.enum, value) then
			return false, `Field '{field}' must be one of: {table.concat(rules.enum, ", ")}`
		end
	end

	return true, nil
end

local function compare(value, op, target)
	if op == "$eq" then
		return value == target
	elseif op == "$ne" then
		return value ~= target
	elseif op == "$in" then
		return table.find(target, value) ~= nil
	elseif op == "$nin" then
		return table.find(target, value) == nil
	elseif op == "$regex" then
		return type(value) == "string" and string.match(value, target) ~= nil
	end

	-- Range operators only make sense when both sides are the same comparable type
	if type(value) ~= type(target) or (type(value) ~= "number" and type(value) ~= "string") then
		return false
	end

	if op == "$gt" then
		return value > target
	elseif op == "$gte" then
		return value >= target
	elseif op == "$lt" then
		return value < target
	elseif op == "$lte" then
		return value <= target
	end

	error(`Unknown query operator '{op}'`)
end

local function matchesQuery(record, query)
	if not query then
		return true
	end

	for field, condition in query do
		local value = record[field]

		if type(condition) == "table" then
			for op, target in condition do
				if not compare(value, op, target) then
					return false
				end
			end
		elseif value ~= condition then
			return false
		end
	end

	return true
end

function Index.new(field)
	return setmetatable({ field = field, values = {} }, Index)
end

function Index:add(id, value)
	if value == nil then
		return
	end

	local ids = self.values[value]
	if not ids then
		ids = {}
		self.values[value] = ids
	end
	table.insert(ids, id)
end

function Index:remove(id, value)
	local ids = self.values[value]
	if not ids then
		return
	end

	local i = table.find(ids, id)
	if i then
		table.remove(ids, i)
	end
	if #ids == 0 then
		self.values[value] = nil
	end
end

function Index:find(value)
	return self.values[value] or {}
end

function Table.new(name, schema, database)
	local self = setmetatable({}, Table)
	self.name = name
	self.schema = schema
	self.database = database
	self.records = {}
	self.indices = {}
	return self
end

function Table:markDirty()
	if self.database and self.database.dataStore then
		self.database.dataStore.isDirty = true
	end
end

function Table:rebuildIndices()
	for field, index in self.indices do
		table.clear(index.values)
		for id, record in self.records do
			index:add(id, record[field])
		end
	end
end

function Table:createIndex(field)
	if self.indices[field] then
		return false, `Index on field '{field}' already exists`
	end

	local index = Index.new(field)
	for id, record in self.records do
		index:add(id, record[field])
	end
	self.indices[field] = index
	return true, nil
end

function Table:insert(data)
	local valid, err = validateData(data, self.schema)
	if not valid then
		return nil, err
	end

	local id = data.id or HttpService:GenerateGUID(false)
	if self.records[id] then
		return nil, `Record with id '{id}' already exists`
	end

	local record = deepCopy(data)
	record.id = id
	record._createdAt = os.time()
	record._updatedAt = record._createdAt

	self.records[id] = record
	for field, index in self.indices do
		index:add(id, record[field])
	end
	self:markDirty()

	return deepCopy(record), nil
end

function Table:findById(id)
	return deepCopy(self.records[id])
end

-- Returns the live records, callers must copy before handing them out
function Table:match(query)
	local results = {}

	if query then
		for field, value in query do
			local index = self.indices[field]
			if index and type(value) ~= "table" then
				for _, id in index:find(value) do
					local record = self.records[id]
					if matchesQuery(record, query) then
						table.insert(results, record)
					end
				end
				return results
			end
		end
	end

	for _, record in self.records do
		if matchesQuery(record, query) then
			table.insert(results, record)
		end
	end
	return results
end

function Table:find(query, options)
	options = options or {}
	local results = self:match(query)

	if options.sort then
		local field = options.sort.field
		local desc = options.sort.order == "desc"

		table.sort(results, function(a, b)
			local x, y = a[field], b[field]
			if x == nil or y == nil then
				return y == nil and x ~= nil
			end
			if desc then
				return x > y
			end
			return x < y
		end)
	end

	local first = (options.offset or 0) + 1
	local last = options.limit and math.min(first + options.limit - 1, #results) or #results

	local page = {}
	for i = first, last do
		table.insert(page, deepCopy(results[i]))
	end
	return page
end

function Table:update(query, changes)
	local matched = self:match(query)

	-- Validate everything up front so a bad change doesn't leave half the records updated
	local updated = {}
	for i, record in matched do
		local new = table.clone(record)
		for field, value in changes do
			if field ~= "id" and field ~= "_createdAt" then
				new[field] = deepCopy(value)
			end
		end
		new._updatedAt = os.time()

		local valid, err = validateData(new, self.schema)
		if not valid then
			return 0, err
		end
		updated[i] = new
	end

	for i, old in matched do
		local new = updated[i]
		for field, index in self.indices do
			index:remove(old.id, old[field])
			index:add(old.id, new[field])
		end
		self.records[old.id] = new
	end

	if #matched > 0 then
		self:markDirty()
	end
	return #matched, nil
end

function Table:delete(query)
	local matched = self:match(query)

	for _, record in matched do
		for field, index in self.indices do
			index:remove(record.id, record[field])
		end
		self.records[record.id] = nil
	end

	if #matched > 0 then
		self:markDirty()
	end
	return #matched, nil
end

function Table:count(query)
	if query then
		return #self:match(query)
	end

	local count = 0
	for _ in self.records do
		count += 1
	end
	return count
end

function Table:aggregate(operations)
	local records = self:match(nil)
	local results = {}

	for op, config in operations do
		if op == "count" then
			results.count = #records
			continue
		end

		local total, count, min, max = 0, 0, nil, nil
		for _, record in records do
			local value = record[config.field]
			if type(value) == "number" then
				total += value
				count += 1
				min = if min == nil or value < min then value else min
				max = if max == nil or value > max then value else max
			end
		end

		if op == "sum" then
			results.sum = total
		elseif op == "avg" then
			results.avg = if count > 0 then total / count else 0
		elseif op == "min" then
			results.min = min
		elseif op == "max" then
			results.max = max
		end
	end

	return results
end

function Transaction.new(database)
	local self = setmetatable({}, Transaction)
	self.database = database
	self.done = false
	self.backup = {}

	for name, tbl in database.tables do
		self.backup[name] = deepCopy(tbl.records)
	end

	return self
end

function Transaction:getTable(name)
	if self.done then
		return nil, "Transaction already completed"
	end

	local tbl = self.database.tables[name]
	if not tbl then
		return nil, `Table '{name}' does not exist`
	end
	return tbl, nil
end

function Transaction:insert(tableName, data)
	local tbl, err = self:getTable(tableName)
	if not tbl then
		return nil, err
	end
	return tbl:insert(data)
end

function Transaction:update(tableName, query, changes)
	local tbl, err = self:getTable(tableName)
	if not tbl then
		return 0, err
	end
	return tbl:update(query, changes)
end

function Transaction:delete(tableName, query)
	local tbl, err = self:getTable(tableName)
	if not tbl then
		return 0, err
	end
	return tbl:delete(query)
end

function Transaction:commit()
	if self.done then
		return false, "Transaction already completed"
	end

	self.done = true
	self.backup = nil
	return true, nil
end

function Transaction:rollback()
	if self.done then
		return false, "Transaction already completed"
	end

	for name, records in self.backup do
		local tbl = self.database.tables[name]
		if tbl then
			tbl.records = records
			tbl:rebuildIndices()
			tbl:markDirty()
		end
	end

	self.done = true
	self.backup = nil
	return true, nil
end

function DataStoreAdapter.new(database, options)
	local self = setmetatable({}, DataStoreAdapter)
	self.database = database
	self.store = DataStoreService:GetDataStore(options.storeName or database.name)
	self.key = "database_" .. database.name
	self.saveInterval = options.saveInterval or 30
	self.retryAttempts = options.retryAttempts or 3
	self.retryDelay = options.retryDelay or 2
	self.autoSave = false
	self.isDirty = false

	if options.autoSave ~= false then
		self:startAutoSave()
	end

	game:BindToClose(function()
		if self.isDirty then
			self:save()
		end
	end)

	return self
end

function DataStoreAdapter:retry(callback)
	local ok, result
	for attempt = 1, self.retryAttempts do
		ok, result = pcall(callback)
		if ok then
			return true, result
		end
		if attempt < self.retryAttempts then
			task.wait(self.retryDelay * attempt)
		end
	end
	return false, result
end

function DataStoreAdapter:startAutoSave()
	if self.autoSave then
		return
	end
	self.autoSave = true

	task.spawn(function()
		while self.autoSave do
			task.wait(self.saveInterval)
			if self.autoSave and self.isDirty then
				local ok, err = self:save()
				if not ok then
					warn(`DataStore auto-save failed: {err}`)
				end
			end
		end
	end)
end

function DataStoreAdapter:stop()
	self.autoSave = false
end

function DataStoreAdapter:save(key)
	-- Cleared before the request so changes made while it's in flight still trigger the next save
	self.isDirty = false
	local data = self.database:backup()

	local ok, err = self:retry(function()
		self.store:SetAsync(key or self.key, data)
	end)

	if not ok then
		self.isDirty = true
		return false, err
	end
	return true, nil
end

function DataStoreAdapter:load(key)
	local ok, result = self:retry(function()
		return self.store:GetAsync(key or self.key)
	end)

	if not ok then
		return false, result
	end
	if result then
		return self.database:restore(result)
	end
	return true, nil
end

function DataStoreAdapter:saveTable(tableName, key)
	local tbl = self.database.tables[tableName]
	if not tbl then
		return false, `Table '{tableName}' does not exist`
	end

	local data = tbl:serialize()
	return self:retry(function()
		self.store:SetAsync(key or `table_{tableName}`, data)
	end)
end

function DataStoreAdapter:loadTable(tableName, key)
	local ok, result = self:retry(function()
		return self.store:GetAsync(key or `table_{tableName}`)
	end)

	if not ok then
		return false, result
	end
	if result then
		self.database.tables[tableName] = Table.deserialize(result, self.database)
	end
	return true, nil
end

function DataStoreAdapter:deleteData(key)
	return self:retry(function()
		return self.store:RemoveAsync(key or self.key)
	end)
end

function Table:serialize()
	local indexFields = {}
	for field in self.indices do
		table.insert(indexFields, field)
	end

	return {
		name = self.name,
		schema = self.schema,
		records = deepCopy(self.records),
		indices = indexFields,
	}
end

function Table.deserialize(data, database)
	local tbl = Table.new(data.name, data.schema, database)
	tbl.records = deepCopy(data.records or {})
	for _, field in data.indices or {} do
		tbl:createIndex(field)
	end
	return tbl
end

function Database.new(name, options)
	options = options or {}

	local self = setmetatable({}, Database)
	self.name = name
	self.tables = {}
	self.created = os.time()
	self.dataStore = nil

	if options.useDataStore then
		if not RunService:IsServer() then
			warn(`Database '{name}': DataStore persistence only works on the server, running in memory only`)
			return self
		end

		self.dataStore = DataStoreAdapter.new(self, options)

		if options.loadOnStart ~= false then
			local ok, err = self.dataStore:load()
			if not ok then
				warn(`Failed to load database '{name}' from DataStore: {err}`)
			end
		end
	end

	return self
end

function Database:createTable(name, schema)
	if self.tables[name] then
		return false, `Table '{name}' already exists`
	end

	self.tables[name] = Table.new(name, schema, self)
	return true, nil
end

function Database:dropTable(name)
	if not self.tables[name] then
		return false, `Table '{name}' does not exist`
	end

	self.tables[name] = nil
	if self.dataStore then
		self.dataStore.isDirty = true
	end
	return true, nil
end

function Database:getTable(name)
	return self.tables[name]
end

function Database:listTables()
	local names = {}
	for name in self.tables do
		table.insert(names, name)
	end
	return names
end

function Database:beginTransaction()
	return Transaction.new(self)
end

function Database:backup()
	local tables = {}
	for name, tbl in self.tables do
		tables[name] = tbl:serialize()
	end

	return {
		name = self.name,
		created = self.created,
		backupTime = os.time(),
		tables = tables,
	}
end

function Database:restore(backup)
	if type(backup) ~= "table" or type(backup.tables) ~= "table" then
		return false, "Invalid backup data"
	end

	table.clear(self.tables)
	for name, data in backup.tables do
		self.tables[name] = Table.deserialize(data, self)
	end
	self.created = backup.created or self.created

	return true, nil
end

function Database:save(key)
	if not self.dataStore then
		return false, "DataStore not enabled for this database"
	end
	return self.dataStore:save(key)
end

function Database:load(key)
	if not self.dataStore then
		return false, "DataStore not enabled for this database"
	end
	return self.dataStore:load(key)
end

function Database:saveTable(tableName, key)
	if not self.dataStore then
		return false, "DataStore not enabled for this database"
	end
	return self.dataStore:saveTable(tableName, key)
end

function Database:loadTable(tableName, key)
	if not self.dataStore then
		return false, "DataStore not enabled for this database"
	end
	return self.dataStore:loadTable(tableName, key)
end

function Database:enableAutoSave(enabled)
	if not self.dataStore then
		return false, "DataStore not enabled for this database"
	end

	if enabled == false then
		self.dataStore:stop()
	else
		self.dataStore:startAutoSave()
	end
	return true, nil
en

function DatabaseModule.createDatabase(name, options)
	return Database.new(name, options)
end

function DatabaseModule.Schema()
	return {
		string = function(options)
			options = options or {}
			return { type = "string", required = options.required, maxLength = options.maxLength, enum = options.enum }
		end,
		number = function(options)
			options = options or {}
			return { type = "number", required = options.required, min = options.min, max = options.max }
		end,
		boolean = function(options)
			return { type = "boolean", required = options and options.required }
		end,
		table = function(options)
			return { type = "table", required = options and options.required }
		end,
	}
end

DatabaseModule.Database = Database
DatabaseModule.Table = Table
DatabaseModule.Index = Index
DatabaseModule.Transaction = Transaction

return DatabaseModule
