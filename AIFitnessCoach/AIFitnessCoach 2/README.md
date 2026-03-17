# AI Fitness Coach (iOS Scaffold)

This folder contains a SwiftUI + SwiftData starter app for the product plan.

## Implemented now
- Onboarding with goals, activity, macros, allergies, and religious rule toggle.
- Hard dietary rule example: no meat on Thursday/Friday.
- Weekly workout generator with intensity control and day-level exercise details.
- Workout completion logging persisted in SwiftData.
- AI Coach tab with policy text and constraint capture behavior.
- Weekly meal view that enforces no-meat day rules.
- Biweekly weigh-in scheduling for fat-loss users.
- Progress tab to log weight and move next due date.
- HealthKit connect + sync flow (steps, active calories, heart rate, sleep totals).
- Fitbit OAuth connect/disconnect + sync flow (steps, calories, heart rate, sleep).

## Open in Xcode
1. Create a new iOS App project in Xcode named `AIFitnessCoach`.
2. Replace generated Swift files with files from this folder.
3. Ensure deployment target is iOS 17+.
4. Build and run.

## Required config for integrations
- Add `NSHealthShareUsageDescription` in `Info.plist`.
- Enable HealthKit capability in the app target.
- Add Fitbit keys in `Info.plist`:
  - `FitbitClientID`
  - `FitbitRedirectURI` (custom scheme redirect, for example `aifitnesscoach://fitbit-callback`)
- Add URL scheme for your redirect scheme under target URL Types.

## Next build steps
- Replace local chat stub with backend AI endpoint.
