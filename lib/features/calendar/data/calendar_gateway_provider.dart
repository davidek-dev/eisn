import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'calendar_gateway.dart';
import 'device_calendar_gateway.dart';

part 'calendar_gateway_provider.g.dart';

/// The calendar provider of the phone. Override in tests with a fake.
@Riverpod(keepAlive: true)
CalendarGateway calendarGateway(Ref ref) => DeviceCalendarGateway();
