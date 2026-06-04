# Making a star guide on my Apple Watch

A small watchOS app: lift your wrist, point the watch at the sky, and it tells
you what you're aiming at — the nearest star, planet, the Sun, or the Moon —
and draws the horizon, the ecliptic, and constellation figures around it. It
runs standalone on the watch, has no companion iPhone app, and no third-party
dependencies. Everything below is computed on-device.

## What it shows

A heads-up view centred on wherever the watch is pointing, with a ~70° field
of view:

- **The nearest object** to your aim, named, with its angular distance.
- **Sun and Moon.** The Sun is drawn large and rayed when it's above the
  horizon, small and dim when it's down. The Moon is drawn with its actual
  phase — correct illuminated fraction and the correct lit limb (waxing vs
  waning).
- **Planets** — the five naked-eye ones (Mercury through Saturn).
- **The horizon**, with N/E/S/W markers.
- **The ecliptic**, the line the Sun, Moon and planets all ride along.
- **Stars and constellations.** A tap cycles through four modes: Sky →
  Stars → Constellations → Minimal. Nine stick figures are drawn (Orion,
  Ursa Major, Cassiopeia, Crux, Leo, Scorpius, Cygnus, Canis Major, Gemini).

## The data

Three sources, all bundled or computed locally:

- **Stars:** a hand-curated catalogue of 104 bright stars (proper name, J2000
  right ascension and declination, magnitude) shipped as a JSON file. Enough
  to name everything obvious and to complete the constellation figures.
- **Planets and the Sun:** a native Keplerian ephemeris using the JPL/Standish
  "approximate positions of the planets" elements (valid 1800–2050). Each
  planet's heliocentric position is computed and Earth's is subtracted to get
  the geocentric direction; the Sun is just the negative of Earth's heliocentric
  vector.
- **The Moon:** Schlyter's compact lunar theory — the main orbit plus the dozen
  largest periodic perturbations, good to a couple of arcminutes.

There's no network call and no API. The catalogue is static; everything else is
a function of time and your location.

## How a direction becomes a name

The chain is: device orientation → where on the sky you're pointing → compare
against everything in the sky right now.

1. **Location.** CoreLocation gives latitude and longitude. The app asks for
   "when in use" permission and requests only kilometre accuracy — the sky maths
   doesn't care about anything finer, and it saves power. The first outdoor fix
   can take 20–30 seconds, so there's a loading state.
2. **Time → sidereal time.** From the current date it computes the Julian Day
   and Greenwich/local mean sidereal time (Meeus' formula). That's what lets you
   convert a star's fixed celestial coordinates into an altitude and azimuth for
   your spot on Earth at this instant.
3. **Orientation.** CoreMotion provides device-motion updates at 10 Hz in the
   `xMagneticNorthZVertical` reference frame (X = magnetic north, Z = up). The
   watch's aim axis is rotated into that world frame and read off as an azimuth
   (degrees clockwise from north) and an altitude (degrees above the horizon).
4. **Nearest object.** Every catalogue star, plus the Sun, Moon and planets, is
   converted to altitude/azimuth, and the app picks the smallest score, where
   `score = angular separation + magnitude × 0.5`. The brightness term means a
   bright planet a few degrees off beats a dim star slightly closer — which
   matches what you'd actually notice in the sky.

Drawing uses a simple tangent-plane projection centred on your aim. The
expensive part — recomputing every body's position and the ecliptic samples —
runs every 2 seconds, because nothing up there moves faster than about half a
degree per minute. Only the 2-D projection follows your wrist in real time, so
it stays smooth and easy on the battery.

## Accuracy, and what I deliberately skipped

The ephemeris is good to well under a degree (the Sun to ~0.3°, the Moon to
arcminutes, planets to ~0.1°). But the limiting factor is the watch's
magnetometer, which is realistically good to maybe ±5–15° of heading. That
error dwarfs everything else, so I didn't bother with refinements that would be
invisible underneath it: no precession of the J2000 star coordinates (about 0.4°
over 25 years), no atmospheric refraction near the horizon, and no magnetic
declination correction (it reports magnetic north, not true north). If the
magnetometer were better, those would be the next things to add.

## Things that bit me

- **The simulator has no magnetometer.** Device-motion attitude is garbage in
  the simulator, so there's nothing to test past the UI — you have to run on real
  hardware early.
- **Pairing for development.** A watch only appears in Xcode through its paired
  iPhone, and its "Developer Mode" toggle doesn't even exist until Xcode has
  "prepared" it through that phone once. That preparation step is slow and easy
  to mistake for being stuck.
- **The axes were inverted.** First run outside, tilting up moved the view below
  the horizon, and north read as south. The fix was negating altitude and adding
  180° to azimuth — which together just means the real aim axis is the *back* of
  the watch, not the screen. There are two clearly-labelled calibration constants
  for exactly this.
- **Free provisioning expires.** Signed with a personal Apple ID, the app stops
  launching after seven days and has to be re-deployed from Xcode.

## Stack

watchOS, SwiftUI, CoreLocation, CoreMotion. Single target, watch-only, no SPM
packages. The whole thing is a few small Swift files plus one JSON catalogue.
