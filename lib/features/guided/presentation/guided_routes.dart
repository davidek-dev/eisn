import '../domain/guided_source.dart';

/// Route pattern of a guided training. It opens above the section shell.
const guidedRoute = '/guided/:key';

/// Location of the guided training of [source].
String guidedPath(GuidedSource source) => '/guided/${source.key}';
