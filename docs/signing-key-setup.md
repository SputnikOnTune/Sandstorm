# To do: set up the Android signing key

_Written 2026-12-04. Takes about 5 minutes on the Mac._

## Why
Installing a new APK fails with:

> Die App wurde nicht installiert, da das Paket in Konflikt mit einem bestehenden Paket steht.
> (The app wasn't installed because the package conflicts with an existing package.)

Android only accepts an update if it's signed with **the same key** as the installed version. Without signing secrets, every GitHub build creates a new throwaway key, so each version looks like a different app. Fix: one fixed key of your own, stored as repository secrets. The build workflow already uses it automatically once the secrets exist.

## Checklist

- [ ] **1. Create the key** (Terminal on the Mac):
  ```
  keytool -genkeypair -v -keystore sandstorm.keystore -alias sandstorm \
    -keyalg RSA -keysize 2048 -validity 10000
  ```
  - It asks for a password (at least 6 characters) and a few details (name etc.). Pressing Enter on those is fine.
  - If `keytool` is missing: `brew install openjdk`.

- [ ] **2. Store the key and password safely**, e.g. in a password manager. **Never put them in the repo.**
  If they're lost, the app can never be updated again (on the Play Store too).

- [ ] **3. Copy the key as text** to the clipboard:
  ```
  base64 -i sandstorm.keystore | pbcopy
  ```

- [ ] **4. Add three repository secrets** on GitHub: repo → *Settings → Secrets and variables → Actions → New repository secret*

  | Name | Value |
  |---|---|
  | `ANDROID_KEYSTORE_BASE64` | paste from step 3 |
  | `ANDROID_KEYSTORE_PASSWORD` | the password from step 1 |
  | `ANDROID_KEY_ALIAS` | `sandstorm` |

- [ ] **5. Start a new build:** *Actions → Android build → Run workflow*.
  The run should no longer show the warning "No signing secrets set".

- [ ] **6. Uninstall the old app one last time**, then install the new build.
  This is needed once, for the switch from the throwaway key to your key. From then on, new versions install as updates.

- [ ] **7. Tell Claude** the secrets are in, so it can check that the next build is signed with your key.

More about the builds: [`android-build.md`](android-build.md).
