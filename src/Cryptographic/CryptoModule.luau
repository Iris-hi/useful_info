local HttpService = game:GetService("HttpService")

local CryptoModule = {}

local MOD = 2 ^ 32

local SHA256_K = {
	0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
	0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
	0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
	0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
	0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
	0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
	0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
	0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local SHA256_H0 = {
	0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
}

local SBOX = {
	0x63, 0x7c, 0x77, 0x7b, 0xf2, 0x6b, 0x6f, 0xc5, 0x30, 0x01, 0x67, 0x2b, 0xfe, 0xd7, 0xab, 0x76,
	0xca, 0x82, 0xc9, 0x7d, 0xfa, 0x59, 0x47, 0xf0, 0xad, 0xd4, 0xa2, 0xaf, 0x9c, 0xa4, 0x72, 0xc0,
	0xb7, 0xfd, 0x93, 0x26, 0x36, 0x3f, 0xf7, 0xcc, 0x34, 0xa5, 0xe5, 0xf1, 0x71, 0xd8, 0x31, 0x15,
	0x04, 0xc7, 0x23, 0xc3, 0x18, 0x96, 0x05, 0x9a, 0x07, 0x12, 0x80, 0xe2, 0xeb, 0x27, 0xb2, 0x75,
	0x09, 0x83, 0x2c, 0x1a, 0x1b, 0x6e, 0x5a, 0xa0, 0x52, 0x3b, 0xd6, 0xb3, 0x29, 0xe3, 0x2f, 0x84,
	0x53, 0xd1, 0x00, 0xed, 0x20, 0xfc, 0xb1, 0x5b, 0x6a, 0xcb, 0xbe, 0x39, 0x4a, 0x4c, 0x58, 0xcf,
	0xd0, 0xef, 0xaa, 0xfb, 0x43, 0x4d, 0x33, 0x85, 0x45, 0xf9, 0x02, 0x7f, 0x50, 0x3c, 0x9f, 0xa8,
	0x51, 0xa3, 0x40, 0x8f, 0x92, 0x9d, 0x38, 0xf5, 0xbc, 0xb6, 0xda, 0x21, 0x10, 0xff, 0xf3, 0xd2,
	0xcd, 0x0c, 0x13, 0xec, 0x5f, 0x97, 0x44, 0x17, 0xc4, 0xa7, 0x7e, 0x3d, 0x64, 0x5d, 0x19, 0x73,
	0x60, 0x81, 0x4f, 0xdc, 0x22, 0x2a, 0x90, 0x88, 0x46, 0xee, 0xb8, 0x14, 0xde, 0x5e, 0x0b, 0xdb,
	0xe0, 0x32, 0x3a, 0x0a, 0x49, 0x06, 0x24, 0x5c, 0xc2, 0xd3, 0xac, 0x62, 0x91, 0x95, 0xe4, 0x79,
	0xe7, 0xc8, 0x37, 0x6d, 0x8d, 0xd5, 0x4e, 0xa9, 0x6c, 0x56, 0xf4, 0xea, 0x65, 0x7a, 0xae, 0x08,
	0xba, 0x78, 0x25, 0x2e, 0x1c, 0xa6, 0xb4, 0xc6, 0xe8, 0xdd, 0x74, 0x1f, 0x4b, 0xbd, 0x8b, 0x8a,
	0x70, 0x3e, 0xb5, 0x66, 0x48, 0x03, 0xf6, 0x0e, 0x61, 0x35, 0x57, 0xb9, 0x86, 0xc1, 0x1d, 0x9e,
	0xe1, 0xf8, 0x98, 0x11, 0x69, 0xd9, 0x8e, 0x94, 0x9b, 0x1e, 0x87, 0xe9, 0xce, 0x55, 0x28, 0xdf,
	0x8c, 0xa1, 0x89, 0x0d, 0xbf, 0xe6, 0x42, 0x68, 0x41, 0x99, 0x2d, 0x0f, 0xb0, 0x54, 0xbb, 0x16,
}

local INV_SBOX = {
	0x52, 0x09, 0x6a, 0xd5, 0x30, 0x36, 0xa5, 0x38, 0xbf, 0x40, 0xa3, 0x9e, 0x81, 0xf3, 0xd7, 0xfb,
	0x7c, 0xe3, 0x39, 0x82, 0x9b, 0x2f, 0xff, 0x87, 0x34, 0x8e, 0x43, 0x44, 0xc4, 0xde, 0xe9, 0xcb,
	0x54, 0x7b, 0x94, 0x32, 0xa6, 0xc2, 0x23, 0x3d, 0xee, 0x4c, 0x95, 0x0b, 0x42, 0xfa, 0xc3, 0x4e,
	0x08, 0x2e, 0xa1, 0x66, 0x28, 0xd9, 0x24, 0xb2, 0x76, 0x5b, 0xa2, 0x49, 0x6d, 0x8b, 0xd1, 0x25,
	0x72, 0xf8, 0xf6, 0x64, 0x86, 0x68, 0x98, 0x16, 0xd4, 0xa4, 0x5c, 0xcc, 0x5d, 0x65, 0xb6, 0x92,
	0x6c, 0x70, 0x48, 0x50, 0xfd, 0xed, 0xb9, 0xda, 0x5e, 0x15, 0x46, 0x57, 0xa7, 0x8d, 0x9d, 0x84,
	0x90, 0xd8, 0xab, 0x00, 0x8c, 0xbc, 0xd3, 0x0a, 0xf7, 0xe4, 0x58, 0x05, 0xb8, 0xb3, 0x45, 0x06,
	0xd0, 0x2c, 0x1e, 0x8f, 0xca, 0x3f, 0x0f, 0x02, 0xc1, 0xaf, 0xbd, 0x03, 0x01, 0x13, 0x8a, 0x6b,
	0x3a, 0x91, 0x11, 0x41, 0x4f, 0x67, 0xdc, 0xea, 0x97, 0xf2, 0xcf, 0xce, 0xf0, 0xb4, 0xe6, 0x73,
	0x96, 0xac, 0x74, 0x22, 0xe7, 0xad, 0x35, 0x85, 0xe2, 0xf9, 0x37, 0xe8, 0x1c, 0x75, 0xdf, 0x6e,
	0x47, 0xf1, 0x1a, 0x71, 0x1d, 0x29, 0xc5, 0x89, 0x6f, 0xb7, 0x62, 0x0e, 0xaa, 0x18, 0xbe, 0x1b,
	0xfc, 0x56, 0x3e, 0x4b, 0xc6, 0xd2, 0x79, 0x20, 0x9a, 0xdb, 0xc0, 0xfe, 0x78, 0xcd, 0x5a, 0xf4,
	0x1f, 0xdd, 0xa8, 0x33, 0x88, 0x07, 0xc7, 0x31, 0xb1, 0x12, 0x10, 0x59, 0x27, 0x80, 0xec, 0x5f,
	0x60, 0x51, 0x7f, 0xa9, 0x19, 0xb5, 0x4a, 0x0d, 0x2d, 0xe5, 0x7a, 0x9f, 0x93, 0xc9, 0x9c, 0xef,
	0xa0, 0xe0, 0x3b, 0x4d, 0xae, 0x2a, 0xf5, 0xb0, 0xc8, 0xeb, 0xbb, 0x3c, 0x83, 0x53, 0x99, 0x61,
	0x17, 0x2b, 0x04, 0x7e, 0xba, 0x77, 0xd6, 0x26, 0xe1, 0x69, 0x14, 0x63, 0x55, 0x21, 0x0c, 0x7d,
}

local function stringToBytes(str)
	local bytes = table.create(#str)
	for i = 1, #str do
		bytes[i] = string.byte(str, i)
	end
	return bytes
end

local function bytesToString(bytes)
	local chars = table.create(#bytes)
	for i, byte in bytes do
		chars[i] = string.char(byte)
	end
	return table.concat(chars)
end

local function toBytes(data)
	if type(data) == "string" then
		return stringToBytes(data)
	end
	return data
end

local function concatBytes(...)
	local result = {}
	for _, bytes in { ... } do
		table.move(bytes, 1, #bytes, #result + 1, result)
	end
	return result
end

local function slice(bytes, first, last)
	return table.move(bytes, first, last or #bytes, 1, {})
end

-- Compares every byte even after a mismatch so the time taken doesn't leak where they differ
local function secureCompare(a, b)
	if #a ~= #b then
		return false
	end

	local diff = 0
	for i = 1, #a do
		diff = bit32.bor(diff, bit32.bxor(a[i], b[i]))
	end
	return diff == 0
end

local function xorBytes(a, b)
	local result = table.create(16)
	for i = 1, 16 do
		result[i] = bit32.bxor(a[i], b[i])
	end
	return result
end

local function addPadding(data)
	local padLen = 16 - (#data % 16)
	local padded = table.clone(data)
	for _ = 1, padLen do
		table.insert(padded, padLen)
	end
	return padded
end

local function removePadding(data)
	local padLen = data[#data]
	if not padLen or padLen < 1 or padLen > 16 or padLen > #data then
		return nil, "Invalid padding"
	end

	for i = #data - padLen + 1, #data do
		if data[i] ~= padLen then
			return nil, "Invalid padding"
		end
	end

	return slice(data, 1, #data - padLen)
end

local function rotr(n, b)
	return bit32.bor(bit32.rshift(n, b), bit32.lshift(n, 32 - b))
end

local function sha256(data)
	local h = table.clone(SHA256_H0)
	local bitLen = #data * 8

	local msg = table.clone(data)
	table.insert(msg, 0x80)
	while #msg % 64 ~= 56 do
		table.insert(msg, 0)
	end

	-- 64-bit big endian length. Lua numbers can't shift past 32 bits, so the high word is done by division
	local high = math.floor(bitLen / MOD)
	for i = 3, 0, -1 do
		table.insert(msg, bit32.band(bit32.rshift(high, i * 8), 0xFF))
	end
	for i = 3, 0, -1 do
		table.insert(msg, bit32.band(bit32.rshift(bitLen % MOD, i * 8), 0xFF))
	end

	local w = table.create(64)
	for chunk = 1, #msg, 64 do
		for i = 1, 16 do
			local j = chunk + (i - 1) * 4
			w[i] = bit32.bor(bit32.lshift(msg[j], 24), bit32.lshift(msg[j + 1], 16), bit32.lshift(msg[j + 2], 8), msg[j + 3])
		end

		for i = 17, 64 do
			local s0 = bit32.bxor(rotr(w[i - 15], 7), rotr(w[i - 15], 18), bit32.rshift(w[i - 15], 3))
			local s1 = bit32.bxor(rotr(w[i - 2], 17), rotr(w[i - 2], 19), bit32.rshift(w[i - 2], 10))
			w[i] = (w[i - 16] + s0 + w[i - 7] + s1) % MOD
		end

		local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]

		for i = 1, 64 do
			local s1 = bit32.bxor(rotr(e, 6), rotr(e, 11), rotr(e, 25))
			local ch = bit32.bxor(bit32.band(e, f), bit32.band(bit32.bnot(e), g))
			local temp1 = (hh + s1 + ch + SHA256_K[i] + w[i]) % MOD
			local s0 = bit32.bxor(rotr(a, 2), rotr(a, 13), rotr(a, 22))
			local maj = bit32.bxor(bit32.band(a, b), bit32.band(a, c), bit32.band(b, c))
			local temp2 = (s0 + maj) % MOD

			hh, g, f, e, d, c, b, a = g, f, e, (d + temp1) % MOD, c, b, a, (temp1 + temp2) % MOD
		end

		h[1] = (h[1] + a) % MOD
		h[2] = (h[2] + b) % MOD
		h[3] = (h[3] + c) % MOD
		h[4] = (h[4] + d) % MOD
		h[5] = (h[5] + e) % MOD
		h[6] = (h[6] + f) % MOD
		h[7] = (h[7] + g) % MOD
		h[8] = (h[8] + hh) % MOD
	end

	local digest = table.create(32)
	for _, word in h do
		for i = 3, 0, -1 do
			table.insert(digest, bit32.band(bit32.rshift(word, i * 8), 0xFF))
		end
	end
	return digest
end

local function hmac(key, message)
	if #key > 64 then
		key = sha256(key)
	end

	local inner = table.create(64)
	local outer = table.create(64)
	for i = 1, 64 do
		local byte = key[i] or 0
		inner[i] = bit32.bxor(byte, 0x36)
		outer[i] = bit32.bxor(byte, 0x5C)
	end

	return sha256(concatBytes(outer, sha256(concatBytes(inner, message))))
end

-- Roblox doesn't give scripts access to a CSPRNG. GUIDs are the best randomness source
-- we have, so they're hashed together and the digest is used as the random output.
local function randomBytes(length)
	local bytes = {}
	while #bytes < length do
		local seed = HttpService:GenerateGUID(false) .. HttpService:GenerateGUID(false) .. os.clock()
		for _, byte in sha256(stringToBytes(seed)) do
			if #bytes == length then
				break
			end
			table.insert(bytes, byte)
		end
	end
	return bytes
end

local function gmul(a, b)
	local p = 0
	for _ = 1, 8 do
		if bit32.band(b, 1) ~= 0 then
			p = bit32.bxor(p, a)
		end
		local carry = bit32.band(a, 0x80) ~= 0
		a = bit32.band(bit32.lshift(a, 1), 0xFF)
		if carry then
			a = bit32.bxor(a, 0x1B)
		end
		b = bit32.rshift(b, 1)
	end
	return p
end

-- AES-256: 8 key words, 14 rounds, 60 words of expanded key
local function expandKey(key)
	local words = {}
	for i = 1, 8 do
		words[i] = slice(key, (i - 1) * 4 + 1, i * 4)
	end

	local rcon = 1
	for i = 9, 60 do
		local temp = table.clone(words[i - 1])

		if i % 8 == 1 then
			temp = { SBOX[temp[2] + 1], SBOX[temp[3] + 1], SBOX[temp[4] + 1], SBOX[temp[1] + 1] }
			temp[1] = bit32.bxor(temp[1], rcon)
			rcon = gmul(rcon, 2)
		elseif i % 8 == 5 then
			for j = 1, 4 do
				temp[j] = SBOX[temp[j] + 1]
			end
		end

		local prev = words[i - 8]
		words[i] = {
			bit32.bxor(prev[1], temp[1]),
			bit32.bxor(prev[2], temp[2]),
			bit32.bxor(prev[3], temp[3]),
			bit32.bxor(prev[4], temp[4]),
		}
	end

	return words
end

-- State is kept as a flat 16 byte array in column order, same layout as the input block
local function addRoundKey(state, words, round)
	for col = 0, 3 do
		local word = words[round * 4 + col + 1]
		for row = 1, 4 do
			local i = col * 4 + row
			state[i] = bit32.bxor(state[i], word[row])
		end
	end
end

local function subBytes(state, box)
	for i = 1, 16 do
		state[i] = box[state[i] + 1]
	end
end

local function shiftRows(state, inverse)
	local copy = table.clone(state)
	for row = 1, 3 do
		for col = 0, 3 do
			local from = inverse and (col - row) % 4 or (col + row) % 4
			state[col * 4 + row + 1] = copy[from * 4 + row + 1]
		end
	end
end

local function mixColumns(state, inverse)
	for col = 0, 3 do
		local i = col * 4
		local s0, s1, s2, s3 = state[i + 1], state[i + 2], state[i + 3], state[i + 4]

		if inverse then
			state[i + 1] = bit32.bxor(gmul(s0, 14), gmul(s1, 11), gmul(s2, 13), gmul(s3, 9))
			state[i + 2] = bit32.bxor(gmul(s0, 9), gmul(s1, 14), gmul(s2, 11), gmul(s3, 13))
			state[i + 3] = bit32.bxor(gmul(s0, 13), gmul(s1, 9), gmul(s2, 14), gmul(s3, 11))
			state[i + 4] = bit32.bxor(gmul(s0, 11), gmul(s1, 13), gmul(s2, 9), gmul(s3, 14))
		else
			state[i + 1] = bit32.bxor(gmul(s0, 2), gmul(s1, 3), s2, s3)
			state[i + 2] = bit32.bxor(s0, gmul(s1, 2), gmul(s2, 3), s3)
			state[i + 3] = bit32.bxor(s0, s1, gmul(s2, 2), gmul(s3, 3))
			state[i + 4] = bit32.bxor(gmul(s0, 3), s1, s2, gmul(s3, 2))
		end
	end
end

local function encryptBlock(block, words)
	local state = table.clone(block)

	addRoundKey(state, words, 0)
	for round = 1, 13 do
		subBytes(state, SBOX)
		shiftRows(state, false)
		mixColumns(state, false)
		addRoundKey(state, words, round)
	end
	subBytes(state, SBOX)
	shiftRows(state, false)
	addRoundKey(state, words, 14)

	return state
end

local function decryptBlock(block, words)
	local state = table.clone(block)

	addRoundKey(state, words, 14)
	for round = 13, 1, -1 do
		shiftRows(state, true)
		subBytes(state, INV_SBOX)
		addRoundKey(state, words, round)
		mixColumns(state, true)
	end
	shiftRows(state, true)
	subBytes(state, INV_SBOX)
	addRoundKey(state, words, 0)

	return state
end

local function cbcEncrypt(plaintext, key, iv)
	local data = addPadding(plaintext)
	local words = expandKey(key)
	local ciphertext = table.create(#data)
	local prev = iv

	for i = 1, #data, 16 do
		prev = encryptBlock(xorBytes(slice(data, i, i + 15), prev), words)
		table.move(prev, 1, 16, i, ciphertext)
	end

	return ciphertext
end

local function cbcDecrypt(ciphertext, key, iv)
	local words = expandKey(key)
	local plaintext = table.create(#ciphertext)
	local prev = iv

	for i = 1, #ciphertext, 16 do
		local block = slice(ciphertext, i, i + 15)
		table.move(xorBytes(decryptBlock(block, words), prev), 1, 16, i, plaintext)
		prev = block
	end

	return removePadding(plaintext)
end

local function checkKeyAndIv(key, iv)
	if #key ~= 32 then
		return "Key must be exactly 32 bytes for AES-256"
	end
	if #iv ~= 16 then
		return "IV must be exactly 16 bytes"
	end
	return nil
end

function CryptoModule.generateAESKey()
	return randomBytes(32)
end

function CryptoModule.generateIV()
	return randomBytes(16)
end

function CryptoModule.sha256(data)
	return sha256(toBytes(data))
end

function CryptoModule.sha256Hex(data)
	return CryptoModule.bytesToHex(sha256(toBytes(data)))
end

function CryptoModule.hmacSha256(key, message)
	return hmac(toBytes(key), toBytes(message))
end

function CryptoModule.aesEncrypt(plaintext, key, iv)
	key = toBytes(key)
	iv = if iv then toBytes(iv) else randomBytes(16)

	local err = checkKeyAndIv(key, iv)
	if err then
		return nil, nil, err
	end

	return cbcEncrypt(toBytes(plaintext), key, iv), iv, nil
end

function CryptoModule.aesDecrypt(ciphertext, key, iv)
	ciphertext = toBytes(ciphertext)
	key = toBytes(key)
	iv = toBytes(iv)

	local err = checkKeyAndIv(key, iv)
	if err then
		return nil, err
	end
	if #ciphertext == 0 or #ciphertext % 16 ~= 0 then
		return nil, "Ciphertext length must be a non-zero multiple of 16 bytes"
	end

	return cbcDecrypt(ciphertext, key, iv)
end

function CryptoModule.bytesToHex(bytes)
	local hex = table.create(#bytes)
	for i, byte in bytes do
		hex[i] = string.format("%02x", byte)
	end
	return table.concat(hex)
end

function CryptoModule.hexToBytes(hex: string)
	if #hex % 2 ~= 0 then
		return nil, "Hex string must have even length"
	end

	local bytes = table.create(#hex // 2)
	for i = 1, #hex, 2 do
		local byte = tonumber(hex:sub(i, i + 1), 16)
		if not byte then
			return nil, "Invalid hex character"
		end
		table.insert(bytes, byte)
	end
	return bytes, nil
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_LOOKUP = {}
for i = 1, #B64 do
	B64_LOOKUP[B64:byte(i)] = i - 1
end

function CryptoModule.bytesToBase64(bytes)
	local out = {}

	for i = 1, #bytes, 3 do
		local b1, b2, b3 = bytes[i], bytes[i + 1], bytes[i + 2]
		local n = bit32.bor(bit32.lshift(b1, 16), bit32.lshift(b2 or 0, 8), b3 or 0)

		for j = 18, 0, -6 do
			local idx = bit32.band(bit32.rshift(n, j), 0x3F) + 1
			table.insert(out, B64:sub(idx, idx))
		end

		if not b3 then
			out[#out] = "="
		end
		if not b2 then
			out[#out - 1] = "="
		end
	end

	return table.concat(out)
end

function CryptoModule.base64ToBytes(b64)
	b64 = b64:gsub("=+$", "")

	local bytes = {}
	local n, bits = 0, 0
	for i = 1, #b64 do
		local value = B64_LOOKUP[b64:byte(i)]
		if not value then
			return nil, "Invalid base64 character"
		end

		n = bit32.bor(bit32.lshift(n, 6), value)
		bits += 6
		if bits >= 8 then
			bits -= 8
			table.insert(bytes, bit32.band(bit32.rshift(n, bits), 0xFF))
			n = bit32.band(n, bit32.lshift(1, bits) - 1)
		end
	end

	return bytes, nil
end

CryptoModule.stringToBytes = stringToBytes
CryptoModule.bytesToString = bytesToString

-- Splits one HMAC per purpose out of the password so the encryption key and mac key are never the same.
-- This is salted but not a slow KDF, so weak passwords can still be brute forced offline.
local function deriveKeys(password, salt)
	local pass = toBytes(password)
	local encKey = hmac(pass, concatBytes(salt, stringToBytes("enc")))
	local macKey = hmac(pass, concatBytes(salt, stringToBytes("mac")))
	return encKey, macKey
end

-- Output layout: salt(16) .. iv(16) .. ciphertext .. hmac(32), base64 encoded
function CryptoModule.encryptString(plaintext, password)
	local salt = randomBytes(16)
	local iv = randomBytes(16)
	local encKey, macKey = deriveKeys(password, salt)

	local body = concatBytes(salt, iv, cbcEncrypt(toBytes(plaintext), encKey, iv))
	local tag = hmac(macKey, body)

	return CryptoModule.bytesToBase64(concatBytes(body, tag)), nil
end

function CryptoModule.decryptString(encrypted, password)
	local data, err = CryptoModule.base64ToBytes(encrypted)
	if not data then
		return nil, err
	end

	local cipherLen = #data - 64
	if cipherLen < 16 or cipherLen % 16 ~= 0 then
		return nil, "Encrypted data is malformed"
	end

	local salt = slice(data, 1, 16)
	local body = slice(data, 1, #data - 32)
	local tag = slice(data, #data - 31)
	local encKey, macKey = deriveKeys(password, salt)

	-- Check the tag before touching the ciphertext, otherwise padding errors become an oracle
	if not secureCompare(hmac(macKey, body), tag) then
		return nil, "Wrong password or data has been tampered with"
	end

	local plaintext, padErr = cbcDecrypt(slice(data, 33, #data - 32), encKey, slice(data, 17, 32))
	if not plaintext then
		return nil, padErr
	end

	return bytesToString(plaintext), nil
end

function CryptoModule.verifyHmac(key, message, expected)
	return secureCompare(CryptoModule.hmacSha256(key, message), toBytes(expected))
end

return CryptoModule
