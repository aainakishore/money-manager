# MoneyLens - AI Spending Coach (Offline)

## Implemented now

- `Coach` tab in app (`MoneyLens/Views/CoachView.swift`)
- Offline deterministic response engine (`MoneyLens/Services/AICoachService.swift`)
- Suggested questions and chat-style interface

## Current supported questions

- Why did this month / last month cost more?
- Weekly average on food spend
- Am I on track this month?
- Recurring subscriptions summary

## Privacy model

- Uses local `SpendingStore` transactions only
- No server call required
- No external API key required

## Next phase

- Add optional on-device LLM runtime for richer language while keeping numeric calculations deterministic.

