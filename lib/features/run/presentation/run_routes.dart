/// Location of the live run screen. It opens above the section shell, so
/// the navigation bar does not sit under the controls during a run.
///
/// Must differ from every section path: the run section owns `/run`, and
/// the router takes the first match (EIS-119).
const runPath = '/live-run';
