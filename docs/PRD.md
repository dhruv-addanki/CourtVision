# Court Vision Product Requirements Document

**Status:** Draft for implementation  
**Version:** 1.0  
**Last updated:** June 22, 2026  
**Platform:** iPhone, iOS 18.2 or later  
**Owner:** Court Vision team

## 1. Product summary

Court Vision is an iPhone app that automatically tracks basketball shots during an individual shootaround. A player places a phone where the rear camera can see one hoop, calibrates the court geometry, and starts a session. The app detects shot attempts, classifies makes and misses, shows live totals, and saves a session summary without requiring a wearable, a smart ball, or manual stat entry.

The initial product is an accurate, private, on-device shot counter for solo practice. Rich coaching, cloud sync, social features, and team analytics should be considered only after shot detection is reliable enough that players trust the session record.

## 2. Problem

Players who practice alone cannot easily measure shooting performance while staying focused on repetitions. Manual counting is distracting and error-prone. Existing hardware-assisted systems add cost or require access to instrumented courts, while generic video recording leaves the player with footage but no immediate statistics.

Court Vision should make measurement nearly invisible: set up the phone, confirm what it sees, play, and receive a trustworthy record at the end.

## 3. Product principles

1. **Accuracy earns trust.** Missing an uncertain attempt is preferable to inventing a confident result. The app must expose uncertainty where it affects the record.
2. **Setup must be fast and recoverable.** Calibration should explain exactly what needs correction and preserve a valid setup when practical.
3. **Practice stays primary.** The player should not need to touch the phone during an active session.
4. **Local by default.** Core tracking and session history must work without an account or network connection.
5. **Evidence before coaching.** Generated advice must be based on reliable session data and must not claim to analyze mechanics the system did not observe.

## 4. Target user

### Primary user

An individual basketball player who practices on a consistent indoor or outdoor hoop and wants automatic makes, attempts, and shooting percentage from a phone they already own.

### Initial use context

- One player, one ball, and one visible hoop
- A stationary iPhone using the rear wide-angle camera
- A portrait-oriented live capture session
- Indoor or outdoor courts with adequate light and an unobstructed view
- Shootarounds where the player retrieves their own rebounds

### Jobs to be done

- When I practice alone, count my attempts and makes so I can focus on shooting.
- When I finish, show me a credible summary so I can evaluate the session.
- When tracking is uncertain, let me understand and correct the record instead of silently saving bad data.
- When I return later, let me review prior sessions and see whether I am improving.

## 5. Goals and success metrics

### Product goals

- Automatically record makes and misses during a hands-free shootaround.
- Guide a first-time user from camera permission through a valid calibration in under two minutes.
- Save useful session history locally and make completed sessions easy to inspect.
- Create a repeatable data and evaluation loop for improving the vision system.

### MVP success metrics

Metrics must be evaluated against manually labeled video from the supported setup envelope, not synthetic trajectories alone.

| Metric | MVP target |
| --- | ---: |
| Attempt-detection precision | At least 95% |
| Attempt-detection recall | At least 90% |
| Make/miss accuracy on detected attempts | At least 95% |
| Duplicate events | Fewer than 2 per 100 attempts |
| Event displayed after the result is visually knowable | Within 500 ms at p95 |
| First-time calibration completion | At least 80% |
| Valid calibration completed | Median under 2 minutes |
| Sessions ending with at least 10 recorded attempts | At least 70% of started sessions |
| Crash-free sessions | At least 99.5% |

### Guardrail metrics

- Percentage of events edited by users
- Percentage of events labeled low-confidence
- Sessions abandoned during calibration
- Camera-permission denial rate
- Average thermal state and battery use during 30-minute sessions
- False events while no shot is occurring

## 6. Scope

### MVP: required

- Camera permission, availability, and recovery states
- Guided hoop and court calibration
- Calibration-quality validation before a session can start
- Live on-device basketball detection and trajectory tracking
- Shot-attempt detection with duplicate suppression
- Make/miss classification with confidence metadata
- Live attempts, makes, and field-goal percentage
- Manual correction of missed or incorrect events
- Explicit session start, pause/resume, and end controls
- Local session persistence
- Session detail and history views
- A 60–99 Court Vision Overall Rating derived from tracked shooting evidence
- A separate, persistent 22-attribute manual player build
- Debug evidence capture in development builds
- A labeled-video evaluation process and release gate

