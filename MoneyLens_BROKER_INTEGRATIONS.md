# MoneyLens Broker Integrations (Kite/Coin Style)

## Objective

Build a secure, read-mostly investment layer on top of MoneyLens while preserving local-first privacy.

## Integration tracks

1. Statement-first ingestion (CAS/contract note/parsers)
2. API connectors where user consent and platform terms allow
3. Unified holdings and cashflow projection layer

## Target capabilities

- Holdings sync and valuation timeline
- XIRR/CAGR/drawdown analytics
- Goal-linked investments
- Tax lot preview (STCG/LTCG)
- Portfolio rebalance nudges

## Proposed phases

### Phase 1

- Expand CAS parser fidelity (CAMS/KFintech variants)
- Add holdings data model + valuation snapshots
- Build portfolio dashboard screen

### Phase 2

- Optional broker API adapters (where available)
- Read-only token storage with strict scope policy
- Import conflict resolver and dedupe with existing transactions

### Phase 3

- Strategy simulation (SIP increase/cut scenarios)
- Tax-aware sell suggestions
- Auto-generated monthly wealth report

## Security requirements

- No trading actions from app (read-only integration)
- Connector-level consent ledger
- Token encryption in Keychain
- Signed audit records for imports

