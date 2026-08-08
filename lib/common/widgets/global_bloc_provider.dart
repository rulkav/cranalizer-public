import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../common/di/injector_module.dart';
import '../../features/market/cubits/exchange_connection_cubit.dart';
import '../../features/market/cubits/favorites_cubit.dart';
import '../../features/market/cubits/market_cubit.dart';
import '../../features/market/cubits/market_filter_cubit.dart';
import '../../features/market/cubits/market_health_cubit.dart';
import '../../features/market/repositories/market_repository.dart';
import '../../features/market/services/exchange_market_data_source.dart';
import '../../features/market/services/favorite_pairs_storage.dart';
import '../../features/market/services/market_health_check_service.dart';
import '../../features/market/services/market_health_storage.dart';
import '../../features/theme/theme.dart';
import '../services/theme_box.dart';

class GlobalBlocProvider extends StatelessWidget {
  const GlobalBlocProvider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Add here your BLoC/Cubits you are about to use through multiple screens
        BlocProvider(
          create: (context) =>
              ThemeBloc(Hive.box(ThemeBox.name))..add(const InitTheme()),
        ),
        BlocProvider(
          create: (context) => FavoritesCubit(
            storage: InjectorModule.locator<FavoritePairsStorage>(),
          )..initialize(),
        ),
        BlocProvider(create: (context) => MarketFilterCubit()),
        BlocProvider(
          create: (context) => MarketHealthCubit(
            healthCheckService:
                InjectorModule.locator<MarketHealthCheckService>(),
            storage: InjectorModule.locator<MarketHealthStorage>(),
          )..restore(),
        ),
        BlocProvider(
          create: (context) => ExchangeConnectionCubit(
            binanceSource: InjectorModule.locator<ExchangeMarketDataSource>(
              instanceName: ExchangeConnectionCubit.binanceSourceName,
            ),
            bybitSource: InjectorModule.locator<ExchangeMarketDataSource>(
              instanceName: ExchangeConnectionCubit.bybitSourceName,
            ),
          )..bind(),
        ),
        BlocProvider(
          create: (context) => MarketCubit(
            marketRepository: InjectorModule.locator<MarketRepository>(),
            favoritesCubit: context.read<FavoritesCubit>(),
          )..initialize(),
        ),
      ],
      child: child,
    );
  }
}
