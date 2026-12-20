# Store deployment (GitHub Actions)

`.github/workflows/deploy.yml` runs on every merge to `main` that touches
`tradelink_app/` (and can be run by hand from **Actions → Deploy to stores → Run workflow**).

| Platform | Destination | Notes |
|---|---|---|
| iOS | App Store Connect → TestFlight | Not submitted for App Store review. Pick the build and submit in App Store Connect when ready. |
| Android | Google Play → Internal testing | Promote to production from the Play Console when ready. |

A platform is skipped (with a warning) until all of its secrets exist, so you can
turn on iOS first and Android later.

Add secrets at **GitHub → repo → Settings → Secrets and variables → Actions → New repository secret**.

---

## iOS secrets (7)

### 1. App Store Connect API key → `ASC_API_KEY_ID`, `ASC_API_ISSUER_ID`, `ASC_API_KEY_P8_BASE64`
1. App Store Connect → **Users and Access → Integrations → App Store Connect API** → **Team Keys** → **+**.
2. Name it `GitHub Actions`, access **App Manager**. Click Generate.
3. **Download API Key** (`AuthKey_XXXXXXXXXX.p8`). It can only be downloaded once.
4. Secrets:
   - `ASC_API_KEY_ID`: the Key ID shown in the table (e.g. `ABC123DEFG`).
   - `ASC_API_ISSUER_ID`: the Issuer ID shown above the table (a UUID).
   - `ASC_API_KEY_P8_BASE64`: `base64 -i AuthKey_ABC123DEFG.p8 | pbcopy` then paste.

### 2. Distribution certificate → `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`
You already have an **Apple Distribution** certificate on the Mac you released from.
1. Open **Keychain Access** → *login* → *My Certificates*.
2. Find `Apple Distribution: <your team> (TEAMID)`, expand it to make sure the private key is underneath.
3. Right-click the certificate → **Export…** → save as `dist.p12`, set a password.
4. Secrets:
   - `IOS_DIST_CERT_P12_BASE64`: `base64 -i dist.p12 | pbcopy`
   - `IOS_DIST_CERT_PASSWORD`: the password you just set.

(No cert on that Mac? developer.apple.com → Certificates → + → *Apple Distribution*, follow the CSR steps, double-click the downloaded `.cer`, then export as above.)

### 3. App Store provisioning profile → `IOS_PROVISIONING_PROFILE_BASE64`
1. developer.apple.com → **Certificates, Identifiers & Profiles → Profiles → +**.
2. Choose **Distribution → App Store Connect**, App ID `com.nexsol.tradelinkApp`, select the distribution certificate from step 2.
3. Name it e.g. `TradeLink AppStore CI`, Generate, Download (`.mobileprovision`).
4. Secret `IOS_PROVISIONING_PROFILE_BASE64`: `base64 -i TradeLink_AppStore_CI.mobileprovision | pbcopy`

The team ID and profile name are read from the profile automatically.
The profile expires when the certificate does (1 year); regenerate both and update the secrets then.

---

## Android secrets (5)

### 4. Upload keystore → `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
Use the same keystore you sign releases with locally (`tradelink.jks`, values in your local `android/key.properties`).
- `ANDROID_KEYSTORE_BASE64`: `base64 -i tradelink.jks | pbcopy` (Linux: `base64 -w0 tradelink.jks`)
- `ANDROID_KEYSTORE_PASSWORD`: `storePassword` from key.properties
- `ANDROID_KEY_ALIAS`: `keyAlias`
- `ANDROID_KEY_PASSWORD`: `keyPassword`

### 5. Play Console service account → `PLAY_SERVICE_ACCOUNT_JSON`
1. Google Cloud Console (any project) → **IAM & Admin → Service Accounts → Create**. No roles needed.
2. Open it → **Keys → Add key → JSON**, download the file.
3. Enable the **Google Play Android Developer API** for that Cloud project.
4. Play Console → **Users and permissions → Invite new users** → the service account email →
   App permissions: add TradeLink, grant **Release apps to testing tracks** (and *Release to production* if you later want that).
5. Secret `PLAY_SERVICE_ACCOUNT_JSON`: paste the whole JSON file contents.

**Play needs the very first AAB uploaded by hand** in the Play Console before the API can upload.
If the app has never been published, also set the repo **variable** `PLAY_RELEASE_STATUS` = `draft`.

---

## Optional repository variables
Settings → Secrets and variables → Actions → **Variables** tab.

| Variable | Default | Purpose |
|---|---|---|
| `BUILD_NUMBER_OFFSET` | `100` | Build number = workflow run number + this. Raise it if a store rejects a build number as already used. |
| `PLAY_RELEASE_STATUS` | `completed` | Use `draft` until the Play app is published once. |

## Versioning
- The **build number** is set automatically on every run.
- The **version name** (`1.0.1` in `pubspec.yaml`) is not. After a version is approved on the App Store, bump it
  (e.g. `version: 1.0.2+2`) in the PR for the next release, or App Store Connect will reject new uploads.
- The Flutter version used by CI is `FLUTTER_VERSION` at the top of the workflow. Keep it the same as
  `flutter --version` on your machine.
