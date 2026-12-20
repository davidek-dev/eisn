/// Location of the exercise list, the root of the strength section.
const exerciseListPath = '/strength';

/// Location of the detail screen of the exercise with [id].
///
/// The route opens above the section shell, so back returns to wherever
/// the link was tapped, the list or the today view.
String exerciseDetailPath(String id) => '$exerciseListPath/$id';
