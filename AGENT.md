# AcmeBank — Project Guide

## Overview
AcmeBank is an iOS banking app that lets users sign in with Okta OIDC, view their
accounts and recent transactions, initiate transfers, manage cards, and pay bills.
The app is built with SwiftUI + MVVM + Coordinator on iOS 17+, using `URLSession`
async/await for networking and Keychain for secure token storage.

## Tech Stack
| Item | Value |
|------|-------|
| Platform | iOS 17+, Swift 5.10, Xcode 16+ |
| UI Framework | SwiftUI (`@main` App + `WindowGroup`) |
| Architecture | MVVM + Coordinator (`NavigationStack`) |
| Auth | Okta OIDC via `okta-mobile-swift` 2.x |
| Networking | `URLSession` + async/await |
| DI | Constructor injection (no service locator) |
| Notifications | `NotificationCenter` with typed wrappers |
| Project mechanism | XcodeGen (`project.yml`) — `.xcodeproj` is generated, not committed |
| Test framework | XCTest (unit) + XCUITest (critical UI flows) |
| Bundle ID | `com.acmebank.mobile` |

## How to Run Locally
```bash
git clone <repo>
cd MSC_MockBankingDemo03
./setup.sh        # installs xcodegen if missing, generates .xcodeproj, opens Xcode
```
Manual fallback:
```bash
brew install xcodegen && xcodegen generate && open AcmeBank.xcodeproj
```

## How to Run Tests
```bash
# In Xcode: ⌘U
# Via CLI:
xcodebuild test \
  -scheme AcmeBank \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

## Key Directory Structure
```
AcmeBank/
├── App/            # @main entry, AppCoordinator, RootView          (deferred)
├── Core/           # Auth, Networking, Notifications, Extensions    (deferred)
├── Domain/         # Models + Repository protocols                  (deferred)
├── Data/           # Remote + Mock repository implementations       (deferred)
├── Features/       # SwiftUI screens + ViewModels + Coordinators    (ContentView implemented)
├── DesignSystem/   # Colors, Typography, Assets                     (deferred)
└── Resources/      # Assets.xcassets, PrivacyInfo.xcprivacy         (stubs implemented)
AcmeBankTests/      # XCTest unit tests                              (1 bootstrap test)
project.yml         # XcodeGen declarative spec                      (implemented)
setup.sh            # One-shot project materialisation               (implemented)
```

## Planned Architecture

### MVVM + Coordinator (NavigationStack)
- **View** — SwiftUI `View` struct; renders `@Published` state, forwards intent to ViewModel. Zero business logic. *(deferred — future PR)*
- **ViewModel** — `final class: ObservableObject`; `@Published` state, calls repositories, posts `AppNotification`s. No SwiftUI imports. *(deferred — future PR)*
- **Coordinator** — `ObservableObject`; owns `NavigationPath`, creates child Views+ViewModels, drives push/present declaratively. *(deferred — future PR)*
- **Repository protocols** in `Domain/`; concrete implementations in `Data/`. ViewModels depend only on protocols. *(deferred — future PR)*

### Coordinator Hierarchy *(deferred — future PR)*
```
AppCoordinator → RootView
  ├── LoginCoordinator   (no session)
  └── TabBarCoordinator  (post-login TabView)
        ├── HomeCoordinator
        ├── TransferCoordinator
        ├── CardsCoordinator
        └── MoreCoordinator
```

### Auth — Okta OIDC *(deferred — future PR)*
- `AuthServiceProtocol`: `signIn()`, `signOut()`, `refreshTokenIfNeeded()`, `isSignedIn`
- Tokens persisted to Keychain via `KeychainStore`
- **Keychain note:** every `SecItem*` query MUST include `kSecUseDataProtectionKeychain: true` to work in CI simulator builds (`CODE_SIGNING_ALLOWED=NO`). Without this flag, keychain calls return `errSecMissingEntitlement` (-34018) in CI.

### Networking *(deferred — future PR)*
- `APIClient`: `URLSession` wrapper; `request<T: Decodable>(_ endpoint: APIRouter) async throws -> T`
- `APIRouter`: typed endpoint enum (accounts, transactions, transfers, bills)
- `APIError`: `unauthorized`, `clientError`, `serverError`, `networkUnavailable`
- `RequestInterceptor`: injects Bearer token; on refresh failure posts `AppNotification.sessionExpired`
- Base URL injected via xcconfig key `API_BASE_URL` — never hardcoded

### Design System *(deferred — future PR)*
- **Strictly monochrome:** navy + white + greys only — NO red/green semantic colours
- `Color.acmeNavy` (#1B2A4A), `acmeBackground` (#F2F3F5), `acmeSurface` (white), `acmeText` (#1A1A1A), `acmeSubtext` (#6B7280)
- Typography: `acmeTitle`, `acmeHeadline`, `acmeBody`, `acmeCaption`, `acmeMonoBalance` — all Dynamic-Type-scaled

### Testing Conventions
- **XCTest** (default): ViewModels, repositories, value-type helpers; ≥80% line coverage on `Core/` + `Features/`
- **XCUITest** (critical flows only): Login, Transfer, Sign-out; use accessibility identifiers (never text labels); mock network via `-UITestMode YES` launch argument

## Deferred Work
- Okta OIDC authentication (`AuthService`, `KeychainStore`, `UserSession`, `Okta.plist`)
- AppCoordinator, RootView, coordinator hierarchy
- Networking layer (`APIClient`, `APIRouter`, `APIError`, `RequestInterceptor`)
- Domain models (`Account`, `Transaction`, `Customer`, `TransferRequest`)
- Repository protocols + Mock + Remote implementations
- Feature screens: Login, Home/Dashboard, Accounts, Transfer, Cards, More
- Design system (`Colors.swift`, `Typography.swift`, full `Assets.xcassets`)
- Internal notifications (`AppNotification`, `NotificationPublisher`, `NotificationKey`)
- Core extensions (`Decimal+Currency`, `Date+Greeting`, `String+Initials`)
- XCUITest flows (Login, Transfer, Sign-out)
- SwiftLint (`.swiftlint.yml` with `-warnings-as-errors` in debug xcconfig)
- xcconfig / CI secrets injection (`API_BASE_URL`, `OKTA_*`)
- Localisation (`Localizable.strings`)
- Home Dashboard BFF integration (`GET /v1/home`, `HomeDashboard` model)

## Git Workflow

> **Default PR target branch: `develop`.** Every feature/refactor/docs PR
> opens against `develop`. PRs are only opened against `qa`, `uat`, or
> `main` for explicit promotion PRs.

**Branch model (`develop` → `qa` → `uat` → `main`):**

| Branch  | Role                                 | Receives PRs from              | Promotes to |
|---------|--------------------------------------|--------------------------------|-------------|
| develop | Default integration branch           | feature branches               | qa          |
| qa      | First quality gate                   | develop (promotion PR)         | uat         |
| uat     | Pre-prod acceptance                  | qa (promotion PR)              | main        |
| main    | Production / release tags            | uat (promotion PR)             | tagged only |

All feature PRs MUST target `develop`. Never open a feature PR against
`qa`, `uat`, or `main`. Promotions happen via dedicated promotion PRs.
