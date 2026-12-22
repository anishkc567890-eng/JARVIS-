# JARVIS 1.0 — Android + Windows starter

A cross-platform Flutter client with a FastAPI backend and OpenAI Responses API.
This is a runnable starter, not a finished always-listening or unrestricted device-control system.

## Architecture
- `flutter_app/`: one Flutter UI for Android and Windows.
- `backend/`: keeps the OpenAI API key on the server; clients never receive it.
- Voice input: `speech_to_text` (short commands; Windows support is currently beta).
- Voice output: `flutter_tts` using an installed English voice. The app prefers a voice whose name indicates male/English when the OS exposes one. A deep cinematic sound is not guaranteed by system TTS; install a suitable voice in OS settings or integrate a licensed neural TTS provider later.

## Requirements
- Flutter SDK and platform toolchains: https://docs.flutter.dev/install
- Python 3.10+
- An OpenAI API key and API billing/usage enabled.

## 1. Start the backend

Linux/macOS:
```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
export OPENAI_API_KEY="YOUR_OPENAI_API_KEY"
export JARVIS_APP_TOKEN="replace-with-a-long-random-token"
uvicorn main:app --host 0.0.0.0 --port 8000
```

Windows PowerShell:
```powershell
cd backend
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
$env:OPENAI_API_KEY="YOUR_OPENAI_API_KEY"
$env:JARVIS_APP_TOKEN="replace-with-a-long-random-token"
uvicorn main:app --host 0.0.0.0 --port 8000
```

For local development, `http://127.0.0.1:8000/health` should return `{"status":"online"}`.
For a phone to reach a backend running on your PC, both devices must be on the same network and you must use the PC's LAN IP, e.g. `http://192.168.1.20:8000`. Allow port 8000 through the Windows firewall only on a trusted private network. For production, deploy behind HTTPS and use a proper identity provider; do not expose the development server directly to the public internet.

## 2. Configure and run Flutter

```bash
cd flutter_app
flutter create . --platforms=android,windows
flutter pub get
```

Edit `lib/config.dart` and set `apiBaseUrl`:
- Android emulator → `http://10.0.2.2:8000`
- Windows desktop → `http://127.0.0.1:8000`
- Physical Android phone → `http://YOUR_PC_LAN_IP:8000`

Set `appToken` to the same value as `JARVIS_APP_TOKEN` in the backend. For production, replace this shared development token with user authentication and secure token storage.

Then:
```bash
flutter run -d windows
flutter run -d android
```

To build:
```bash
flutter build windows --release
flutter build apk --release
```

## 3. Android permissions

The included manifest fragment shows the required microphone and internet permissions. If `flutter create .` rewrites the Android folder, merge these permissions into `android/app/src/main/AndroidManifest.xml`.

## Included capabilities
- Text chat to the AI backend.
- Push-to-talk voice input.
- Spoken responses.
- Dark JARVIS-inspired interface.
- Basic request authentication and server-side API key handling.

## Not included yet
- Wake-word / always-on listening.
- Remote PC control from the phone.
- Smart-home integrations.
- Long-term personal memory, accounts, streaming audio, or background services.

Those features need explicit permission design, secure pairing, platform-specific implementation, and testing. Never run arbitrary AI-generated shell commands automatically. Add an allow-listed command layer with confirmation for each sensitive action.

## Troubleshooting
- If speech recognition does not initialize on Windows, use text input; Windows speech support in `speech_to_text` is currently beta.
- If no male voice is found, the app uses the OS default voice. Install an English male voice in Windows/Android text-to-speech settings.
- If Android cannot connect to the backend, verify the LAN IP, same Wi-Fi network, firewall, and Android cleartext/network policy. For production, use HTTPS.