### Next: after MVP accuracy is validated

- Reusable saved calibrations for known courts
- Shot-zone classification based on calibrated court lines
- Trend views across sessions
- Export or share of session results
- Optional cloud backup and cross-device history
- Coaching insights grounded in measured performance

### Not in initial scope

- Multiplayer or team scrimmage tracking
- Player identity recognition
- Full-game statistics, possession tracking, or scorekeeping
- Body-pose or shooting-form analysis
- Automatic camera movement or remote camera control
- Android, iPad, Apple Watch, or web clients
- Livestreaming or public social feeds
- Guaranteed operation when the rim or ball is substantially occluded
- Medical, training-load, or injury advice

## 7. Core experience

### 7.1 First launch and home

The home screen explains the product in one sentence and provides two primary paths: start a new session or review past sessions. Development environment labels and diagnostic controls must not appear in release builds.

**Requirements**

- **HOME-01 (P0):** The user can start a new session from the home screen in one tap.
- **HOME-02 (P0):** The user can open a chronological list of saved sessions.
- **HOME-03 (P0):** On first use, the app explains why camera access is necessary before the system prompt appears.
- **HOME-04 (P0):** If permission is denied, the app provides a direct route to iOS Settings and keeps session start disabled.
- **HOME-05 (P1):** The home screen shows a concise recent-performance snapshot once history exists.
- **HOME-06 (P0):** The home screen shows the current tracked OVR and provides a direct route to the player profile.

### 7.2 Physical setup

Before calibration, the app tells the player how to place the phone. The full rim, space above the rim, and the likely ball path must remain visible. The phone must be stable and should not move after calibration.

**Requirements**

- **SETUP-01 (P0):** Show a visual placement guide before the first calibration.
- **SETUP-02 (P0):** State the supported setup envelope: one hoop, one player, stationary portrait phone, rear camera, adequate light.
- **SETUP-03 (P1):** Detect excessive camera movement after calibration and ask the user to recalibrate.
- **SETUP-04 (P1):** Warn when lighting, framing, or ball visibility is too poor for reliable tracking.

### 7.3 Calibration

The user aligns overlays to the visible rim, backboard, and a stable court reference. Calibration converts camera-space observations into the geometry required for shot decisions. The app must not imply that a merely on-screen shape is enough if its quality checks fail.

**Requirements**

- **CAL-01 (P0):** The calibration flow provides ordered steps for rim, backboard, and court reference alignment.
- **CAL-02 (P0):** The rim overlay can be moved and resized.
- **CAL-03 (P0):** The backboard overlay can be moved and resized.
- **CAL-04 (P0):** The court reference endpoints can be moved independently.
- **CAL-05 (P0):** The app evaluates geometry bounds, minimum sizes, rim-to-backboard relationship, and reference-line length in real time.
- **CAL-06 (P0):** Session start remains disabled until all blocking calibration issues are resolved.
- **CAL-07 (P0):** Each blocking issue is described in plain language next to a corrective action.
- **CAL-08 (P0):** The user can reset the calibration to safe defaults.
- **CAL-09 (P0):** Preview-to-camera coordinate conversion accounts for aspect-fill cropping and device orientation.
- **CAL-10 (P1):** A user can save and reuse a valid calibration for a known court, with an explicit reminder not to move the phone.
- **CAL-11 (P1):** Free-throw and three-point references can be captured when zone statistics are enabled.
- **CAL-12 (P0):** Until automatic zone classification is validated, the user can select Auto, Close Shot, Mid-Range, Three-Point, or Free Throw as the session drill; this tags attempts without changing camera-derived make/miss results.

### 7.4 Active session

The live session is a low-interaction view. It shows the camera preview, a compact status area, and essential controls while the vision pipeline processes frames on device.

**Requirements**

