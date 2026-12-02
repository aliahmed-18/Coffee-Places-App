# Development of a Mobile App for Comparing Coffee Places & Managing Cafe Experiences

**ITCS 444 – Mobile Application Development · University of Bahrain · First Semester 2026-2027**

> App name: **Coffee Places** · Flutter package: `coffee_places_app`

Coffee Places is a Flutter app for two roles:

| Role | What they can do |
|------|------------------|
| **Coffee Explorer (Customer)** | Discover cafes, search & filter, compare 2–3 cafes side-by-side, save comparison lists, book tables (incl. weekly recurring), reschedule / cancel, subscribe to monthly Coffee Passes, rate cafes on 4 attributes with photos |
| **Cafe Owner / Barista** | Manage the branch profile (specs, amenities, photos), menu CRUD, Coffee Pass CRUD, redeem cups (monthly counter), booking calendar (Day / Week / Month), working hours & blocked slots, booking status workflow with proof photo, earnings dashboard with charts and Paid / Pending / Overdue expenses, reply to reviews |

---

## Run it

```bash
flutter pub get
flutter run -d chrome      # or: flutter run -d edge / an Android emulator
```

### Demo accounts (password: `Coffee123`)

| Role | Email |
|------|-------|
| Coffee Explorer | `sara@brew.bh` |
| Cafe Owner (Seef Study House) | `owner@brew.bh` |

The login screen also has **Quick demo login** buttons. Demo data (8 Bahraini cafes, menus, passes, bookings, reviews and 6 months of transactions) is created automatically on first launch. *Profile → Reset demo data* restores it at any time.

### Tests

```bash
flutter analyze   # no issues
flutter test      # unit tests + screen smoke tests for both roles
```

---

## Course topics used

The app only uses techniques taught in the course slides:

| Slide | Topic | Where it is used |
|-------|-------|------------------|
| 02 – Dart | Classes, enums, extensions, records, async/await | `lib/models/*` |
| 04 – Widgets | Card, ListView, GridView, Wrap, Stack, Chips, Slider, Switch, Dropdown, Date/Time pickers, SnackBar, AlertDialog | all screens |
| 05 – Navigation | Named routes + `onGenerateRoute` with arguments, `BottomNavigationBar`/`NavigationBar`, `TabBar` | `lib/routes.dart`, shells |
| 06 – Form Validation | `Form`, `GlobalKey<FormState>`, `TextFormField` validators | login, sign-up, profile, booking, menu, pass, transaction forms |
| 07 – ListView | `ListView.builder/separated`, `Dismissible` | lists everywhere |
| 08 – Classes, Futures & Local Storage | Model classes with `toMap/fromMap`, Futures | models, providers |
| 09 – Hive | Boxes, `put/get/delete`, `box.listenable()` | `lib/services/db.dart`, `lib/providers/box_notifier.dart` |
| 11 – State Management | `Provider`, `ChangeNotifier`, `MultiProvider`, `context.watch/read`, `Consumer` | `lib/providers/*`, `lib/main.dart` |
| 12 – Animation | `AnimationController`, `Tween`, `CurvedAnimation`, `TweenAnimationBuilder`, `AnimatedContainer/Opacity/Scale/Size/Switcher/Slide`, `Hero`, `PageRouteBuilder`, `Slide/Fade/ScaleTransition` | splash, page transitions, cards, charts, rings |

**Authentication** uses *local validated auth*, which the project description allows instead of Firebase Auth. Passwords are never stored in plain text: each user has a random salt and the app stores `SHA-256(salt + password)`.

**Charts** (revenue bars, sparklines, progress rings, score bars) are built from plain Flutter widgets with animations, so no chart package is needed.

---

## Rubric coverage

| # | Requirement | Implementation |
|---|-------------|----------------|
| 1 | Auth & role management | Login / sign-up with role cards, validation, password strength meter, salted hashing, session restore, role-based routing (`splash_screen.dart`, `auth_provider.dart`) |
| 2 | Profile & cafe branch management | Customer profile (photo, contact, roast, brew style, favourite drink photos); branch profile (name, area, capacity, tables, hours, Wi-Fi tier, outlets, noise, comfort, parking, outdoor, 3 drink prices, tags, interior/menu photos) |
| 3 | Role-based dashboards | Customer home (featured, category chips *Best for Study / Specialty V60 / Open Late*, compare shortcut, next visit, passes); Owner dashboard (today's bookings, active passes, revenue, branch profile status ring, today's timeline, ratings) |
| 4 | Service & Coffee Pass management | Menu CRUD (photo, category, price, availability, signature), Pass plan CRUD (cups/month, price, live preview, hide/show), members list with **+1 cup** redeem and undo |
| 5 | Scheduling & booking | Customer & barista bookings, availability-aware hourly slots, weekly recurring bookings, Day / Week / Month calendar views, working hours per weekday, blocked slots, reschedule, cancel, status workflow *Scheduled → In Progress → Completed* with proof photo and session counters |
| 6 | Earnings & financial tracking | Net profit card, 6-month income vs expense bar chart, category breakdown, transaction log with *Paid / Pending / Overdue* (auto-overdue after the due date), mark as paid, add/edit/delete; pass sales and booking deposits are logged automatically |
| 7 | Customer & owner dashboards | Booking status stepper, monthly cup counter rings and dots, attribute ratings (Coffee Quality, Wi-Fi Reliability, Study Vibe, Value for Money) with photo reviews, review history and owner replies |
| 8 | Side-by-side comparison & search | 2–3 cafe matrix across pricing, work & study, convenience and live ratings, with **BEST** highlighting and a winner trophy; saved comparison lists (e.g. *Exam Study Spots*); search plus filters for area, price range, Wi-Fi, study-friendly, outlets, quiet, open now / late, parking, outdoor, category, and sorting |
| 9 | Aesthetics & animations | Custom coffee palette and typography, animated splash, staggered list entry, Hero transitions, animated charts, counters and rings, animated compare tray |

Monthly Coffee Passes renew automatically every 30 days: the cup counter resets and the payment is logged as cafe income.

---

## Project structure

```
lib/
├── main.dart                 # Hive init, seed data, MultiProvider
├── routes.dart               # named routes + custom transitions
├── theme/app_theme.dart      # colours, typography, component themes
├── models/                   # AppUser, Cafe, MenuItem, PassPlan/Subscription, Booking, Review, Transaction, SavedList
├── services/                 # Hive boxes, auth hashing/validators, demo seed data
├── providers/                # Auth, Cafe (+search/filter), Compare, Booking, Pass, Finance
├── widgets/                  # shared UI: cafe cards, charts, photo picker, booking cards, common
└── screens/
    ├── auth/                 # splash, login, sign-up
    ├── customer/             # home, explore, compare, saved lists, activity, profile
    ├── owner/                # dashboard, calendar, availability, offerings, earnings, branch, reviews
    └── shared/               # cafe details, booking form, write review, account actions
```

### Packages

`provider`, `hive`, `hive_flutter` (taught in the course), `image_picker` (photos for profiles, cafes, reviews and proof photos) and `crypto` (password hashing).
