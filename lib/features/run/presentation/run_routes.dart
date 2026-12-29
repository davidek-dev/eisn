/// Location of the live run screen. It opens above the section shell, so
/// the navigation bar does not sit under the controls during a run.
///
/// Must differ from every section path: the run section owns `/run`, and
/// the router takes the first match (EIS-119).
const runPath = '/live-run';

/// Route pattern of a stored run, above the shell like [runPath].
const runDetailRoute = '/past-run/:id';

/// Route pattern of all runs that took the same way as a stored run.
const sameWayRoute = '/same-way/:id';

/// Location of the runs on the way of the stored run [id].
String sameWayPath(int id) => '/same-way/$id';

/// Route pattern of the picture of a stored run.
const runShareRoute = '/share-run/:id';

/// Location of the picture of the stored run [id].
String runSharePath(int id) => '/share-run/$id';

/// Location of the stored run [id].
String runDetailPath(int id) => '/past-run/$id';
