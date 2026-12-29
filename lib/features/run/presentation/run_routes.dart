/// Location of the live run screen. It opens above the section shell, so
/// the navigation bar does not sit under the controls during a run.
///
/// Must differ from every section path: the run section owns `/run`, and
/// the router takes the first match (EIS-119).
const runPath = '/live-run';

/// Route pattern of a stored run, above the shell like [runPath].
const runDetailRoute = '/past-run/:id';

/// Location of the stored run [id].
String runDetailPath(int id) => '/past-run/$id';
