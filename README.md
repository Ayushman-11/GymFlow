# GymFlow

A gym management app built with Flutter + Firebase, designed for Indian gym owners and their members.

---

## Tech Stack

- **Flutter** (Dart)
- **Firebase** — Auth, Firestore, (Storage planned)
- **Provider** — state management
- **go_router** — navigation

---

## Features Implemented

### Authentication
- [x] Owner & Member sign up / login flows
- [x] Role-based routing (owner shell vs member shell)
- [x] Splash screen with animated logo (centered, fixed alignment)

### Owner Side
- [x] **Dashboard** — member stats (total, active, expired, pending), monthly revenue (₹), recent activity list, personalized greeting with owner's first name
- [x] **Members List** — searchable, real-time stream
- [x] **Add Member** — form with dynamic plan selection pulling live prices from Firestore
- [x] **Member Details** — view profile, payment history, status
- [x] **Payments Screen** — full transaction history with ₹ amounts
- [x] **Owner Profile** — gym name, owner info card
- [x] **Gym Settings** — owners can configure pricing plans (Monthly / 3M / 6M / Yearly) in ₹; changes reflect instantly in Add Member screen

### Member Side
- [x] Member home screen (membership status, expiry, plan info)
- [x] Member profile screen

### Data & Pricing
- [x] Currency changed from $ → ₹ across entire app
- [x] Pricing moved from hardcoded `MemberModel` getter → stored field on `MemberModel`, sourced from `GymModel.planPrices` map in Firestore
- [x] New members are enrolled at the gym's currently configured price (not a hardcoded default)
- [x] Default prices seeded into Firestore on gym creation: ₹1500 / ₹4000 / ₹7500 / ₹14000

---

## Planned Next

- [ ] **Attendance Marking** — owner marks daily attendance per member; members can view their own attendance history
- [ ] Edit Profile (owner name, gym logo)
- [x] Push notifications for expiring memberships (Supabase Edge Function + FCM)

---

## Project Structure

```
lib/
├── core/theme/         # AppColors, AppTextStyles
├── models/             # GymModel, MemberModel, UserModel, PaymentModel
├── providers/          # AuthProvider
├── router/             # go_router config
├── screens/
│   ├── auth/           # Splash, Onboarding, Login, Signup
│   ├── owner/          # Dashboard, Members, AddMember, MemberDetails, Payments, Profile, GymSettings
│   └── member/         # Home, Profile
├── services/           # FirestoreService
└── widgets/            # Shared UI components
```

---

## Getting Started

```bash
flutter pub get
flutter run
```

> Requires a connected Firebase project with Firestore and Auth enabled. Place your `google-services.json` in `android/app/`.

### Push Notifications Setup

1. Copy `.env.example` to `.env` and fill in:
	- `SUPABASE_URL`
	- `SUPABASE_ANON_KEY`
2. Configure Supabase Edge Function secrets for `send_push`:
	- `FIREBASE_PROJECT_ID`
	- `FIREBASE_CLIENT_EMAIL`
	- `FIREBASE_PRIVATE_KEY` (replace newlines with `\n`)
3. Deploy the function from `supabase/functions/send_push`.
