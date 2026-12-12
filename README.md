# SafeSpace v2 (Android app, GitHub se APK build)

Do modes:
- **Private**: tumhari apni journal. Sirf tum dekh sakte ho. Phone par save hoti hai, online account ho to apne private online space me sync hoti hai (sirf tum padh sakte ho).
- **Public**: sab users ke posts ek feed me. Photo, **song** aur **chhota video** post karo, doosre play aur **download** kar sakte hain. Users ek-doosre ko **message** aur **voice message** bhej sakte hain.
- Private entry ko **Public** button se public post bana sakte ho.

Aur: account seedha app me banta hai (koi bhi email), 6 themes, panic hide (chalti hui shopping list), passcode (blur content kholne ke liye bhi), share, update banner.

## Sach (pehle padh lo)

- Public mode, chat aur online sync ke liye ek **server** chahiye. Maine Supabase use kiya (free plan hai). Setup neeche step 4 me hai. Bina server ke app sirf Private mode me chalega.
- Free plan: ~1 GB file storage, 500 MB database. Songs/videos jaldi bhar sakte hain. Limits app me hain: song 15 MB, video 30 MB aur 2 min, voice 5 MB.
- Messages **end-to-end encrypted nahi** hain. Supabase project ka owner (tum) unhe dekh sakta hai.
- Public content me **moderation tumhari zimmedari** hai. App me Report button hai; reports Supabase dashboard ke `reports` table me aate hain, aur wahin se kisi post/user ko delete kar sakte ho. Copyright wale gaane/videos ka dhyan rakho.
- Google Drive/OneDrive link ab **optional** hai. Dikhega tabhi jab unke Client ID set ho (README ka purana step 5-6 neeche).
- Email verify nahi hota jab tak Supabase me "Confirm email" ON na ho (step 4.3). Test ke liye OFF rakho.
- Android SDK yahan nahi hai, isliye APK build/test nahi hua. Public mode ka code sirf load-test hua hai, asli server ke saath nahi. Pehli baar kuch toot sakta hai. Error ka screenshot/log bhejna.

## Setup

### 1. Repo
Zip ko repo me `safespace-app.zip` naam se rakho (workflow khud extract karta hai) aur `.github/workflows/build-apk.yml` file banao (alag di hui yml se).

### 2. Signing key (updates ke liye)
```
keytool -genkeypair -v -keystore safespace.jks -alias safespace -keyalg RSA -keysize 2048 -validity 10000 -storepass YOURPASS -keypass YOURPASS
base64 -w0 safespace.jks
```
Repo -> Settings -> Secrets and variables -> Actions -> **Secrets**: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD` (aur optional `KEY_ALIAS`). `.jks` kahin safe rakho.

### 3. Build
Actions -> Build APK -> Run workflow -> Releases se `SafeSpace.apk` install karo.

### 4. Server (Supabase) setup
1. supabase.com par free account, **New project** (region: Mumbai ya nearest).
2. Left menu **SQL Editor** -> New query -> is zip ki `supabase.sql` ka poora content paste -> **Run**.
3. **Authentication -> Providers -> Email**: "Confirm email" **OFF** karo (taaki signup ke baad turant login ho). Production me ON rakhna behtar hai, tab user pehle email confirm karega.
4. **Project Settings -> API**: `Project URL` aur `anon public` key copy karo.
5. GitHub repo -> Settings -> Secrets and variables -> Actions -> **Variables** me do variable banao:
   - `SUPABASE_URL` = Project URL
   - `SUPABASE_ANON_KEY` = anon public key (ye key public hoti hai, secret nahi; `service_role` key kabhi mat daalna)
6. Workflow dobara run karo. Naya APK purane ke upar install ho jayega (same signing key).

Pehle se bane local user (jaise purana user) me: Settings -> **Connect online account** -> email + password. Naya user: login screen par **Create account** (server set ho to online account bhi saath me ban jata hai). Doosre phone par: **Log in** tab.

### 5. (Optional) Google Drive / OneDrive link
Sirf tab jab chaho. `GOOGLE_CLIENT_ID` (Google Cloud, Android OAuth client, package `com.safespace.journal`, SHA-1 build log se, "custom URI scheme" ON) aur `MS_CLIENT_ID` (Azure app, redirect `com.safespace.journal://auth`, public client flows ON, permission `Files.ReadWrite.AppFolder`) Variables me daalo. Tab login screen aur Settings me Google/OneDrive buttons dikhenge.

## Panic hide
Panic dabane par ek **kaam karne wali shopping list** khulti hai (item add, tick, delete). Wapas aane ke liye peeli bar par 3 baar tap (1.6 sec ke andar) ya use dabake rakho (1.3 sec). Passcode ho to wapas aane par code poochta hai.

## Passcode aur blur
Passcode lagao to blurred (Hidden / auto-blur) content kholne ke liye bhi code chahiye. Passcode sirf screen/reveal lock hai, data ko encrypt nahi karta.

## Update
`www/` me kuch badlo, push karo, naya build banega. App me "Update available" aayega (repo Public ho tab).

## Folder
`www/` (app: index.html, app.js, public.js, app.css, config.js), `supabase.sql`, `.github/workflows/build-apk.yml`, `scripts/`, `android-res/`.
