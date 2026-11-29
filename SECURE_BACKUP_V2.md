# PR 3: Transaction backup and financial integrity

## Format v2
Binary layout: ASCII MLBK2 (5 bytes) + random 16-byte salt + CryptoKit AES-GCM combined (12-byte nonce + ciphertext + 16-byte tag). PBKDF2-HMAC-SHA256, 600,000 iterations, 32-byte key. The magic and salt are authenticated as associated data. Minimum 12-character export passphrase, 50 MB maximum. A fresh salt and nonce are used every time. Keychain device encryption remains unchanged.

Legacy XOR/plaintext files require explicit opt-in and cannot be authenticated. New exports never use XOR. Re-export restored legacy transactions as v2. This is a transaction backup, not a full application backup. Web data portability and sync are separate work.

Restore validates payloads and merges by transaction UUID; existing IDs keep their current data, exact duplicates within the backup collapse, conflicting duplicates within the backup fail. Similar purchases with different IDs survive. Replace requires confirmation. Store writes atomically before changing in-memory state. Existing unreadable storage is not overwritten.

Production broker registry now refuses unconfigured connections instead of inserting mock holdings. Existing mock holdings cannot be reliably distinguished from manually recorded real holdings; review against broker statements rather than automatically deleting.

Tests: Swift unit tests including wrong passphrase, tampering, legacy opt-in, repeat purchases and ID conflicts; existing previously undiscovered tests enabled; Xcode simulator build. Verify on device: create encrypted backup, share to Files, preview with incorrect/correct password, merge, restore trusted legacy, and verify records after restarting. No automatic cloud sync.
