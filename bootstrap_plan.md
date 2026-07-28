# Bootstrap Plan — AcmeBank iOS

## In scope (this PR)

### Project name + tech stack decisions
- **App name:** AcmeBank
- **Platform:** iOS 17+, Swift 5.10, Xcode 16+
- **UI framework:** SwiftUI (`@main` App + `WindowGroup` + `ContentView`)
- **Architecture:** MVVM + Coordinator (NavigationStack) — stubs only; full wiring is future work
- **Project mechanism:** XcodeGen (`project.yml` at repo root); `.xcodeproj` is generated, not committed
- **Test framework:** XCTest (unit) for the bootstrap test; XCUITest target declared but not populated (deferred)
- **Bundle ID:** `com.acmebank.mobile`

### Directory structure (bootstrap only)
```
AcmeBank/
├── App/
│   └── AcmeBankApp.swift       # @main SwiftUI entry point
├── Features/
│   └── ContentView.swift       # Hello-World placeholder screen
└── Resources/
    └── Assets.xcassets/
        ├── Contents.json
        └── AppIcon.appiconset/
            └── Contents.json
AcmeBank/
├── AcmeBank.entitlements       # keychain-access-groups stub
└── PrivacyInfo.xcprivacy       # required-reason API manifest
AcmeBankTests/
└── AcmeBankTests.swift         # one trivial test (ContentView initialises)
project.yml                     # XcodeGen spec
.gitignore                      # iOS/XcodeGen standard ignores
setup.sh                        # one-shot: xcodegen generate + open Xcode
bootstrap_plan.md               # this file
CLAUDE.md                       # project docs (full architecture described)
AGENT.md                        # identical to CLAUDE.md
```

### Files this PR creates
| File | Purpose |
|------|---------|
| `project.yml` | XcodeGen declarative project spec |
| `AcmeBank/App/AcmeBankApp.swift` | `@main` SwiftUI entry — `WindowGroup { ContentView() }` |
| `AcmeBank/Features/ContentView.swift` | Hello-World screen — `Text("AcmeBank")` |
| `AcmeBank/Resources/Assets.xcassets/Contents.json` | Asset catalog root metadata |
| `AcmeBank/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json` | AppIcon stub (prevents actool error) |
| `AcmeBank/AcmeBank.entitlements` | Keychain access group stub |
| `AcmeBank/PrivacyInfo.xcprivacy` | Privacy manifest (UserDefaults + CA92.1) |
| `AcmeBankTests/AcmeBankTests.swift` | Trivial XCTest — `ContentView()` initialises |
| `.gitignore` | Excludes generated `.xcodeproj`, DerivedData, etc. |
| `setup.sh` | Installs XcodeGen, runs `xcodegen generate`, opens Xcode |
| `CLAUDE.md` | Project docs — full architecture, deferred work, git workflow |
| `AGENT.md` | Identical to CLAUDE.md |

### How to run the project locally
```bash
git clone <repo>
cd MSC_MockBankingDemo03
./setup.sh        # installs xcodegen if needed, generates .xcodeproj, opens Xcode
```
Manual fallback:
```bash
brew install xcodegen
xcodegen generate
open AcmeBank.xcodeproj
```

### How to run tests
In Xcode: ⌘U  
Via CLI: `xcodebuild test -scheme AcmeBank -destination 'platform=iOS Simulator,name=iPhone 16'`

### Definition of Hello World
The app launches in the iOS Simulator and displays a centered "AcmeBank" title on a white background. One XCTest passes confirming `ContentView()` initialises without error.

---

## Out of scope — deferred to future work

- **Okta OIDC authentication** (`AuthService`, `KeychainStore`, `UserSession`, `Okta.plist`) — future PR
- **MVVM + Coordinator wiring** (`AppCoordinator`, `RootView`, `LoginCoordinator`, `TabBarCoordinator`, `HomeCoordinator`, etc.) — future PRs
- **Networking layer** (`APIClient`, `APIRouter`, `APIError`, `RequestInterceptor`) — future PR
- **Domain models** (`Account`, `Transaction`, `Customer`, `TransferRequest`) — future PR
- **Repository protocols** (`AccountRepositoryProtocol`, `TransactionRepositoryProtocol`, etc.) — future PR
- **Mock data layer** (`MockAccountRepository`, `MockTransactionRepository`, `MockCustomerRepository`) — future PR
- **Remote API repositories** (`AccountAPIRepository`, etc.) — future PR
- **Feature screens** (Login, Home/Dashboard, Accounts, Transfer, Cards, More) — future PRs
- **Design system** (`Colors.swift`, `Typography.swift`, full `Assets.xcassets` with palette) — future PR
- **Internal notifications** (`AppNotification`, `NotificationPublisher`, `NotificationKey`) — future PR
- **Core extensions** (`Decimal+Currency`, `Date+Greeting`, `String+Initials`) — future PR
- **XCUITest flows** (Login, Transfer, Sign-out UI tests) — future PRs (declared target only)
- **SwiftLint** (`.swiftlint.yml` rules file) — future PR
- **xcconfig / CI secrets injection** (`API_BASE_URL`, `OKTA_*` config) — future PR
- **Localisation** (`Localizable.strings`) — future PR
- **Home Dashboard BFF integration** (`GET /v1/home`, `HomeDashboard` model) — future PR
