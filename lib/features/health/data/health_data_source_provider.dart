import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'health_connect_source.dart';
import 'health_data_source.dart';

part 'health_data_source_provider.g.dart';

/// The source of health data. Override in tests with a fake.
@Riverpod(keepAlive: true)
HealthDataSource healthDataSource(Ref ref) => HealthConnectSource();
