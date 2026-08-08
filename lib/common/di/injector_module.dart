// ignore_for_file: avoid_classes_with_only_static_members

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/utils/utils.dart';
import '../../features/market/cubits/exchange_connection_cubit.dart';
import '../../features/market/repositories/market_repository.dart';
import '../../features/market/services/binance_market_data_source.dart';
import '../../features/market/services/bybit_market_data_source.dart';
import '../../features/market/services/exchange_market_data_source.dart';
import '../../features/market/services/favorite_pairs_storage.dart';
import '../../features/market/services/market_health_check_service.dart';
import '../../features/market/services/market_health_storage.dart';
import '../../features/posts/services/services.dart';
import '../../network/network.dart';
import '../../network/refresh_token/dio_token_request_retrier.dart';

part '../../network/dio_bootstrapper.dart';

class InjectorModule {
  static GetIt locator = GetIt.asNewInstance();

  static Future<void> inject() async {
    final dio = await _DioBootstrapper().setupDio();
    final sharedPreferences = await SharedPreferences.getInstance();

    locator.registerSingleton<Dio>(dio);
    locator.registerSingleton<SharedPreferences>(sharedPreferences);
    locator.registerFactory<ApiClient>(() => ApiClientImpl(dio: locator()));
    locator.registerLazySingleton<FavoritePairsStorage>(
      () => FavoritePairsStorageImpl(locator()),
    );
    locator.registerLazySingleton<MarketHealthStorage>(
      () => MarketHealthStorageImpl(locator()),
    );
    locator.registerLazySingleton<MarketHealthCheckService>(
      () => MarketHealthCheckService(dio: locator()),
    );
    locator.registerLazySingleton<ExchangeMarketDataSource>(
      () => BinanceMarketDataSource(dio: locator()),
      instanceName: ExchangeConnectionCubit.binanceSourceName,
    );
    locator.registerLazySingleton<ExchangeMarketDataSource>(
      () => BybitMarketDataSource(dio: locator()),
      instanceName: ExchangeConnectionCubit.bybitSourceName,
    );
    locator.registerLazySingleton<MarketRepository>(
      () => MarketRepositoryImpl(
        binanceDataSource: locator(
          instanceName: ExchangeConnectionCubit.binanceSourceName,
        ),
        bybitDataSource: locator(
          instanceName: ExchangeConnectionCubit.bybitSourceName,
        ),
      ),
    );
    locator.registerFactory<PostsApiService>(
      () => PostsApiServiceImpl(locator()),
    );
  }
}
