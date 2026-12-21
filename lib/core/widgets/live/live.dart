/// Building blocks of the live training screens: the live run screen
/// (EIS-102) and the guided training screen (EIS-21) use the same pieces,
/// so they look and move the same.
///
/// - [LiveNumber]: a big dot-matrix number with unit and label.
/// - [LiveTimingRing]: a ring that fills while a block runs, and
///   [LiveBlockStrip], the whole session as one strip of blocks.
/// - [LiveBlockHeader]: ring, block name, time left and what is next.
/// - [LiveControls]: large start/pause/finish buttons.
/// - [LiveSummaryCard]: the figures after the training.
///
/// The widgets only show strings and numbers they are given. They know
/// nothing about runs, exercises or the database.
library;

export 'live_block_header.dart';
export 'live_controls.dart';
export 'live_number.dart';
export 'live_summary_card.dart';
export 'live_timing_ring.dart';