- **LIVE-01 (P0):** Starting a valid session clears live stats and begins camera-frame processing.
- **LIVE-02 (P0):** The HUD shows attempts, makes, and field-goal percentage and updates once per accepted shot event.
- **LIVE-03 (P0):** One physical shot produces at most one event.
- **LIVE-04 (P0):** The system distinguishes a make from a miss based on the tracked ball's relationship to the calibrated rim.
- **LIVE-05 (P0):** A trajectory that never approaches the rim does not count as an attempt.
- **LIVE-06 (P0):** Each event stores result, timestamp, confidence, source, frame timestamp, shot zone when known, and an evidence trace identifier.
- **LIVE-07 (P0):** The user can pause and resume without ending the session or losing accepted events.
- **LIVE-08 (P0):** The user can end a session deliberately; accidental navigation prompts for confirmation when attempts exist.
- **LIVE-09 (P0):** Camera interruption, app backgrounding, thermal pressure, and unavailable-camera states do not silently continue counting.
- **LIVE-10 (P0):** Release builds hide detection boxes, state-machine text, manual debug labels, and debug export paths.
- **LIVE-11 (P1):** An optional audible or haptic signal confirms a counted attempt without requiring the player to look at the phone.
- **LIVE-12 (P1):** The player can choose whether low-confidence events count automatically or wait for review.

### 7.5 Corrections and confidence

Automatic statistics are only useful if a player can repair occasional mistakes. Corrections also provide labels for evaluating future detector versions.

**Requirements**

- **EDIT-01 (P0):** During or after a session, the user can change a make to a miss or a miss to a make.
- **EDIT-02 (P0):** The user can delete a false attempt.
- **EDIT-03 (P0):** The user can add a missed attempt and select make or miss.
- **EDIT-04 (P0):** Totals recalculate immediately after every correction.
- **EDIT-05 (P0):** Corrected events preserve the original automated result, confidence, and evidence reference for diagnostics.
- **EDIT-06 (P1):** Low-confidence events are grouped for quick review before the session is finalized.

### 7.6 Session summary

Ending a session creates a durable record and opens a summary. A zero-attempt session may be discarded after confirmation.

**Requirements**

- **SUM-01 (P0):** The summary shows attempts, makes, field-goal percentage, duration, and a chronological event list.
- **SUM-02 (P0):** Each event shows result, time, confidence state, source, and shot zone when known.
- **SUM-03 (P0):** The user can correct events from the summary.
- **SUM-04 (P0):** The finalized record persists across app relaunches.
- **SUM-05 (P0):** Saving is atomic; an interrupted write does not erase previously saved history.
- **SUM-06 (P1):** When calibrated zone data is available, the summary shows makes and attempts by zone.
- **SUM-07 (P1):** Coaching text clearly identifies the statistics it uses and does not claim form analysis without pose or motion evidence.

### 7.7 Session history

**Requirements**

- **HIST-01 (P0):** Sessions appear newest first with date, duration, attempts, makes, and field-goal percentage.
- **HIST-02 (P0):** Selecting a session opens the full saved summary.
- **HIST-03 (P0):** The user can delete a session with confirmation.
- **HIST-04 (P1):** The user can filter history by date range and court.
- **HIST-05 (P1):** The app shows trends only when enough comparable sessions exist and states the sample size.

### 7.8 Player profile and ratings

The player profile contains two deliberately separate ratings:

1. **Court Vision OVR:** a 60–99 rating calculated from eligible shootaround events.
2. **Manual Build:** a self-assessed, game-style player builder whose values never affect Court Vision OVR.

This distinction must remain obvious in labels, explanatory text, storage, and analytics. The app must never present self-reported defense, playmaking, rebounding, or physical attributes as camera-measured facts.

