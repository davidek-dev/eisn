import '../domain/guided_target.dart';

/// Location of the guided training screen for [target]. It opens above the
/// section shell, so the navigation bar is hidden while training.
String guidedPath(GuidedTarget target) => '/guided/${target.path}';
