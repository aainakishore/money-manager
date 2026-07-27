# MoneyLens Security Architecture (Implementation Plan)

## Security goals

- Local-first by default
- Defense in depth for stored finance data
- Explicit consent for all external integrations
- Safe backups and reliable restore

## Layers

1. Device lock + biometric gate (already implemented)
2. App-level encryption envelope (next)
3. Secret/token vault isolation (next)
4. Audit trail + tamper checks (next)
5. Integration permissions policy (next)

## Hardening roadmap

### Phase 1

- Move backup encryption from simple XOR to authenticated encryption (AES-GCM + PBKDF2/Argon2 key derivation)
- Add backup format versioning + checksum
- Add explicit restore dry-run verifier

### Phase 2

- Encrypt all persisted transaction/budget/action files at rest
- Store data key in Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
- Add sensitive screen redaction when app goes background

### Phase 3

- Add append-only audit log for import/merge/restore operations
- Add optional panic lock mode
- Add connector-specific token scopes and TTL enforcement

## Current state summary

- Face ID/passcode lock: done
- Encrypted backup + restore flow with preview: done (MVP)
- Dedupe review with manual merge decisions: done
- Local LLM mode with endpoint verification: done

