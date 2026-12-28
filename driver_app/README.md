# Driver app

The Flutter app for drivers. It only talks to the backend, never to the database.

| File | What it does |
|---|---|
| `lib/main.dart` | Starts the app and picks the right screen |
| `lib/session.dart` | Knows who is logged in, and keeps the login token on the phone |
| `lib/api.dart` | The only place that calls the backend |
| `lib/screens/` | What the driver sees |

## Try it in a browser

This uses a test backend with its own database, `switch_dev`, so the live data is never touched.
The browser version is only for testing. Drivers get the phone app.

First time only, from `backend/`:

```bash
docker compose exec db sh -c 'createdb -U "$POSTGRES_USER" switch_dev'
```

Update the tables (also after every new migration), and create a test driver:

```bash
export POSTGRES_DB=switch_dev
uv run alembic upgrade head
uv run python -m app.drivers.create_driver
```

Then use one terminal for each command:

```bash
cd backend && POSTGRES_DB=switch_dev uv run fastapi dev app/main.py --port 8011
cd driver_app && flutter run -d web-server --dart-define=API_URL=/api
```

Open http://localhost:5010. After changing the app's code, press `R` in its terminal.

The Scan tab only opens the stations' websites in `lib/screens/scan_screen.dart`. To scan bills
from a test portal, add `--dart-define=STATION_PAGE=http://127.0.0.1:3011/demo-station/`.

## The Google Maps key

The map in the Charging tab needs a key from [Google Cloud](https://console.cloud.google.com):

1. Turn on **Maps SDK for Android** and create an API key.
2. Limit the key to this API, and to Android apps with the package `org.komnottra.switch_driver`
   and the SHA-1 of the key that signs the app:

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
   ```

3. Add it to `android/local.properties`, which is not in Git:

   ```properties
   maps.apiKey=your-key
   ```

Without a key, the app works but the map stays empty. The browser version only has the list.

## Build the Android app

```bash
flutter build apk
```

The file is `build/app/outputs/flutter-apk/app-release.apk`. It uses the live backend.
It is signed with a test key, so it needs its own key before it can go on the Play Store.

## Links that open the app

`https://switch.komnottra.org/pay/...` opens a bill in the app. Android only allows this if
`portal/public/.well-known/assetlinks.json` has the SHA-256 of the key that signs the app. The
`keytool` command above shows it.

Android reads that file when the app is installed, so put the portal online first. With a new
key, change the file too.
