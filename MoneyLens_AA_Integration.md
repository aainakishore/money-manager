# MoneyLens - Account Aggregator (AA) Integration Plan

## Current status

AA support is represented in-app under `Sources` as a pre-integration state.

## What is needed before code-level live pull

- FIU onboarding and compliance workflow
- Sahamati ecosystem registration
- AA partner SDK selection
- Consent lifecycle and revocation handling

## In-app implementation already added

- AA section in `Sources` with user-facing status and onboarding reference
- Product copy to position AA as the long-term path for bank-grade transaction import

## Next implementation phase

1. Add consent status model (pending/active/revoked)
2. Add "Connect via AA" flow
3. Pull and map transactions to `SpendTransaction`
4. Dedupe against SMS/manual imports

