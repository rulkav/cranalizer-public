<div align="center">

# crAnalizer · Crypto Analyzer

Compare Binance and Bybit spot markets in a Flutter dashboard.

**Flutter · Dart · Cubit / BLoC · REST · WebSockets**

</div>

![Market dashboard and trading pair detail view](docs/images/market-preview.png)

## Overview

crAnalizer compares USDT spot trading pairs available on both Binance and Bybit. It combines REST market snapshots with selected WebSocket subscriptions to display exchange prices, 24-hour quote volumes, percentage differences, and historical price charts.

The project includes a searchable dashboard, persistent favorites, connection indicators, and an API health panel. Its market feature is organized around exchange data sources, a repository, and focused Cubits.

## Features

| Feature | Behavior |
| --- | --- |
| Cross-exchange comparison | Lists the intersection of active USDT spot pairs from Binance and Bybit |
| Search and filters | Searches symbols and assets; filters by exchange or favorites |
| Market metrics | Shows per-exchange prices, 24-hour changes, combined volume, and price differences |
| Volume comparison | Displays Binance and Bybit quote volumes with side-by-side bars |
| Pair details | Overlays closing-price lines for both exchanges |
| Chart periods | Supports **1H**, **4H**, **24H**, **7D**, and **30D** |
| Favorites | Saves selected symbols locally through SharedPreferences |
| Connection status | Reports offline, connecting, live, reconnecting, and error states |
| API diagnostics | Checks Binance and Bybit REST and WebSocket endpoints; saves the last health results |

The app also retains theme, localization, posts, and search infrastructure from its Flutter starter foundation.

## Data Flow

1. Exchange data sources load active symbols and market tickers through REST.
2. The repository matches common symbols and builds comparison models.
3. The dashboard applies search, exchange, and favorite filters.
4. Selected symbols receive WebSocket ticker updates.
5. Opening a pair requests historical candles from both exchanges and plots their closing prices.

### Live Subscription Selection

The dashboard does not subscribe to every listed symbol. The selector chooses the ten highest-volume pairs, adds further pairs closest to 5% of the maximum combined volume until the set reaches twenty symbols, and then adds favorites.

Changing favorites rebuilds subscriptions when necessary. Other listed pairs retain their most recent REST or streamed values until refreshed. Both exchange adapters include reconnect logic; Bybit also sends periodic heartbeat messages.

### Metric Definitions

| Metric | Calculation |
| --- | --- |
| Total volume | Binance 24-hour quote volume + Bybit 24-hour quote volume |
| Average volume | Total volume divided by the number of available exchange tickers |
| Price diff | `(Binance price − Bybit price) / Bybit price × 100` |

The UI label **“24h sell volume”** currently represents exchange-reported quote trading volume, not a separate sell-side volume measure. Price differences are raw comparisons and do not account for fees, execution costs, or available liquidity.

## Getting Started

### SDK Requirements

The checked-in SDK settings are inconsistent:

- `pubspec.yaml`: Dart `>=3.3.0 <4.0.0`.
- `pubspec.lock`: Dart `>=3.7.0 <4.0.0` and Flutter `>=3.29.0`.
- `.fvmrc`: Flutter `3.7.0`, which is incompatible with the declared Dart requirement.

Use an SDK that satisfies the lockfile, and update the local FVM selection if you use FVM. The commands below assume a compatible Flutter SDK is on your PATH. The FVM pin has not been changed in this documentation update.

```shell
git clone https://github.com/rulkav/cranalizer-public.git
cd cranalizer-public
flutter pub get
```

### Configuration

The shared bootstrap requires a flavor-specific configuration file. Create `assets/config_dev.json`:

```json
{
  "appName": "Crypto Analyzer",
  "apiBaseUrl": "https://YOUR_BACKEND_HOST"
}
```

`apiBaseUrl` configures the retained starter API client. The market adapters use their own absolute Binance and Bybit URLs. Set this value to your backend if you use the starter network features, and keep private credentials out of version control.

For production, create `assets/config_production.json` with the same fields.

### Run

On Android or iOS, select the configured native flavor:

```shell
flutter run --flavor dev
```

On Web, pass the flavor through a Dart define:

```shell
flutter run -d chrome --dart-define=FLAVOR=dev
```

Replace `dev` with `prod` for the production configuration. Firebase initialization is commented out and is not required for the current market dashboard.

The market data sources call public endpoints without exchange API keys. Internet access and access to the configured exchange hosts are required. Endpoint availability has not been verified as part of this update.

## API Health Checks

The dashboard checks four connections: Binance REST, Binance WebSocket, Bybit REST, and Bybit WebSocket. It displays the result, diagnostic message, and check time. Use **Recheck** to repeat the checks.

A separate command-line WebSocket diagnostic is included:

```shell
dart run bin/market_ws_check.dart
```

It attempts to receive a BTCUSDT ticker from each exchange and prints selected fields. The diagnostic uses external network connections and has not been run as part of this README update.

## Development

```shell
flutter analyze
flutter test
```

Regenerate Freezed/JSON code and asset bindings when their inputs change:

```shell
dart run build_runner build --delete-conflicting-outputs
```

Localization helpers are available in `scripts/generate_l10n.sh`; model generation is also available through `scripts/generate_runner.sh`.

The test suite includes subscription-selection tests and retained theme, search, and posts tests. Analysis, tests, and platform builds were not run for this documentation update.

## Project Structure

```text
lib/
├── main.dart                         # Application bootstrap
├── application.dart                  # Theme, localization, and router
├── common/                           # Shared providers, configuration, and DI
├── features/
│   ├── market/
│   │   ├── cubits/                   # Market, filters, favorites, health, and details
│   │   ├── models/                   # Tickers, comparisons, candles, and statuses
│   │   ├── repositories/             # Snapshot aggregation and live updates
│   │   ├── services/                 # Exchange adapters and local storage
│   │   ├── screens/                  # Dashboard and pair details
│   │   └── widgets/                  # Metrics, volume bars, charts, and health UI
│   ├── theme/
│   ├── posts/
│   └── search/
└── network/                          # Shared Dio client and interceptors
bin/market_ws_check.dart              # Standalone WebSocket diagnostic
test/                                # Unit and BLoC tests
```

The package name is `cripto_analizer`, matching the source imports. Android, iOS, and Web configurations are included; platform compatibility has not been verified.

## License

Released under the [MIT License](LICENSE).
