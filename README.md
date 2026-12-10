# Pick 3 Model for iPhone and iPad

This native SwiftUI app is a client for your Idaho Pick 3 chatbot. The chatbot calls your MLX Lottery Agent V4.1 REST service when you ask for model-ranked Exact tickets. Model training and inference run on your Mac. The app displays tickets, historical digit counts, and status messages, and carries the current conversation across follow-ups.

## 1. Start the two services on your Mac

In the **MLX Lottery Agent V4.1** folder, activate its Python environment. The service needs Pick 3 history and a trained Day or Night model. For a fresh model setup, follow the V4.1 README, then run:

```sh
python repository.py fetch --game pick3
python main.py train --game pick3 --epochs 40
```

In the same environment, start V4.1 in its default grammar mode:

```sh
USE_LLM=0 python -m uvicorn server:app --host 127.0.0.1 --port 8766
```

In a second terminal, open the extracted **Idaho Pick 3 Chatbot** folder. If needed, download the [companion chatbot](https://chatgpt.com/library?file_id=libfile_7d81be49bea8819186ef465b55dc5480&account_id=personal). Create `config.json` from `config.example.json` if you haven’t already. Set `lottery_model_url` to `http://127.0.0.1:8766/v1`. To enable history analysis, also set `history_file` to the absolute path of V4.1’s `repository/jsonl/pick3.jsonl`, or set `csv_url` to your CSV endpoint.

Find the Mac’s private IPv4 address in **System Settings → Wi‑Fi → Details → TCP/IP**, then start the chatbot using that address. Substitute your own address for the example below.

```sh
python3 app.py --host 192.168.1.42 --port 8765
```

Keep both terminal windows open. From Safari on the iPhone or iPad, check that the address printed by the chatbot opens its web page. The devices should be on the same private Wi‑Fi network. The chatbot accepts local requests without sign-in. Keep port 8765 on your trusted network and avoid port forwarding.

## 2. Install from Xcode

Use a Mac with Xcode that supports your device’s OS version. The app targets iOS and iPadOS 17 or later and uses system frameworks only.

1. Unzip this package and open `LotteryModel.xcodeproj`.
2. Pair your iPhone or iPad with the Mac. In Xcode, open the **LotteryModel** target’s **Signing & Capabilities**, turn on automatic signing, and choose your team. If the bundle identifier is already taken, change it to a unique one.
3. Select your device next to the **LotteryModel** scheme, then click **Run**. If iOS prompts you to enable Developer Mode, follow the device prompt and relaunch from Xcode.
4. In the app, tap **Connect to your Mac**. Enter the chatbot’s address, such as `http://192.168.1.42:8765`. Allow Local Network access when iOS prompts you.

Apple’s instructions cover [running on a physical device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) and [enabling Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device).

## 3. Request a model result

Select **Day** or **Night**, then tap **Generate 5 model tickets**. The app displays the model’s Exact picks and any stale-training status returned by the server. You can also type “Give me three model Exact tickets for Day,” or ask a follow-up such as “What about Night?” The activity stays in the current app session.

- **Analyze the last 100 draws** and **Show the latest result** use the CSV or JSONL history configured on the chatbot.
- For a connectivity check that needs neither trained weights nor history data, ask “Give me five random Exact tickets for Night.”
- For an independent fair drawing, the model’s rankings describe selections and do not increase a ticket’s odds.

## Troubleshooting

| What you see | What to check |
|---|---|
| Couldn’t reach the chatbot | Confirm Safari can open the same address. Check Wi‑Fi, the Mac firewall, and **Settings → Privacy & Security → Local Network** on the device. |
| The lottery service is unavailable | Confirm V4.1 is running on the Mac at port 8766 and that the chatbot config points to it with the `/v1` suffix. Restart the chatbot after editing the config. |
| Missing history or training data | Check the chatbot’s history configuration and confirm that you fetched and trained Pick 3 in V4.1. |

The app sends `POST /chat` to the chatbot address. It holds the reply’s conversation state in memory and saves the server address for the next launch. The iOS package contains the Xcode project and Swift source.
