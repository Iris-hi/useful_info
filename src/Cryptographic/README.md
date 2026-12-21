# Cryptographic

SHA-256, HMAC-SHA256 and AES-256-CBC in pure Luau, no external modules.

## Usage

```luau
local Crypto = require(script.Parent.CryptoModule)

-- Password based. The result is base64 and contains everything needed to decrypt it.
local encrypted = Crypto.encryptString("Hello, World!", "password")
local decrypted, err = Crypto.decryptString(encrypted, "password")

-- Hashing
Crypto.sha256Hex("hello world")
-- b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9

-- Raw AES with your own key
local key = Crypto.generateAESKey()
local ciphertext, iv = Crypto.aesEncrypt("secret data", key)
local plainBytes = Crypto.aesDecrypt(ciphertext, key, iv)

-- HMAC
local tag = Crypto.hmacSha256("key", "message")
Crypto.verifyHmac("key", "message", tag) -- true
```

## API

Anything that takes data accepts either a string or a byte array (`{number}`). Byte arrays are returned unless noted.

| Function | Returns |
| --- | --- |
| `encryptString(plaintext, password)` | base64 string |
| `decryptString(encrypted, password)` | `string?, error?` |
| `sha256(data)` | 32 bytes |
| `sha256Hex(data)` | hex string |
| `hmacSha256(key, message)` | 32 bytes |
| `verifyHmac(key, message, tag)` | `boolean`, compares in constant time |
| `aesEncrypt(plaintext, key, iv?)` | `ciphertext?, iv?, error?`. A random IV is used if none is passed |
| `aesDecrypt(ciphertext, key, iv)` | `plaintext?, error?` |
| `generateAESKey()` / `generateIV()` | 32 / 16 random bytes |
| `bytesToHex`, `hexToBytes`, `bytesToBase64`, `base64ToBytes`, `stringToBytes`, `bytesToString` | conversions |

## How encryptString works

1. A random 16 byte salt and IV are generated.
2. Two keys are derived from the password with HMAC-SHA256(password, salt .. "enc") and (password, salt .. "mac").
3. The plaintext is encrypted with AES-256-CBC and PKCS#7 padding.
4. An HMAC-SHA256 tag is computed over `salt .. iv .. ciphertext` and appended.

`decryptString` checks the tag before decrypting anything. That way a wrong password or modified data gets rejected without giving away padding errors.

## Limitations

- **Randomness.** Roblox doesn't expose a cryptographically secure RNG. Keys, IVs and salts come from hashing `HttpService:GenerateGUID()` output. That's fine for IVs and salts, but don't rely on generated keys for anything high stakes.
- **Key derivation isn't slow.** It's salted, but there's no PBKDF2/scrypt style stretching because that would be too slow in Luau. Weak passwords can still be brute forced if someone gets the ciphertext.
- **Speed.** Everything runs in Luau with `bit32`, so it works well for small payloads like save data or tokens, not megabytes.
- **Don't encrypt on the client to hide things from exploiters.** Anything the client can decrypt, the client can read.
