local Crypto = require(script.Parent.CryptoModule)

print("SHA256('hello world'):", Crypto.sha256Hex("hello world"))
-- b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9

local password = "mySecurePassword123"
local encrypted = Crypto.encryptString("This is a secret message!", password)
print("Encrypted:", encrypted)

local decrypted, err = Crypto.decryptString(encrypted, password)
print("Decrypted:", decrypted or err)

local _, wrongErr = Crypto.decryptString(encrypted, "wrong password")
print("Wrong password:", wrongErr)

local key = Crypto.generateAESKey()
local ciphertext, iv = Crypto.aesEncrypt("Another secret message", key)
print("Key:", Crypto.bytesToHex(key))
print("IV:", Crypto.bytesToHex(iv))
print("Ciphertext:", Crypto.bytesToHex(ciphertext))

local plainBytes = Crypto.aesDecrypt(ciphertext, key, iv)
print("Decrypted:", Crypto.bytesToString(plainBytes))

local secret = "authenticationKey"
local message = "Important message that must not be tampered with"
local tag = Crypto.hmacSha256(secret, message)
print("HMAC:", Crypto.bytesToHex(tag))
print("Valid:", Crypto.verifyHmac(secret, message, tag))
print("Tampered:", Crypto.verifyHmac(secret, message .. "!", tag))