NBA 2K26 is a design reference, not the source of a reproducible rating formula. The official [NBA 2K26 MyPLAYER Builder report](https://nba.2k.com/2k26/courtside-report/myplayer-builder/) describes attributes as the foundation of a build, a 99 Potential Overall, player archetypes, and scouting of strengths and weaknesses. The public [NBA 2K26 attribute reference](https://nba2kw.com/nba2k-attributes) provides the 22 current MyPLAYER inputs used by the manual builder. Court Vision defines its own transparent scoring model because 2K's overall calculation and attribute costs are proprietary.

#### Tracked rating method

Court Vision currently measures shot result and coarse shot zone. Therefore the tracked profile rates only Close Shot, Mid-Range Shot, Three-Point Shot, and Free Throw. It does not infer layups, dunks, post control, playmaking, defense, rebounding, speed, agility, strength, vertical, or stamina.

Each measured attribute uses the following process:

1. Exclude mock and replay events.
2. Assign eligible makes and attempts to one of the four supported shot zones using a user-selected session drill or automatic shot-origin classification. Unclassified attempts contribute to a fallback overall but not to a named attribute.
3. Apply Bayesian smoothing so a very small perfect sample cannot create an elite rating: `smoothed FG% = (makes + prior attempts × baseline FG%) / (attempts + prior attempts)`.
4. Normalize the smoothed result between a defined floor and elite benchmark, then map it to 60–99.
5. Apply an evidence multiplier of `sqrt(min(attempts / full-evidence target, 1))`. This pulls small samples toward 60 and gradually unlocks the performance rating.

| Attribute | Baseline | Floor | Elite | Prior attempts | Full evidence | OVR weight |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Close Shot | 48% | 25% | 75% | 20 | 50 | 25% |
| Mid-Range Shot | 38% | 20% | 62% | 20 | 60 | 30% |
| Three-Point Shot | 32% | 15% | 52% | 25 | 75 | 30% |
| Free Throw | 65% | 40% | 90% | 15 | 40 | 15% |

The tracked OVR is the weighted mean of attributes with evidence, with weights renormalized when a zone has no attempts. If all attempts lack zone classification, a similarly smoothed all-shot fallback is used. After at least three sessions containing five or more eligible attempts, session-to-session consistency may adjust OVR by no more than two points. The final result is always clamped to 60–99.

The benchmarks are product calibration constants, not claims about NBA players or NBA 2K's internal ratings. They must be versioned and validated against correction rates and a representative player dataset before a public rating is treated as comparable across users.

**Tracked-rating requirements**

- **RATE-01 (P0):** A user with no eligible data starts at 60 OVR.
- **RATE-02 (P0):** OVR and every measured attribute remain within 60–99.
- **RATE-03 (P0):** More evidence increases the influence of observed performance; a one-shot sample cannot produce a 99.
- **RATE-04 (P0):** Mock and replay events never affect the tracked rating.
- **RATE-05 (P0):** The profile shows shots, sessions, FG%, makes/attempts by measured attribute, and evidence progress.
- **RATE-06 (P0):** The UI states when a zone has no data and explains how many attempts remain before a full evidence base.
- **RATE-07 (P0):** Rating calculation is deterministic and covered by unit tests.
- **RATE-08 (P0):** Changes to benchmarks or formula require an algorithm version and must not silently rewrite historical meaning.
- **RATE-09 (P1):** The app can display rating history over time once session snapshots and algorithm versions are persisted.
- **RATE-10 (P0):** A session drill tag changes only zone metadata; result, confidence, evidence identifier, and timestamps remain intact.

#### Manual build

The manual build follows NBA 2K26's familiar categories and exposes all current MyPLAYER inputs:

- **Finishing:** Close Shot, Driving Layup, Driving Dunk, Standing Dunk, Post Control
- **Shooting:** Mid-Range Shot, Three-Point Shot, Free Throw
- **Playmaking:** Pass Accuracy, Ball Handle, Speed With Ball
- **Defense:** Interior Defense, Perimeter Defense, Steal, Block
- **Rebounding:** Offensive Rebound, Defensive Rebound
- **Physicals:** Speed, Agility, Strength, Vertical, Stamina

Manual attributes accept 25–99. Category averages use equal weighting within each category. The displayed Manual OVR uses category weights of 18% Finishing, 22% Shooting, 16% Playmaking, 16% Defense, 10% Rebounding, and 18% Physicals, then clamps the result to 60–99. This is a Court Vision display formula, not a reconstruction of NBA 2K's builder cost model.

**Manual-build requirements**

- **MAN-01 (P0):** The user can set every one of the 22 attributes to an exact integer value.
- **MAN-02 (P0):** The manual build displays a live OVR and archetype while values change.
- **MAN-03 (P0):** The manual build persists locally across launches.
- **MAN-04 (P0):** Reset returns all attributes to 60 after confirmation while preserving the player's name.
- **MAN-05 (P0):** Manual inputs never alter tracked OVR, tracked attributes, or session history.
- **MAN-06 (P0):** The UI consistently labels the build as self-assessed and unaudited.
- **MAN-07 (P1):** Future body settings or position constraints must not be added unless their effect is clearly modeled rather than cosmetically implied.

## 8. Computer-vision requirements

### Pipeline

The capture pipeline should perform inference at a controlled rate, associate ball observations over time, recognize a plausible upward shot trajectory, evaluate the rim interaction, emit one event, and enter a cooldown period. Geometry and confidence thresholds must be configurable and versioned for evaluation.

**Requirements**

- **CV-01 (P0):** Production releases use a validated bundled object-detection model or an equivalently validated detector. Color thresholding alone is not a production detector.
- **CV-02 (P0):** All required inference and shot decisions operate without network connectivity.
- **CV-03 (P0):** The tracker rejects detections below a configurable confidence threshold and prevents implausible track jumps.
- **CV-04 (P0):** The state machine requires a plausible ascent, rim approach, and result window before emitting an event.
- **CV-05 (P0):** A downward crossing through the calibrated rim cylinder may produce a make; an approach followed by a non-crossing exit may produce a miss.
- **CV-06 (P0):** Cooldown and evidence identifiers prevent duplicate events for the same trajectory.
- **CV-07 (P0):** Missing, occluded, or ambiguous tracks produce a low-confidence decision or no event, never a high-confidence fabricated result.
- **CV-08 (P0):** Detector, tracker, state-machine, and calibration algorithm versions are stored with each session.
- **CV-09 (P0):** The pipeline remains responsive for at least a continuous 60-minute session on the oldest supported device.
- **CV-10 (P1):** Zone classification is enabled only after court-reference accuracy is independently validated.

### Evaluation and release gate

- Maintain a consented, manually labeled test set spanning supported devices, indoor and outdoor light, ball colors, skin tones, clothing, court surfaces, camera distances, makes, misses, airballs, pump fakes, rebounds, and periods with no shots.
- Keep evaluation clips separate from training data.
- Report precision, recall, result accuracy, duplicate rate, false events per minute, and latency by scenario rather than only as one aggregate.
- Do not promote a detector or threshold change unless it meets all MVP targets and does not materially regress a major scenario.
- Synthetic unit tests remain required for state-machine invariants but do not substitute for labeled-video evaluation.

## 9. Data model

### Session

A persisted session contains:

- Stable session identifier
- Start and end timestamps and calculated duration
- Calibration geometry and calibration-quality result
- Aggregate statistics
- Ordered shot events
- App, detector, tracker, and state-machine versions
- Device model and coarse runtime diagnostics needed for evaluation
- Optional local debug-evidence path in development builds only
- Creation and last-modified timestamps

### Shot event

A shot event contains:

- Stable event identifier
- Wall-clock and frame timestamps
- Current result: make or miss
- Original automated result, if corrected
- Distance class and shot zone, or `unknown`
- Event source: computer vision, manual, replay, or mock
- Confidence score and optional low-confidence reason
- Evidence trace identifier
- Edit history sufficient to understand user correction

### Storage

- MVP data is stored locally on the device.
- Writes must be atomic and schema-versioned.
- Unknown or newer fields must not cause the entire history to disappear.
- The app must define a migration path before changing persisted models.
- Release builds must not persist raw video by default.

### Player profile

- The tracked rating is derived from canonical session events and is not stored as the only source of truth.
- Manual player name and all 22 self-assessed attributes are stored independently from sessions.
- Rating benchmark and algorithm versions must accompany future persisted rating snapshots.
- Profile writes are atomic and a corrupt manual profile falls back to a neutral 60 build without deleting session history.

## 10. Privacy, security, and safety

- Camera frames are processed on device for the MVP.
- The app must clearly indicate when the camera is active.
- Raw session video is not retained in release builds unless the user explicitly opts into a future diagnostic or replay feature.
- Development debug recordings remain local, are easy to locate and delete, and must never upload automatically.
- If cloud features are introduced, they require a separate consent flow, retention policy, deletion path, and encrypted transport.
- Analytics must avoid raw imagery, precise location, and unnecessary identifiers.
- The app must offer deletion of individual sessions and all locally stored user data.
- Coaching content must not present medical claims or unsafe training instructions.

## 11. Performance and reliability

- Session UI remains responsive while inference runs.
- Late frames may be discarded to preserve real-time behavior.
- Sustained capture must monitor thermal state, memory pressure, and battery impact.
- The app must recover cleanly from phone calls, camera interruptions, backgrounding, and loss of camera availability.
- Aggregate statistics are derived from the canonical event list to prevent divergence after edits.
- A failure to load one malformed record must not erase valid records.
- Important failures produce actionable user states and structured development logs.

## 12. Analytics

Analytics are optional for the user and must contain no images or video.

Track:

- App opened
- Camera education shown, permission accepted, or permission denied
- Calibration started, issue encountered, completed, reset, or abandoned
- Session started, paused, resumed, ended, or interrupted
- Session duration and attempt-count bucket
- Low-confidence event produced
- Event corrected, added, or deleted
- Summary viewed
- History opened and session deleted
- Player profile opened and tracked/manual segment selected
- Manual build reset, without transmitting individual attribute values
- Detector and algorithm versions associated with aggregate quality events

Do not send raw coordinates, frame data, debug traces, or session video through product analytics.

## 13. Accessibility and usability

- All controls have VoiceOver labels, traits, and logical focus order.
- Color is not the only indicator of make, miss, confidence, or calibration validity.
- Text supports Dynamic Type without covering critical controls.
- Touch targets are at least 44 by 44 points.
- Live status remains legible over light and dark camera scenes.
- Instructions use plain language and do not require computer-vision knowledge.
- Haptic and audio feedback can be disabled.

## 14. Current implementation snapshot

As of June 22, 2026, the repository contains a functional SwiftUI prototype with:

- Rear-camera capture and permission handling
- Manual rim, backboard, and reference-line calibration with quality checks
- Preview-to-buffer coordinate-transform utilities
- A live shootaround view with attempts, makes, and field-goal percentage
- An on-device pipeline with ball tracking and a shot-decision state machine
- Optional loading of a bundled `BasketballDetector` Core ML model
- An orange-pixel heuristic fallback when no model is bundled
- Manual make/miss labels and detection overlays in debug builds
- Local JSON session persistence
- A basic session summary and history list
- A home-screen rating card and player profile with tracked/manual modes
- A 60–99 tracked rating with four evidence-backed shooting attributes, evidence progress, and consistency scoring
- A calibration-stage drill selector that reliably tags Close, Mid-Range, 3PT, or Free Throw attempts while Auto uses the tracked shot origin
- A locally persisted manual build with all 22 NBA 2K26-style attributes, live OVR, and archetype
- Debug video, frame metadata, decisions, and labels in development builds
- Unit tests for calibration quality, coordinate transforms, statistics, synthetic make/miss paths, and player-rating invariants

The following prototype behavior does **not** satisfy the MVP definition yet:

- No trained detector model is currently present in the repository; the heuristic fallback is not sufficient for production accuracy.
- The labeled-video evaluation set and accuracy report do not exist.
- Pause/resume and user-facing shot correction are not implemented.
- History rows do not open full saved session details and cannot be deleted.
- Session duration, algorithm versioning, edit provenance, and storage migrations are not modeled.
- Camera interruption and lifecycle recovery are incomplete.
- Automatic free-throw and three-point geometry is not captured yet; those ratings currently require the corresponding session drill selection.
- The rating formula is implemented, but its benchmark constants have not been calibrated against a representative real-player dataset and rating snapshots are not versioned yet.
- AI feedback is canned placeholder text and must not be marketed as analysis.

## 15. Delivery plan

### Phase 0: establish the truth set

- Define the supported camera placement envelope.
- Add replayable recorded-frame input to the CV pipeline.
- Collect and manually label a diverse consented evaluation set.
- Build a repeatable metrics report for every detector and threshold change.

**Exit criterion:** The team can reproduce precision, recall, classification accuracy, duplicates, and latency from a fixed test set.

### Phase 1: trustworthy core tracking

- Bundle and validate the production detector.
- Tune association, shot-candidate, rim-window, and cooldown behavior using held-out clips.
- Add algorithm version metadata and robust debug traces.
- Address lifecycle, thermal, and long-session reliability.

**Exit criterion:** All CV success targets pass on held-out video and on-device 60-minute tests.

### Phase 2: complete the player workflow

- Add setup education, pause/resume, corrections, session detail, deletion, and storage migration.
- Derive all totals from the corrected canonical event list.
- Validate rating benchmarks, version the algorithm, and ensure corrections immediately recalculate the tracked profile.
- Complete accessibility and release-build diagnostic hiding.

**Exit criterion:** Every P0 product requirement passes acceptance testing on a physical device.

### Phase 3: limited field beta

- Test across real courts and supported devices.
- Compare automatic results with manual labels.
- Review correction rate, calibration abandonment, false-event rate, battery, and thermal behavior.

**Exit criterion:** MVP targets hold under field conditions and no severity-one privacy or data-loss issue remains.

### Phase 4: post-MVP value

- Validate zone calibration and zone-level statistics.
- Add trends and reusable court setups.
- Evaluate coaching only after the underlying statistics are trusted.

## 16. MVP release acceptance

The MVP is ready to release only when all of the following are true:

1. Every P0 requirement in this document has a passing physical-device acceptance test.
2. The production detector is bundled and the color heuristic is disabled or explicitly treated as a non-counting diagnostic fallback.
3. Held-out labeled-video results meet every target in Section 5.
4. A 60-minute session passes on the oldest supported iPhone without a crash, runaway memory, or unacceptable thermal degradation.
5. Camera denial, interruption, app backgrounding, and unavailable-camera flows have been tested.
6. User corrections persist and totals remain consistent after relaunch.
7. Session history survives malformed-record and interrupted-write tests.
8. Release builds contain no debug capture controls, development environment labels, or automatic raw-video retention.
9. VoiceOver, Dynamic Type, contrast, and non-color state indicators pass accessibility review.
10. Privacy disclosures match actual camera processing, storage, analytics, and deletion behavior.

## 17. Risks and mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Ball detection varies by light, ball color, and background | False or missing attempts | Diverse labeled data, validated model, scenario-level release metrics |
| One camera angle cannot reliably infer shooter location | Incorrect shot zones | Keep zone unknown until court geometry and release metrics support it |
| Occlusion near the rim creates ambiguous results | Wrong make/miss classification | Confidence policy, evidence traces, user correction, no-event bias |
| Phone movement invalidates calibration | Systematic session errors | Movement detection, visible status, fast recalibration |
| Real-time inference causes heat or battery drain | Short or interrupted sessions | Throttled inference, late-frame dropping, long-session device tests |
| Users interpret canned text as real coaching | Loss of trust | Remove placeholder claims from release; ground future insights in measured data |
| Local JSON schema changes erase history | Data loss | Schema versioning, migrations, partial-record recovery, atomic writes |
| Debug video exposes bystanders | Privacy harm | Debug-only local capture, explicit controls, no automatic upload, easy deletion |

## 18. Open product decisions

These decisions should be resolved with field evidence before implementation is considered final:

1. Which iPhone models constitute the supported device floor beyond the current iOS 18.2 target?
2. What exact camera distance, height, and angle define the supported setup envelope?
3. Should low-confidence events count immediately, wait in a review queue, or be omitted by default?
4. Is portrait orientation sufficient, or does field testing require landscape support?
5. What correction interaction is fastest during a hands-free session: voice, remote button, post-session review, or a combination?
6. What data may beta users explicitly opt to share to improve the detector, and for how long may it be retained?
7. What minimum number and diversity of labeled attempts is sufficient for the first external beta?
8. Are shot zones important enough for MVP to justify a more complex court-calibration flow?
9. Should a session with zero attempts be saved, discarded automatically, or decided by the user?
10. Which measurements can support genuinely useful coaching without introducing body-pose analysis?

## 19. Glossary

- **Attempt-detection precision:** Of all attempts recorded by Court Vision, the share that correspond to real shot attempts.
- **Attempt-detection recall:** Of all real shot attempts in the labeled session, the share recorded by Court Vision.
- **Make/miss accuracy:** Of detected real attempts, the share assigned the correct result.
- **Calibration:** User-confirmed mapping of visible hoop and court references in camera coordinates.
- **Evidence trace:** Diagnostic identifier linking a shot event to the observations and decision that produced it.
- **Low-confidence event:** An event whose visual evidence does not meet the threshold for an unqualified result.
- **Supported setup envelope:** The documented device, placement, lighting, framing, and gameplay conditions under which accuracy targets apply.
