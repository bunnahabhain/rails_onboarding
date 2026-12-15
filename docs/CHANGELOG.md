# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.9.0] - 2026-12-15

### Added

- **The pages a member sees can be translated.** The welcome step, the progress
  header, the banner, the step controls, Milestones and their messages read
  `config/locales`, which now has all of them in English, French and Spanish.
  English wording is unchanged, and a language the engine does not ship still
  reads English.
- **A host translates its own configuration by adding keys**, leaving the
  initializer as it is: `rails_onboarding.steps.<name>.title` and `.hint`,
  `rails_onboarding.milestones.<key>.title` and `.description`,
  `rails_onboarding.welcome.heading_text` and `.subheading_text`, and
  `rails_onboarding.welcome.features.<key>` for a welcome feature given a `key:`.
  With no such key the configured words are shown.
- **The engine layout says its language** (`<html lang>`), and renders
  `rails_onboarding/onboarding/_custom_head`, empty until a host overrides it.
- `tour` takes `progressText` ("Step {current} of {total}"), and `tooltip` takes
  `dismissLabel`.

### Fixed

- **The progress header keeps its step.** The `progress` controller overwrote the
  server's step with "Step 1" and its bar with 0% on every page where it
  connected, which since 0.8.16 includes the engine's own pages in a bundled app.
- **The skip buttons wrap** when their labels are too long for a phone.

### Changed

- A milestone's page names the step it needs by the step's title rather than its
  internal name.

Bundled apps vendor the Stimulus controllers: re-copy `progress_controller.js`,
`tour_controller.js` and `tooltip_controller.js`.

## [0.8.16] - 2026-10-18

### Fixed

- **`custom_js_path` is read.** It was declared from the start and never used,
  so the engine layout loaded no host JavaScript at all. A host whose pages
  need Turbo or Stimulus lost both on the engine's pages, and a Hotwire Native
  app refused them outright with "Turbo is not present" - the welcome step, any
  other step the engine renders, and Milestones. The layout now loads the named
  script after the engine's own, deferred like it. Set it to the host's bundle,
  usually `"application"`.

## [0.8.15] - 2026-10-15

### Fixed

- **The engine layout renders the flash.** Nothing in it did, so every message
  on the way to onboarding was lost: a host redirecting there with a notice or
  an alert, the engine's own `redirect_to onboarding_path, alert:`, and the
  Turbo Stream errors, which replace `#flash-messages` and found nothing to
  replace. `shared/_flash` is now rendered by the layout, reading the flash
  unless a local is passed, as the Turbo Stream errors still do.
- **Flash messages close without JavaScript.** Each is an open `<dialog>`
  closed by a `method="dialog"` form. The close buttons were `onclick=`
  attributes, which a strict Content Security Policy refuses silently.
- **Flash messages are readable.** White text on the 500-weight green, amber
  and red was 2-4:1; every pair is now at least 4.5:1 (WCAG AA), amber by
  taking dark text. The container takes the engine's font rather than the
  browser's serif default, and on a phone no longer runs 10px off the screen.

### Changed

- `Onboardable#onboarding_column?` reads the column guard like the rest of the
  file. It cannot fire - a model whose table is absent cannot be instantiated -
  so this is for consistency, not a fix.

## [0.8.14] - 2026-09-01

Completes the 0.8.13 fix, which only covered one of the three concerns that
needed it.

### Fixed

- **`ProgressiveDisclosure` and `AbTestable` no longer query columns before the
  table exists either.** 0.8.13 guarded `Onboardable` alone, but all three
  inspect columns in their `included do` block to decide whether to configure
  JSON serialization. A host that includes more than one of them - including it
  alongside a guarded `Onboardable` - still could not boot against an empty
  database: the failure simply moved from one concern to the next.

  The guard is now shared as `RailsOnboarding::SchemaGuard.columns_queryable?`
  rather than living on `Onboardable`, so there is one place to reason about it.
  `Onboardable.columns_queryable?` remains and delegates to it.

  As in 0.8.13, the guard only declines when the table is *positively known* to
  be absent, so plain classes that are not ActiveRecord models keep behaving
  exactly as before.


## [0.8.13] - 2026-09-01

A host app could not boot against an empty database.

### Fixed

- **`Onboardable` no longer queries columns before the table exists.** The
  `included do` block calls `columns_hash` to decide whether to configure JSON
  serialization, and that runs the moment the host model is loaded - which can
  be long before the table is there. A host that references its user model from
  an initializer hits it immediately: the common OmniAuth `:identity` setup
  passes `model: User`, so the model loads during boot and the process dies with
  `Table 'users' doesn't exist`. That is circular and unrecoverable, because
  loading the schema requires booting the app and booting the app requires the
  schema. It broke `db:prepare` on a genuinely new database, a restore into an
  empty schema, and CI against a fresh database service.

  `onboarding_replay_supported?` is guarded the same way, since `column_names`
  queries too.

  The guard only ever declines when the table is *positively known* to be
  absent. This concern is deliberately includable into plain classes that are
  not ActiveRecord models - the existing `respond_to?(:has_many)` and
  `respond_to?(:validate)` guards exist for exactly that - and such a class
  answers `columns_hash` while having no `table_exists?`. Anything that cannot
  be asked is treated as queryable and left to the callers' own guards, so those
  hosts behave exactly as before.


## [0.8.12] - 2026-08-30

The tour on a phone, where it was pointing at things that were not there and
covering the things that were.

**Nothing changes on a wide screen**, where every step already had room on the
side it asked for.

### Added

- **`selector` may be a list.** In a responsive layout one idea is often two
  elements, only ever one of them rendered - a row of tabs on a wide screen and
  a `select` on a narrow one. Give the step both and the first that is actually
  rendered wins: `selector: ["#list-type-tabs", "#list-type-dropdown"]`. A plain
  string still behaves exactly as before.

### Fixed

- **A target that is `display: none` is no longer used anyway.**
  `getBoundingClientRect()` on an unrendered element is all zeroes, so the
  spotlight became a small square in the top-left corner and the popup was placed
  against the origin - pointing confidently at nothing, on top of whatever
  happened to be there. Such a step is now treated as having no target: the popup
  is centred and no spotlight is drawn.

- **An explicit `position` is now a preference rather than an instruction.** It
  was handed back without being checked for fit, and `positionPopup` then clamped
  it into the viewport - which on a narrow screen slides the popup straight over
  the element it is describing. The asked-for side is tried first, then the
  others. `position: "center"` is still taken at its word, since that is a host
  saying "do not point at anything".

- **The last resort picks a side instead of the middle.** When nothing fits
  cleanly - the ordinary case on a phone, not the exceptional one - the popup now
  goes into whichever band above or below the target has more room. Centring, as
  before, landed on the target more often than not.

  Measured across 108 placements (four viewports, the nine anchors of a real
  six-step tour, three popup heights): 32 covered the highlighted element before
  this change, 0 after, with none pushed off screen.

## [0.8.11] - 2026-08-29

The tour, seen properly on a dark page.

**Nothing changes on upgrade for a light theme.** The new spotlight edge is
transparent by default, so a light page looks exactly as it did.

### Added

- **`--onboarding-tour-spotlight-ring` and `--onboarding-tour-spotlight-glow`,
  an edge for the spotlight cutout.** The scrim alone separates the highlight
  only where there is luminance to spare. On a light page there is: the surround
  darkens visibly while the cutout keeps the page's own white. On a dark page
  there is not - a black scrim over a near-black background lands on a slightly
  nearer black, and the cutout ends up with no boundary anybody can see, so the
  tour appears to point at the page while the page looks unchanged. Both tokens
  default to `transparent`; `application.css` turns them on in its dark block,
  drawing the ring in `--onboarding-primary`. A host that wants the ring in both
  schemes, or in another colour, sets the tokens itself.

### Fixed

- **An auto-started tour no longer flashes on a Turbo page.** Turbo renders a
  cached snapshot as a preview while the fresh response is still in flight, and
  every controller on the page connects to that preview as well as to the render
  that replaces it milliseconds later. The tour was therefore built on the
  preview, torn down with it, and built again - which a member sees as the popup
  appearing, vanishing and appearing again. `autoStart()` now stands aside for a
  preview render and lets the real one start the tour.

- **A tour can no longer be started by a controller that has left the page.**
  The one-second auto-start timer was neither cancelled on `disconnect()` nor
  guarded when it fired, so a navigation inside that window left an overlay and a
  popup belonging to a dead controller - with no keyboard handler and no element,
  nothing would ever take them down again.

## [0.8.10] - 2026-08-28

Two ways a tour could be derailed by an ordinary click.

**Nothing changes on upgrade.** Both fixes are opt-in or invisible: interaction
with the highlighted element still defaults to on.

### Added

- **`allow_interaction`, to stop the highlighted element being clickable.** The
  element is lifted above the overlay so that a tour can say "click here to
  continue", and that remains the default. For an *informational* tour it is a
  trap: a link inside the spotlight is fully clickable, and following it
  navigates away, at which point the tour is either lost or restarted from step
  one depending on how the host decides to auto-start it. Set
  `data-tour-allow-interaction-value="false"` for the whole tour, or
  `allowInteraction: false` on a single step. With it off, clicks fall through to
  the overlay and are swallowed like the rest of the page, while the element
  stays lifted and fully lit.

### Fixed

- **A Back no longer restores a frozen copy of the tour.** The overlay, spotlight
  and popup are appended to `document.body`, so Turbo caches them along with the
  page when you navigate away. Going back restored those inert copies underneath
  the live tour the host had just started - two overlays and two popups in the
  DOM, the dead one first. The live tour still worked, since it paints on top,
  but the duplicates were real. All three elements now carry
  `data-turbo-cache="false"`, which keeps them out of the snapshot and is ignored
  by hosts that do not use Turbo.

## [0.8.9] - 2026-08-28

The tour scrim is painted once, and `overlay_opacity` finally does something.

Worth upgrading if you use `tour_controller` with the default `spotlight`
highlight. **The tour will look considerably lighter after this** - that is the
fix, not a regression. If you preferred the old weight, set
`data-tour-overlay-opacity-value` higher; it now works.

### Fixed

- **The scrim was painted twice, and buried the page.** A `spotlight` highlight
  is already a full-viewport scrim - its box-shadow has a 9999px spread and
  covers everything but the cutout - and `.tour-overlay` was painted underneath
  it as well. Two layers at the default 0.7 composite to ~0.92, so the
  surrounding page was effectively black and a user unfamiliar with the layout
  could not see what the highlight was being singled out *from*. The overlay now
  stays transparent whenever a spotlight is drawn. It still paints for every
  other style (`border`, `glow`, `none`) and for a step with no target element,
  none of which draw a scrim of their own, and it is still what blocks clicks on
  the rest of the page - so it is skipped as a paint, not removed.

- **`overlay_opacity` had no effect on a spotlight.** The alpha was baked into
  the `onboarding-spotlightPulse` keyframes, and a running animation overrides
  the inline style the controller writes - so the value was silently discarded
  for the one highlight style that is the default. The alpha now comes from a
  `--onboarding-tour-scrim` custom property that the controller sets from
  `overlay_opacity`, and `prefers-contrast: high` raises it as before.

### Removed

- **The spotlight pulse.** It animated the whole-page scrim between 0.70 and
  0.75 every two seconds rather than animating the highlight, so the entire
  background breathed while the popup was being read. Animating that property is
  also what made the opacity uncontrollable.

## [0.8.8] - 2026-08-28

The guided tour works, and follows your theme.

Worth upgrading if you use `tour_controller`. **Nothing to change on upgrade** —
but if you had worked around the popup's white background with `!important`, you
can drop that now, and if you were avoiding the tour because Next blanked it, try
it again.

### Fixed

- **The tour's Next, Previous and Skip buttons work.** They carried
  `data-action="click->tour#next"` and so on, but the popup is built onto
  `document.body` - outside every controller scope, where Stimulus does not bind
  a `data-action` at all. The buttons had never done anything; only the keyboard
  shortcuts, which are bound to `document`, ever advanced a tour. They are now
  wired directly when the popup is created.

- **The tour popup no longer disappears when you press Next.** `removePopup()`
  scheduled a 300ms teardown that read `this.popup` when it fired, but
  `createPopup()` calls `removePopup()` and then assigns the replacement
  immediately — so the timeout removed the popup that had just replaced the old
  one. Every Next and Previous blanked the tour a third of a second later. The
  timeout now closes over the node it was asked to remove. `removeOverlay()` had
  the same shape and is fixed the same way.

- **The tour popup follows the `--onboarding-*` tokens, in dark mode and out.**
  `stylePopup()` wrote `background: white` as an inline style, which beat both
  `tour.css`'s own dark-mode rule and any host override — the popup was white on
  a dark page no matter what the host configured. Only the per-step width is set
  inline now; everything else lives in `.tour-popup`.

- **`tour.css` is written in tokens rather than a hardcoded blue.** Buttons, the
  progress bar, the spotlight border and glow, text, dividers and focus rings now
  read `--onboarding-primary-fill`, `--onboarding-text`, `--onboarding-border` and
  friends, so a host that redefines the tokens themes the tour along with the rest
  of the engine. Its private `prefers-color-scheme: dark` block is gone —
  `application.css` flips the tokens centrally, and the local block was fighting
  both it and the host.

- **Highlighting an element no longer clears unrelated `z-index` values.**
  `removeHighlight()` swept the document for `[style*="z-index: 10000"]` and blanked
  the inline z-index of everything it found, including host elements the tour had
  never touched. It now restores just the element it changed, along with the
  `position` it overwrote.

- **A tour step below the fold is scrolled to properly.** `createOverlay()` set
  `document.body.style.overflow = 'hidden'` before the first step ran, which made
  `scrollToElement()`'s `window.scrollTo` a no-op — and because the spotlight and
  popup are `position: fixed` and placed from `getBoundingClientRect()`, an
  off-screen target was spotlit off-screen. The body lock is gone (the overlay is
  fixed and covers the viewport regardless), and the highlight and popup are now
  repositioned on scroll and resize so they stay glued to their element.

## [0.8.7] - 2026-08-23

Minor: the milestones dashboard has a Home button back to your application.

Worth upgrading if members can reach the milestones page directly. **Nothing to
change on upgrade** — the button appears on its own, and only where the host app
defines a root route.

### Added

- **A Home button on the milestones dashboard.** The page linked nowhere outside
  the engine, so a member who landed on it directly had no way back to the
  application except the browser's Back button. The button sits in the header
  beside the points and milestone counts, and returns to the host app's root.
  It is rendered only when `main_app` responds to `root_path` — a host app is
  not required to define a root route, and reading it unguarded would raise and
  take down the whole milestones page rather than merely omit a button.


## [0.8.6] - 2026-08-23

Minor: the progress bar counts the first step, and the banner always says how to
proceed.

Worth upgrading if members see the progress indicator at the very start of the
flow. **Nothing to change on upgrade** — the new step setting is optional and
everything behaves as before without it.

### Fixed

- **The progress bar read 0% on the first step**, then jumped to the second
  step's figure. `onboarding_current_step` is only written once a step is
  *completed*, so a member who has not finished one has `nil` there — while
  `#current_onboarding_step` already falls back to the first step for display.
  The two disagreed: the step markers showed "1 of 5" beside an empty bar.
  `#onboarding_progress` now applies the same fallback, so the first step
  measures as the first step.

### Added

- **`hint:` on a step**, shown in the onboarding banner when neither control is
  available. A step that is not skippable and not yet satisfied offers no
  Continue and no Skip, so the banner's action area sat empty on that step and
  populated on the next — each state individually correct, but the flow read as
  inconsistent from step to step. A hint fills the same slot with what will move
  the member on ("Add your name to continue"). Optional: a step without one
  behaves exactly as before, and a hint never appears beside a control.


## [0.8.5] - 2026-08-21

Minor: the onboarding page title can be set to the product's actual name.

Worth upgrading if your Rails application module is not what your product is
called. **Nothing to change on upgrade** — the new setting defaults to the
existing behaviour.

### Added

- **`config.app_name`** sets the product name in the onboarding page title. It
  previously always came from `Rails.application.class.module_parent.name`,
  which is a code identifier rather than a product name — an app whose module is
  `Gift` but which is called "Gift Posse" got a browser tab reading "Gift
  Onboarding". Defaults to `nil`, which keeps the derived name, so existing
  installs are unaffected.


## [0.8.4] - 2026-08-21

Patch: `:milestone_based` progressive features can actually be revealed.

Worth upgrading if you use progressive disclosure — a `:milestone_based`
feature has never been revealed to anyone, on any install. **Nothing to change
on upgrade** — no API, token or configuration change, and no migration.

### Fixed

- **`:milestone_based` reveal conditions never fired.** `milestone_based_ready?`
  guarded on `respond_to?(:earned_milestones)`, and the engine has never defined
  `earned_milestones` — Onboardable exposes the awarded keys as
  `achieved_milestones`. The guard was therefore false for every host, and a
  feature configured with `reveal_condition: :milestone_based` stayed hidden
  forever no matter which milestones the user held.

  Nothing surfaced this at runtime: a reveal that does not happen looks exactly
  like one whose condition is not met yet, so the only symptom was a feature
  that never appeared.

  It now reads `achieved_milestones`, and still honours `earned_milestones` for
  any host that defines that method itself.

### Added

- **Behavioural tests for `ProgressiveDisclosure`**, which had none. The dummy
  app did not include the concern and had no `revealed_features` column, so the
  whole module was exercised only through the configuration validator — the
  reason a dead reveal condition could ship. The dummy now includes the concern
  and carries the column, and the suite covers milestone-, time- and
  disabled-state behaviour.


## [0.8.3] - 2026-08-21

Patch: the milestones page is reachable by hosts that keep `current_user` private.

Worth upgrading if you expose the milestones page and hand-roll authentication —
until now it redirected to your root path for every user, signed in or not.
**Nothing to change on upgrade** — no API, token or configuration change, and no
migration.

### Fixed

- **`MilestonesController` treated a private `current_user` as nobody being
  signed in.** Its `authenticate_user!` guard tested
  `respond_to?(:current_user)`, which omits private methods. Hosts that
  hand-roll authentication normally keep `current_user` private — a public
  method on a controller can be reached as an action — so for those apps the
  guard was false no matter who was signed in, and every request to
  `/milestones` redirected to the host's root path with "Please log in to view
  milestones". The page was unreachable, and nothing in the log said why.

  The guard now passes `include_all` (`respond_to?(:current_user, true)`), so a
  private `current_user` counts. Hosts whose `current_user` is public are
  unaffected.

  This survived because the dummy app used for testing defines `current_user`
  as a public method, which is not how a typical host defines it. The regression
  test makes it private for the duration of one request, so the suite now models
  both shapes.

  The other `respond_to?(:current_user)` call sites in the engine — the admin
  layout and `PersonalizationHelper` — are correct as they stand: they run in
  view context, where `helper_method` has already defined a public
  `current_user`.

## [0.8.2] - 2026-08-20

Patch: the admin dashboard reports milestone activity instead of hiding it.

Worth upgrading if you have `enable_milestones` on — the dashboard has been
showing no milestone section at all, whatever your users had earned. **Nothing
to change on upgrade** — no API, token or configuration change, and no
migration.

### Fixed

- **The admin dashboard's milestone panel never rendered**, on any install. Both
  `load_milestone_data` and `top_achieved_milestones` opened with
  `return unless defined?(RailsOnboarding::Milestone)`, and went on to query a
  `rails_onboarding_milestone_achievements` join table. Neither that model nor
  that table has ever existed in the engine — milestones are defined in the
  host's initializer and awarded onto the user record — so the guard was always
  false, the panel returned early, and the view's own
  `if defined?(RailsOnboarding::Milestone)` wrapper dropped the card entirely.
  An app with milestones enabled saw an admin dashboard reporting no milestone
  activity while achievements accumulated on `users.milestones_achieved`.

  The panel now reads the real storage: achievement counts per milestone key,
  total awards, distinct holders and points earned, all resolved against
  `configuration.milestones` for display copy and filtered by the dashboard's
  selected date range. Keys no longer present in the configuration are still
  listed, marked as such, so leftover data stays visible.

  It renders when milestones are enabled and the user model responds to the
  Onboardable API. No configuration change and no migration.

### Added

- **`Onboardable#achieved_milestone_entries`** returns each achievement as a
  `[key, achieved_at]` pair, so callers needing both at once no longer re-scan
  `milestones_achieved` once per key or re-implement its two stored formats.
  `achieved_at` is `nil` only for a legacy string entry on a record with no
  `last_milestone_at` to fall back on.

## [0.8.1] - 2026-08-08

Patch: tooltips land on their trigger again when the page is scrolled.

Worth upgrading if you use feature tooltips or the progress-step tooltips on any
page long enough to scroll. **Nothing to change on upgrade** — no API, token or
database change, and no migration.

### Fixed

- **Tooltips positioned against a scrolled page** appeared a full scroll offset
  away from their trigger. `.onboarding-tooltip` and `.step-tooltip` are
  `position: absolute` on `document.body`, so their `top`/`left` resolve against
  the document, but both controllers computed those coordinates from
  `getBoundingClientRect()`, which is viewport-relative. `window.scrollX/scrollY`
  is now added when the coordinates are applied. Affects
  `tooltip_controller.js` and `progress_controller.js`; the tour popup and the
  navigation and onboarding controllers were already `position: fixed` and were
  never affected.

## [0.8.0] - 2026-08-06

Minor: the brand colour's two jobs are now separate tokens, so the flow can be
themed for a dark background.

Worth upgrading if you theme the engine at all, and especially if your app has a
dark mode. **Nothing to change on upgrade** — every new token defaults to what it
replaced, so an app that sets none of them renders identically. No API or
database change, and no migration.

### Added

- **`--onboarding-primary-fill`, `--onboarding-primary-fill-hover` and
  `--onboarding-on-primary`**, splitting the brand colour's two jobs so the flow
  can be themed for a dark background. Fixes #2.

  `--onboarding-primary` was colouring text, borders and focus outlines *and*
  filling the surfaces that carry a label — buttons, step markers, the progress
  bar, the tooltip bubble. A light theme can serve both with one value. A dark
  theme cannot, and not as a matter of taste: against a `#16151a` page, a fill
  sitting behind a light label needs relative luminance ≤ 0.18 while text on
  that page needs ≥ 0.21. No value satisfies both at WCAG AA, so a host had to
  pick which half of the engine to break.

  Fills now read `--onboarding-primary-fill`, their labels read
  `--onboarding-on-primary`, and text, borders and outlines keep reading
  `--onboarding-primary`. All three new tokens default to what they replaced,
  so **a host that sets nothing sees identical output**.

  Theming a dark flow becomes:

  ```css
  :root {
    --onboarding-primary: #c57ab8;       /* readable as text on a dark page */
    --onboarding-primary-fill: #7d4874;  /* readable behind a white label */
  }
  ```

  `accent-color` on checkboxes and radios deliberately still reads
  `--onboarding-primary`: the browser picks the companion mark colour itself, so
  that one has no two-role conflict to resolve.

## [0.7.2] - 2026-08-06

Patch: buttons in the onboarding flow no longer render with the success-coloured
border meant for validated form fields.

Worth upgrading if you theme `--onboarding-success`, or if your primary actions
have looked subtly wrong. Nothing to configure, and no API or database change.

### Fixed

- **Validation styling no longer repaints every button.** The `:valid` rule in
  `accessibility.css` was written against a bare `input`, which also matches
  buttons. A submit button is permanently `:valid`, and having no placeholder it
  is permanently `:not(:placeholder-shown)` too — so the "this field is filled in
  correctly" green border landed on every primary action in the flow ("Let's Get
  Started", "Continue", "Complete Setup"), painting over the primary-coloured
  border `.primary-action` asks for and winning purely on source order.

  This went unnoticed while the default success colour sat close to the default
  primary indigo. Theme `--onboarding-success` to an actual green and you get a
  green outline around a brand-coloured button, which is how it surfaced.

  Both validation rules are now restricted to controls the user types into.
  Buttons are the regression; checkboxes, radios, file, range and colour inputs
  are excluded with them, since native controls render no border of their own and
  validity styling there is invisible at best. The `:invalid` half was harmless
  in practice — a button cannot be `:invalid` — but carried the same selector
  bug, so it gets the same treatment rather than staying a trap.

## [0.7.1] - 2026-08-05

Patch: `custom_css_path` now actually loads the stylesheet it names. It has been
part of the configuration DSL since it was introduced and nothing ever read it.

Worth upgrading if you want the onboarding flow to match your own design.
Nothing to configure unless you want it, no API or database change, and no
behaviour change for apps that leave `custom_css_path` unset.

### Fixed

- **`custom_css_path` is read rather than merely accepted.** The install
  generator writes a starter stylesheet to
  `app/assets/stylesheets/rails_onboarding_custom.css` and no layout ever linked
  it, so a host app could edit that file indefinitely and see nothing change —
  no error, no warning, just a page that kept its default colours.

  The engine layout now links the named asset last: after its own stylesheets
  *and* after the host's application bundle. Anything earlier loses to the
  engine at equal specificity, which is the trap hosts hit when they wired the
  file up by hand. The default stays `nil`, so nothing is loaded unless a host
  opts in:

  ```ruby
  config.custom_css_path = "rails_onboarding_custom"
  ```

  Steps declared with `path:` render in *your* layout, not the engine's, so the
  setting cannot reach those pages. Link the same stylesheet from those layouts
  too — again last — if you use them.

### Changed

- **The generated starter stylesheet points at the design tokens** instead of
  offering empty `.onboarding-container` / `.onboarding-progress` rules to fill
  in. Every rule in the engine reads the `--onboarding-*` custom properties, so
  redefining a token recolours the whole flow in one declaration and keeps
  working when the engine's own selectors change. The rule-level overrides the
  old template invited are the ones that break on upgrade. Existing files are
  untouched — the generator never overwrites them.

- **`custom_css_path` is type-checked** by the configuration validator, so a
  symbol or a stray `Pathname` fails loudly at boot rather than rendering a
  broken `<link>`.

## [0.7.0] - 2026-08-04

Minor: restarting a user's onboarding now actually sends them back through the
flow, and resetting clears their milestones.

Worth upgrading if you use `:complete_if` steps or the admin panel's Reset /
Restart buttons. Adds one optional migration, and changes what
`reset_onboarding!` clears by default — see below.

### Added

- **Replay mode, so restarting onboarding actually restarts it.** For a user
  whose data already satisfies every step's `:complete_if` — which is every
  established user — a restart did nothing visible. `/onboarding` re-checked
  each predicate, found them all satisfied, advanced through the entire flow in
  a single redirect, and landed the user back on the completion page with
  "Welcome! You've completed the onboarding." The welcome screen appeared first
  when step one had no `:complete_if`, which made it look like the flow had
  started before collapsing on the next click.

  `restart_onboarding!` now starts a replay: while one is active, a satisfied
  `:complete_if` no longer advances the user on its own — they also have to have
  been shown that step again. So a restart walks the real pages a second time
  without touching the host-app data those predicates read. The replay ends when
  the user completes or skips onboarding.

  New on `Onboardable`: `replaying_onboarding?`, `start_onboarding_replay!`,
  `end_onboarding_replay!`, `onboarding_step_replayed?`,
  `mark_onboarding_step_replayed!`, and `User.onboarding_replay_supported?`.

  Needs a new migration, `add_onboarding_replay_to_users` (two nullable columns,
  no indexes). It is optional: without those columns everything falls back to
  the previous auto-advance behaviour rather than raising, and the admin
  Restart button says so in its flash message. Flows that don't use
  `:complete_if` are unaffected either way.

### Fixed

- **`reset_onboarding!` now clears milestones.** It cleared progress, the
  completion flags and shown tooltips, but left `milestones_achieved`,
  `milestone_points` and `last_milestone_at` untouched. Since
  `achieve_milestone!` refuses anything already in `milestones_achieved`, a
  reset user could never re-earn them — they'd re-run the flow and finish with
  no milestone notice at all. Pass `clear_milestones: false` to keep the old
  behaviour, which is worth doing where milestones record real achievements
  rather than onboarding progress. `restart_onboarding!` takes the same
  keyword.

## [0.6.3] - 2026-08-01

Patch: the onboarding banner no longer shows a "Continue setup" link that does
nothing when clicked.

Worth upgrading if you use `:path` steps — steps that live on a page of your own
app rather than rendering a gem template. Nothing to configure, and no API or
database change.

### Fixed

- **The banner's "Continue setup →" link no longer renders when clicking it
  would do nothing.** On a `:path` step's own page, `/onboarding` re-checks
  `:complete_if`, finds it unmet, and redirects to the step's path — the page
  the user is already on. The link was offered unconditionally, so on that page
  it issued a `GET /onboarding` and nothing moved: no navigation, no message,
  no indication the click had registered.

  The banner now asks `onboarding_continue_available?` first. The link still
  appears everywhere else, and still appears on the step's own page once
  `:complete_if` passes — there it advances to the next step, which is the one
  case where continuing from that page is meaningful.

  The check is an exact path comparison, deliberately narrower than
  `on_current_step_page?`. That helper also counts any other action on the same
  controller, which is right for the loop guard that keeps it off the request
  completing the step, but wrong here: a step pointing at `/profiles/1/edit`
  leaves `/profiles/1` a different page, and Continue does move the user
  between them.

### Changed

- **`step_criteria_met?` moved from the onboarding controller into
  `ControllerHelpers` as `onboarding_step_criteria_met?`**, so the controller's
  advance logic and the banner evaluate `:complete_if` through one
  implementation rather than two — including its guarantee that a `:complete_if`
  raising an exception counts as "not complete" instead of breaking the flow.
  `onboarding_continue_available?` is exposed to views as a helper.

## [0.6.2] - 2026-07-31

Version bump only. Nothing the gem ships has changed since 0.6.1, so this
build is identical to that one.

Every commit since 0.6.1 is under `.github/`, which the gemspec does not
package: a GitHub Actions bump (`actions/upload-artifact` v5 → v7) and
Dependabot grouping and scheduling. Recorded here so the version history has
no gaps, not because there is anything to upgrade for.

## [0.6.1] - 2026-07-31

Patch: ships the license file, which the gem had been built without, and
corrects documentation that described options and a feature the gem does not
have.

No API or database change. If your application works on 0.6.0 it works on
0.6.1 unchanged — but if you configured the gem by copying from the README or
the guides, some of those snippets raised `NoMethodError`, and the corrected
versions are below.

### Fixed

- **`MIT-LICENSE` is now included in the gem.** The gemspec listed
  `MIT-LICENSE` as a top-level file, but the file had been moved into `docs/`
  along with the other documentation, so the glob matched nothing. Every build
  since that move shipped without a license file while its metadata declared
  MIT. The file is back at the repository root, which also lets GitHub detect
  the license.

- **The generated host-app README no longer points at a moved path.** The
  README written into your application by `rails g rails_onboarding:install`
  referred readers to `ESBUILD_SETUP.md` in the repository root; the guide now
  lives in `docs/`.

### Changed

- **Documented configuration options now match the ones that exist.** Roughly
  forty option names across the README and guides named accessors that are not
  on `Configuration`, so the snippets raised `NoMethodError` rather than being
  merely inaccurate. Corrections include `tooltips` → `feature_tooltips`,
  `api_mode` → `api_mode_enabled`, `enable_rate_limiting` →
  `rate_limiting_enabled`, `rate_limit` → `rate_limit_per_period` /
  `rate_limit_period`, `enable_personalization` → `personalization_enabled`,
  `personalizable_attribute` → `user_type_method`, `flows` →
  `personalized_flows`, and `background_job_adapter` →
  `background_jobs_enabled` / `background_jobs_queue`. `cache_configuration`
  and `cache_ttl` had no equivalent at all: caching is opt-in through the
  `Caching` concern's `ttl:` arguments, which is now what the guides show.

  The personalization example also had the wrong shape — `personalized_flows`
  takes plain step arrays, not `{ steps: [...] }` hashes — and named
  `personalized_onboarding_flow`, which is `personalized_steps`.

- **`CONFIGURATION_VALIDATION.md` is no longer packaged inside the gem.** It
  sat under `lib/`, so the gemspec's `lib/**/*` glob shipped it to every
  installation. It has moved to `docs/` with the other guides, which also
  repairs a link in `MIGRATIONS.md` that already pointed there.

- **The migration guide describes the versions this project actually has.** It
  had covered upgrading to 1.0.0 and 0.9.0, neither of which exists, and
  described 0.5.0 — a CSS namespacing release — as introducing analytics and
  milestones. It now documents the two breaking changes there have been: 0.5.0
  (CSS class names) and 0.2.0 (URL anchoring). `UPGRADE_GUIDE.md` covered the
  same ground and has been merged into it.

### Removed

- **Documentation for webhooks.** Webhook support was withdrawn before v0.2.5,
  the earliest tagged release, so no published version has ever had it. The
  documentation was never updated and still described configuring
  `config.webhooks`, `config.webhooks_enabled` and `config.webhook_secret_key`,
  none of which exist.

### Added

- **`CONTRIBUTING.md`**, which the README had linked to without it existing.

## [0.6.0] - 2026-07-30

Minor: the guided tour runs, tooltips can be dismissed, and bundler apps get
a supported way to re-sync the Stimulus controllers they vendor.

**If you install with esbuild, webpack or vite, run
`rails g rails_onboarding:update` after upgrading.** Those apps hold a copy
of the engine's controllers rather than importing them from the gem, so the
JavaScript fixes below do not reach you on a gem bump alone. The gem now
warns in development when that copy has drifted. Importmap apps import the
controllers from the gem and need no action.

The controllers also standardized on flat Stimulus identifiers (`tooltip`,
`tour`) rather than the prefixed `rails-onboarding--*` form. If you installed
into `app/javascript/controllers/rails_onboarding/`, the same `update`
generator moves you across — see the entry below.

### Added

- **`rails g rails_onboarding:update` re-syncs vendored Stimulus
  controllers.** Bundler apps copy the engine's controllers into their own
  tree, so unlike the engine-served CSS and views they don't pick up a gem
  bump and quietly go stale — with no signal beyond the behaviour being
  wrong. The generator force-copies every shipped controller (including
  `admin/`) into the host and writes a `.rails_onboarding_version` marker.
  It is scoped to those controllers alone: the initializer, migrations,
  `rails_onboarding_custom.css` and step views are never touched. The
  destination defaults to `app/javascript/controllers` and is overridable
  with `--path`.

- **A development-only warning when the vendored controllers are stale.**
  `Engine.warn_if_controllers_stale` logs at boot when the version marker is
  missing or doesn't match `RailsOnboarding::VERSION`, and points at the
  update command. It never raises, and it is silent in other environments.

### Changed

- **The flat Stimulus controller layout is now the standard.** The gem's own
  views have always used flat identifiers (`progress`, `navigation`,
  `milestone-*`, `tooltip`, …), but the update generator, the docs and two
  controllers still assumed the prefixed `rails-onboarding--*` form that a
  `rails_onboarding/` subfolder produces. In a correctly-flat install the
  scheduler and the tour therefore failed to connect — silently, the way an
  unresolved Stimulus identifier always does. Everything is now consistently
  flat: `tooltip_scheduler_controller` and `tour_controller` no longer
  hardcode the prefixed identifiers in the markup they generate or the
  controller lookups they perform, and the update generator copies into
  `app/javascript/controllers` and globs `*_controller.js` — which excludes
  `application.js`, since copying that would clobber the host's own Stimulus
  entrypoint.

  The staleness check reads the flat marker location but still falls back to
  the legacy `rails_onboarding/` subfolder, so an un-migrated app is nudged
  rather than left silently broken. `ESBUILD_SETUP.md` now leads with the
  generator and explains why the destination has to be flat.

- **Ruby 4.0.6.** `.ruby-version` and the bundle were updated. Development
  only — no change to the gem's supported Ruby range.

### Fixed

- **The guided tour now advances on its own.** The tooltip scheduler appends
  each tour step as a `trigger: auto` tooltip and relies on it appearing
  without user interaction, but the tooltip controller had no `auto` case —
  it fell through to the hover default, so tour steps only appeared on hover
  and the tour never advanced. There is now an `auto` case that shows on
  connect, deferred one macrotask with `setTimeout` rather than
  `requestAnimationFrame`, which is throttled in a backgrounded tab. Hiding
  is still driven by the scheduler.

- **The guided tour is no longer suppressed after one showing.**
  `recordTooltipShow` stored `Date.now()` as each tooltip's per-day value,
  while `shouldShowTooltip` compares that value against `maxDaily` as a
  count. A timestamp is always astronomically larger than any limit, so
  every step was suppressed after a single show: the tour displayed once and
  then never again on later loads, and the daily limit never actually
  counted anything. It now stores an incrementing count.

- **Guided-tour step content no longer renders inline on the page.**
  `createTooltipElement` appended each step's content in a visible `div`
  inside the target element — the dashboard title, say — so the copy
  appeared inline in the page while the floating popup showed it as well.
  That content div is now hidden. It has to stay in the DOM, because the
  tooltip controller reads its `innerHTML` to build the popup, but it must
  not render.

- **The tooltip dismiss button can now actually be clicked.** Every tooltip
  renders an "×" in its corner, but it was unreachable: the tooltip is
  appended to `document.body` rather than inside its trigger, so moving the
  pointer off the trigger towards the button fired `mouseleave`, and the
  tooltip tore itself down 100ms later — while the pointer was still crossing
  the 12px gap between the two. The button was visible, implied it was
  clickable, and never was. The tooltip now keeps itself alive while the
  pointer or keyboard focus is inside it, and the grace period after leaving
  the trigger is 300ms, enough to cross the gap. Leaving the tooltip still
  dismisses it as before.

  Two related timing bugs fell out of the same teardown path:

  - The 10-second self-dismiss on feature tooltips ran unconditionally, so a
    tooltip could expire out from under someone reading it or reaching for
    the button. The countdown is now paused while the pointer or focus is
    inside the tooltip and restarted on leaving.
  - That 10-second timer was never cancelled, so it stayed armed after its
    own tooltip was gone and removed whichever tooltip happened to be showing
    when it fired. The same held for the exit animation's teardown callback,
    which resolved `this.tooltip` when it ran rather than when it was
    scheduled: showing a tooltip again within the animation window meant the
    outgoing tooltip's callback removed the incoming one. Both now hold the
    element they were created for, and the timer is cleared on teardown.

  Keyboard users were affected by the same root cause and are also fixed:
  tabbing from the trigger to the dismiss button moved focus off the trigger,
  which fired `blur` and dismissed the tooltip before the button could be
  reached.

- **Wrapped tooltip text no longer runs underneath the dismiss button.**
  `.tooltip-inner` now reserves right padding when a dismiss button is
  present, since that button is absolutely positioned at `right: 0.25rem`
  and is `1.5rem` wide. The rule uses `:has()`, so single-line and
  non-dismissible tooltips keep their symmetric padding.

### Documentation

- **The flash partial is documented.** `_flash.html.erb` is the third
  host-rendered partial, and the one with a consequence for skipping it: the
  engine reports several conditions by replacing a `flash-messages` element
  over Turbo, and that element exists only if an application renders this
  partial. Without it those messages are silently dropped. The README now
  covers where to render it, its `notice:` / `alert:` / `error:` locals, that
  it falls back to `flash[:notice]` and `flash[:alert]` when given none, and
  that its root `id` is the Turbo target and must survive being copied.

- **The milestone partials are documented.** `_milestone_badge` and
  `_milestone_celebration` are rendered by host applications, like
  `_onboarding_banner`, but only the banner had instructions — the others
  could be found only by reading the source. The README now covers the
  locals each takes, where to get the milestone hashes, and the fact that
  the celebration is not self-guarding (unlike the banner) and needs its
  Stimulus controller registered, since it renders `is-hidden` and the
  controller is what reveals it.

- **Corrected the milestone API documentation, which described methods that
  do not exist.** Writing the above turned up four errors, each of which
  would fail for anyone following the README:

  - The configuration example identified milestones with `id:`; the field is
    `key:`. Configuration validation rejects a milestone without one, so this
    raised `InvalidMilestoneError` at boot.
  - `achieve_milestone!` was shown taking points as a second positional
    argument. Its signature is `achieve_milestone!(key, session_id: nil)`
    and points come from the milestone's configuration, so the documented
    call raised `ArgumentError`.
  - `onboarding_milestone_points` and `onboarding_milestones_achieved` were
    listed in both the usage section and the API reference. Neither exists;
    the real methods are `total_milestone_points` and `achieved_milestones`.

  The API reference also now notes that `achieved_milestones` returns keys
  rather than hashes, and lists `milestones_available` and
  `recent_milestones`, which were previously undocumented.

## [0.5.4] - 2026-07-29

Patch: fixes the milestone dashboard and celebration JavaScript, which
assumed the engine was mounted at the application root and injected an
empty celebration overlay.

Nothing to configure and no API change. These paths are reachable only once
an application renders the milestone views — nothing in the gem does — so if
you are not using milestones yet, this changes nothing for you.

### Fixed

- **Milestone JavaScript no longer assumes the engine is mounted at root.**
  `milestone_dashboard_controller` fetched `/milestones/:key` and
  `milestone_celebration_controller` navigated to `/milestones`, both
  literal paths. A Rails engine is mounted wherever the host chooses, so
  those resolved only in an app mounting at `/` — against the dummy app,
  `/milestones/first_step` returns 404 while
  `/rails_onboarding/milestones/first_step` is the real endpoint. Both
  controllers now take the path from the view, which builds it with the
  engine's route helper.

- **The runtime milestone celebration is no longer an empty overlay.**
  When `milestone_dashboard_controller` shows a celebration for a milestone
  named in `awarded_milestones`, it injected an overlay whose only content
  was the comment *"Celebration content will be rendered by the
  controller"* — but `milestone_celebration_controller` renders no content;
  it toggles classes and adds confetti. The injected element also had no
  `confetti` target and neither dismiss control, so it appeared as a
  full-screen dark backdrop containing nothing, with no confetti and no way
  to dismiss it before the eight-second auto-timer.

  The celebration controller now builds the same structure the
  `_milestone_celebration` partial produces when it connects to an overlay
  that has none, so both paths render identically and share the existing
  CSS. Server-rendered celebrations are untouched.

- **The milestone dashboard's Stimulus targets are connected.**
  `milestones/index.html.erb` declared `data-controller="milestone-dashboard"`
  but no `data-milestone-dashboard-target` attributes, while the controller
  declares `pointsValue`, `countValue` and `milestoneCard`. The points and
  milestone counters never animated and the card hover lift never attached —
  silently, since Stimulus returns empty target lists rather than raising.

## [0.5.3] - 2026-07-29

Makes the progress indicator visible. It was already written and styled but
nothing rendered it, so onboarding ran with no progress display at all.

Nothing to configure and no API change, but **expect onboarding pages to look
different**: with the header row now occupied, page content moves into the
grid's `1fr` row and is vertically centred, where it previously sat at the top
with that row left empty. See the entry below for the measurements.

### Added

- **The progress indicator now renders on onboarding pages.** The partial
  existed and was styled, but nothing displayed it — neither `welcome.html.erb`
  nor `step.html.erb` rendered it, so onboarding ran with no visible progress
  at all. It is now rendered from the engine layout, which means
  host-supplied step templates get it without having to know about it.

  It fills the header row of `.onboarding-container`, whose
  `grid-template-rows: auto 1fr auto` always anticipated one — the responsive
  and print rules already referenced `.onboarding-header`, but no base rule
  existed because nothing rendered it. One is now declared, matching
  `.onboarding-footer`.

  A side effect worth expecting: with the header row occupied, page content
  moves into the `1fr` row and fills it, so `.onboarding-content`'s existing
  `justify-content: center` finally takes effect. Previously content sat at
  the top of the viewport with the `1fr` row left empty, because the element
  was only as tall as its own content.

  The indicator only renders where `@current_step` and `@total_steps` are
  assigned, so milestone and A/B test pages sharing this layout are
  unaffected.

### Fixed

- **Progress step labels are no longer rendered at heading size.** The
  progress indicator wrapped each step name in `.step-title`, which
  `application.css` pairs with `.step-heading` as the page heading
  (`3xl`/700). Each label therefore rendered at 30px instead of the 12px its
  surrounding `.step-label` specifies. The label text now sits directly in
  `.step-label`.

## [0.5.2] - 2026-07-29

Patch: removes Turbo Stream code paths that never worked, so onboarding
navigation falls back to the plain redirects underneath them — which is what
already happened in practice, since the streams targeted elements that were
never on the page.

Treated as a patch because nothing that functioned is being taken away. In a
host app running turbo-rails, `Next`, `Skip` and `Back` should now actually
advance; without turbo-rails, behaviour is unchanged.

Note: `config.turbo_streams_enabled` governs nothing and did not before this
release either — no code has ever consulted it. Left in place rather than
removed, since taking a public config setting away is not a patch-level
change.

### Removed

- **The non-functional Turbo Stream navigation branches.** `next`, `skip`,
  `back`, `complete` and `restart` each had a `format.turbo_stream` branch
  alongside a correct `format.html` redirect, and none of them worked:

  - `turbo_stream.replace "onboarding-content"` and `"progress-indicator"`
    targeted ids that appear on no rendered page. The only
    `id="onboarding-content"` lived inside the partial being rendered *into*
    it, and `_progress_indicator.html.erb`'s root carries no id at all.
  - `turbo_stream.action(:redirect, …)` is a custom Turbo Stream action, and
    the gem registers no client-side handler for it, so Turbo ignores it.
  - `back` rendered `:back`, and `back.turbo_stream.erb` does not exist.

  In a host app with turbo-rails, submitting one of these forms therefore
  did nothing visible (or raised, for `back`), while the HTML path beneath
  it was correct all along. Removing the branches lets Turbo Drive follow
  the ordinary redirect, which is its native behaviour and needs no ids,
  partials or custom actions.

  The `flash-messages` streams are kept: `_flash.html.erb` carries that id
  and is a partial host applications render themselves, so those have a
  real target.

  Also removes `next.turbo_stream.erb`, `skip.turbo_stream.erb` and
  `_step_content.html.erb`, which nothing renders any more.

### Fixed

- **The admin flow preview uses the styled step class.** It wrapped its
  content in `.onboarding-step-content`, a class with no rules in any
  stylesheet, while `.step-content` — the class that actually carries the
  step layout (`max-width: 42rem`, centring, the responsive and print
  overrides, and the `data-step-changed` entry animation), and the one
  `step.html.erb` uses — matched nothing. The preview now matches how a real
  step renders.

  `_step_content.html.erb` had the same mismatch and was corrected too, but
  that partial has since been removed along with the Turbo Stream branches
  that were its only caller (see Removed above).

## [0.5.1] - 2026-07-29

Patch: rendering fixes to the feature tooltip. Nothing to configure, no API
change, and no effect outside that component.

### Fixed

- **Feature tooltips render as designed.** The second tooltip implementation,
  built by `onboarding_controller.js` as `.feature-tooltip`, had drifted from
  the stylesheet in three ways:

  - **Unreadable heading and body text.** The markup emitted a bare `<h4>`
    and `<p>`, which matched `.tooltip-content h4` / `p` in
    `application.css` — rules coloured for a light background
    (`var(--onboarding-text)`). That put near-black text on the tooltip's
    saturated indigo-to-green gradient. `tooltips.css` already contained
    `.feature-tooltip .tooltip-title` and `.tooltip-body` with the intended
    white-on-gradient treatment, but nothing ever carried those classes.
    The markup now uses them.
  - **A clipped "Got it" button.** It was given `.tooltip-close`, which is
    sized `1.5rem` square for an "×" icon, so the label overflowed its box.
    It now uses `.tooltip-action` inside `.tooltip-actions`, which is built
    for text buttons and supplies the separator and alignment.
  - **A missing arrow.** `.feature-tooltip::before` set only a border
    colour, with no `content`, `position` or `border-style`, so the
    pseudo-element was never generated. The base is now declared, and the
    controller adds `onboarding-bottom` or `onboarding-top` depending on
    whether it placed the tooltip below or above its target, so the arrow
    points the right way.

## [0.5.0] - 2026-07-29

Minor: completes the CSS isolation work. 0.4.0 stopped the gem's styles
leaking out into the host application; this release stops the host's styles
reaching in, by namespacing the 55 generic class names the gem's own
elements carried. It also fixes tooltips, which had been styled by hardcoded
inline values and ignored the theme entirely.

**Breaking** in two ways, both CSS-only: if your application targets any of
the renamed class names, or overrode `.rails-onboarding-tooltip`, those
selectors need updating. No Ruby API, configuration, or database change.

### Changed

- **55 generic CSS class names are namespaced with an `onboarding-` prefix.**
  0.4.0 scoped the gem's selectors so its styles could not escape into the
  host application. This closes the other direction: a host app that defines
  `.active`, `.error`, `.btn`, `.form-group`, `.progress-bar` or `.tooltip`
  would style the gem's own elements, because those elements carried exactly
  those class names.

  The pass covers bare state and position words (`active`, `completed`,
  `current`, `error`, `success`, `warning`, `info`, `show`, `hide`, `top`,
  `bottom`, `left`, `right`, and similar), names that clash with Bootstrap
  and Tailwind conventions (`btn`, `btn-primary`, `btn-secondary`,
  `form-group`, `progress-bar`, `progress-fill`), and generic component
  names (`tooltip`, `flash`, `empty-state`, `status-message`, `radio-group`,
  `checkbox-group`, `error-message`, `help-text`).

  Left alone: the ~190 already semi-namespaced names (`tour-*`,
  `milestone-*`, `feature-*`, `step-*`), which are unlikely to collide, and
  pagy's `.info` in the admin pagination, which is third-party markup the
  gem only styles.

  **Breaking** if your application targets any of these class names in its
  own CSS or JavaScript, or renders gem markup by hand. Add the
  `onboarding-` prefix. The four `status-message` modifiers became
  `onboarding-status-success` / `-error` / `-warning` / `-info` rather than
  `onboarding-success` / `-error`, because the latter two already existed as
  unrelated utility classes in `utilities.css` and would have merged.

### Fixed

- **Tooltips now follow the theme instead of hardcoded colours.**
  `tooltip_controller.js` built its element as `.rails-onboarding-tooltip`,
  a class with no rules anywhere, and then styled it entirely through an
  inline `cssText` with literal values (`background: #1f2937`). Meanwhile
  `tooltips.css` styled `.tooltip`, which nothing ever rendered. Tooltips
  therefore looked fine but ignored every `--onboarding-*` custom property
  and the dark-mode block, and editing `tooltips.css` had no effect at all.

  The controller now emits `.onboarding-tooltip`, matching the stylesheet,
  and appearance (background, colour, radius, shadow, padding, dismiss
  button) comes from CSS using the design tokens. Only the animation state
  stays inline, because `animateTooltipIn`/`Out` drive opacity and transform
  imperatively, and only positioning stays computed — the controller places
  the tooltip against the viewport with collision detection, so the old
  CSS-positioned variants (`bottom: calc(100% + …)`, `translateX(-50%)`)
  were removed rather than revived; they would have fought the computed
  `top`/`left`.

  The arrow colour was the subtlest part: the controller set
  `border-top: 6px solid #1f2937` as a shorthand, and an inline shorthand
  always beats a stylesheet longhand, so no CSS rule could recolour it. It
  now sets only the border width and style, leaving the colour to CSS, which
  keeps the arrow matching the tooltip body in both light and dark mode.

  If your application restyled tooltips by overriding
  `.rails-onboarding-tooltip`, switch to `.onboarding-tooltip` — or better,
  set the `--onboarding-*` properties, which now actually reach it.

- **Tooltip position classes no longer strip themselves incorrectly.**
  `tooltip_controller.js` cleared its position class with
  `className.replace(/\b(top|bottom|left|right)\b/g, "")`. `\b` treats `-` as
  a word boundary, so once the classes were namespaced that regex would also
  match inside other names. It now removes the exact classes via
  `classList.remove` and adds `onboarding-${position}`.

## [0.4.2] - 2026-07-28

Patch: dependency and CI maintenance only. No gem code changed, and
nothing here affects host applications — the gem's own dependency
constraints are unchanged, so what your app resolves is unaffected.

### Changed

- **csv 3.3.5 → 3.3.6** and **sqlite3 2.9.4 → 2.9.5** in `Gemfile.lock`
  (#105, #104). `csv` is a runtime dependency but is unconstrained in the
  gemspec, and `sqlite3` is only used by the dummy app's test database, so
  neither changes resolution for a host application.
- **`actions/checkout` v6 → v7** in the CI workflow (#103). Affects this
  repository's own builds only.

## [0.4.1] - 2026-07-28

Patch: finishes the CSS isolation work started in 0.4.0. That release
scoped the gem's selectors; this one namespaces its `@keyframes`, the
remaining piece of the gem's CSS that lived in a global namespace. Also
fixes a spinner that had been animating out of position because of a
keyframe name collision inside the gem.

Treated as a patch rather than a minor: keyframe names are internal, and
this lands as a continuation of 0.4.0's naming changes rather than as a
separate break for anyone to absorb.

### Fixed

- **The utilities spinner no longer jumps out of position.** `spin` was
  defined twice with different bodies — `flash_messages.css` used
  `transform: translate(-50%, -50%) rotate(360deg)` to hold its own
  centring, `utilities.css` used a plain `rotate(360deg)`. Keyframe names
  share one global namespace and last definition wins, and
  `flash_messages` loads after `utilities` in every bundle order the gem
  ships, so `.onboarding-spin` was silently animating with the flash
  variant. That spinner centres via negative margins rather than a
  transform, so the inherited `translate(-50%, -50%)` displaced it by half
  its own size for the whole animation. The two are now distinct
  (`onboarding-spin` and `onboarding-flash-spin`) and each behaves as
  written.

### Changed

- **All `@keyframes` are namespaced with an `onboarding-` prefix.**
  Keyframe names are a single global namespace shared with the host
  application, so the gem's `spin`, `pulse`, `fadeInUp`, `bounce`,
  `fadeOut`, `skeleton` and `sparkle` could be silently redefined by — or
  silently redefine — an identically named keyframe in the host app,
  depending only on stylesheet order. All 23 are now prefixed.

  Original names are preserved after the prefix rather than normalised to
  kebab-case, because the gem contains genuinely distinct pairs that
  normalising would have collided: `glowPulse` (tour) vs `glow-pulse`
  (milestones), and `celebrationPulse` (flash) vs `celebration-pulse`
  (milestones). The casing is therefore mixed, but no two names collapse
  onto each other.

  This is internal unless you referenced a gem keyframe by name from your
  own CSS or JS, in which case add the prefix.

## [0.4.0] - 2026-07-28

Minor: the gem's stylesheets no longer leak into the host application. If
you bundle the gem's CSS globally, this version changes how your own pages
look — by no longer restyling them. Two utility classes are renamed, which
is the only reason this isn't a patch.

### Fixed

- **The gem's stylesheets no longer leak styles into the host application.**
  `accessibility.css` in particular carried unscoped element selectors —
  `a`, `table`, `th`, `td`, `fieldset`, `legend`, `button`, `input`,
  `[role="dialog"]`, `ul[role="list"]` and others. Any host app that bundled
  the gem's CSS globally (`*= require rails_onboarding/application` under
  Sprockets pulls in every gem stylesheet via `require_tree`) had every link
  on every page underlined and recoloured, every table and fieldset
  restyled, a 44px floor forced onto every button, and `position: fixed`
  centring applied to any element with `role="dialog"`. `application.css`
  (bare `label`, `input[type="text"]`, `select`, `textarea`) and `mobile.css`
  (bare `button` and input selectors inside media queries) had the same
  problem in smaller form.

  Every such rule is now confined to markup the engine owns, via
  `:where(.onboarding-container)` or `:where(.onboarding-banner)`. `:where()`
  contributes zero specificity, so scoping changed no cascade relationships —
  `mobile.css`'s media-query overrides still win exactly the ties they won
  before. This makes good on the isolation contract `application.css` already
  documented at the top of the file ("No global element selectors without
  namespace scoping"), which the code did not honour.

  `@media (prefers-reduced-motion: reduce)` previously applied
  `animation-duration: 0.01ms !important` to `*, *::before, *::after`,
  disabling animation across the entire host application. It is now scoped to
  the engine's own markup — honouring that preference page-wide is the host
  app's call, not a mounted engine's.

### Changed

- **`.sr-only` and `.skip-link` are renamed** to `.onboarding-sr-only` and
  `.onboarding-skip-link`. Both are utilities intended for use outside
  `.onboarding-container` (a skip link has to be the first focusable element
  in the document), so they can't be scoped — prefixing is what keeps them
  from colliding. `.sr-only` in particular collided with the identically named
  class in Bootstrap and Tailwind. `.sr-only-focusable` becomes
  `.onboarding-sr-only-focusable`. The `.sr-only` definition here was also a
  duplicate of `.onboarding-sr-only` in `utilities.css` and has been dropped.
  If you referenced these gem classes in your own markup, rename them.

- **The `pulse-ring` keyframe is renamed** to `onboarding-pulse-ring`.
  Keyframe names share one global namespace with the host application.

## [0.3.4] - 2026-07-27

Patch: one link added to the admin sidebar. No API changes, nothing to
configure, and no effect outside the admin interface.

### Added

- **A "Home" item in the admin sidebar**, linking back to the host app's root.
  The engine is namespace-isolated, so the link resolves through `main_app`
  rather than the engine's own routes. A host app isn't obliged to define a
  root route, and the link lives in the admin layout, so it renders only when
  `root_path` actually exists — otherwise a missing route would raise on every
  admin page rather than on one link.

## [0.3.3] - 2026-07-27

Patch: additive and opt-in. Leave the new setting unset and nothing changes.

### Added

- **`config.admin_user_search`**, an override for the admin User Management
  search box. The built-in search is SQL, so it can't see through an encrypted
  email column — 0.3.2 made that failure honest (exact match under
  deterministic encryption, no email clause under non-deterministic) but
  partial matching over ciphertext isn't reachable from SQL at any price. Only
  the host app knows what it's willing to trade for it, so it can now supply
  the strategy: the lambda receives the scope already narrowed by the status
  and step filters plus the raw term, and returns a relation, so sorting and
  pagination still apply. Left unset, the built-in behavior is unchanged.

## [0.3.2] - 2026-07-27

Patch: no new dependencies and no API changes. Admin user search was
unusable on MySQL and actively misleading on any app with an encrypted
email column.

### Fixed

- **Admin User Management search raised a SQL syntax error on MySQL.** The
  search built `CAST(id AS TEXT)`, which is valid on PostgreSQL and SQLite but
  a syntax error on MySQL — it spells that type `CHAR`. Every search on a
  MySQL-backed app 500'd and redirected to the dashboard. The cast target now
  follows the adapter (`CHAR` on mysql2/trilogy, `TEXT` elsewhere; PostgreSQL
  can't simply use `CHAR`, which it reads as `character(1)` and would truncate
  the id to its first digit). The dummy app runs on SQLite, which accepts
  either spelling, so the test suite never saw it — the adapter mapping is now
  unit-tested directly for all three.
- **Search matched against ciphertext when the host app encrypts its email
  column.** With `encrypts :email`, the column holds ciphertext, so a
  substring `LIKE` can never match the plaintext an admin types — but it does
  match ciphertext that happens to contain the term, which surfaced as
  confident nonsense (in one real app, searching `4` returned 26 of 39 users).
  Search is now encryption-aware: deterministic encryption falls back to exact
  equality, which it supports; non-deterministic encryption drops the email
  clause entirely, since there is nothing searchable there. Searching by ID is
  unaffected either way.
- **Non-numeric searches no longer cast the id column at all.** An id renders
  as digits, so a term containing anything else can never be a substring of
  one. The clause was pure work — a full-table cast scan on every email
  search — and dropping it is exactly semantics-preserving.

## [0.3.1] - 2026-07-27

Patch: no new dependencies and no API changes, but it unblocks the admin for
any application that installed the gem on top of an existing `users` table.

### Added

- **`rails_onboarding:backfill_existing_users` rake task**, for applications
  that installed the gem on top of a populated `users` table. Those users have
  empty onboarding columns, so the admin reports every one of them as "Not
  Started" and `onboarding_required_for = :all_users` pushes them into a flow
  they don't need. The task marks them complete in batched `update_all`
  statements, dating `onboarding_completed_at` from each user's own `created_at`
  so completion-over-time charts don't spike on backfill day. Only users who
  never engaged are touched — not completed, not skipped, on no current step —
  so anyone mid-flow is left alone and the task is safe to re-run on a live app.
  Supports `BEFORE=`, `DRY_RUN=true`, and `BATCH_SIZE=`. Deliberately records no
  analytics events: these users never went through onboarding, and synthesizing
  events for them would put fiction into the funnel metrics. The underlying
  `RailsOnboarding::Backfill` module is public, and its `pending_scope` lets you
  inspect or further narrow the affected set from a console.

### Fixed

- **Admin user detail page 500'd on users with a `NULL` `created_at` or
  `updated_at`** with `undefined method 'strftime' for nil`, redirecting the
  admin back to the dashboard with a flash. Such rows are common in
  applications where the `users` table predates its timestamp columns or was
  populated by an import. The rest of the admin already handled this — the
  index renders `N/A`, the CSV export uses `&.iso8601` — but the show view
  called `strftime` unguarded. It now renders `N/A` to match. The activity
  timeline also drops entries with no timestamp rather than raising in its
  sort.
- **`needs_onboarding?` raised on a `NULL` `created_at`** under the
  `:new_users` strategy, which compared it against `1.hour.ago` — so a single
  legacy row broke every request that user made. An unknown signup time is now
  treated as "not recent", putting those users on the existing-user path.

## [0.3.0] - 2026-07-27

Minor rather than patch: pagy becomes a runtime dependency of the engine, so
this version pulls a new gem into every host application.

### Added

- **Pagination on the admin user list, backed by [pagy](https://github.com/ddnexus/pagy)**
  (now a runtime dependency, `~> 43.6`). The users index renders a page series
  nav plus a "Displaying users 1-25 of 38 in total" summary, styled to the
  existing admin theme. Page links carry the active search, status, and sort
  parameters, so paging no longer drops a filter. The pre-existing `?per_page=`
  parameter still works and is now capped at `MAX_PER_PAGE` (100) so a crafted
  URL can't request the whole table in one query.
- **Pagination on the admin Flows and A/B Tests screens.** All three index
  screens now go through one `Admin::BaseController#paginate` helper and share
  the `page`/`per_page` parameters and the `DEFAULT_PER_PAGE` / `MAX_PER_PAGE`
  constants. On Flows, the "Active Flow" banner is looked up independently of the
  page so it still shows when the active flow is on another page. A/B tests are
  config-defined rather than stored, so that list rarely reaches a second page;
  because the screen renders Active and Inactive sections off one collection, the
  combined list is paginated (active first) and the current page split back into
  the two sections, with the stat cards continuing to report whole-collection
  totals.

### Fixed

- **Admin User Management showed only the first 25 users with no way to reach
  the rest.** The controller applied a `limit`/`offset` by hand, but the view's
  pagination block was guarded on `@users.respond_to?(:total_pages)` - a
  Kaminari-ism left over from before any pagination gem was installed. A plain
  `ActiveRecord::Relation` never responds to `total_pages`, so the guard was
  always false and the page controls were silently skipped. Every user past the
  first page was unreachable through the UI.
- **The "Export CSV" button on admin User Management did nothing.** It was
  rendered as `link_to "Export CSV", "#"` - a placeholder that had never been
  wired up. There was no `export` route, no controller action, and no CSV
  generation behind it, so clicking it just jumped to the top of the page. Added
  the route (`GET /admin/users/export`), the action, and the export itself. The
  button now carries the filters in effect (`search`, `status`, `step`, `sort`,
  `direction`) through to the export, so the file matches the table on screen;
  `page`/`per_page` are ignored, since the export covers every matching user
  rather than the page being viewed. Columns are ID, Email (omitted when the user
  model has no `email` column), Status, Current Step, Progress (%), Completed At,
  Created At, and Last Activity, with timestamps in ISO 8601. Unlike the A/B test
  export this action doesn't use `respond_to`: CSV is its only representation,
  and a bare `/admin/users/export` would otherwise raise `UnknownFormat` and get
  turned into a dashboard redirect by the admin error handler.
- **CI had not run successfully in months, on any branch.** Three independent
  breaks were stacked: `Gemfile.lock` listed only `arm64-darwin` while the
  workflow runs on `x86_64-linux`, so bundler refused to install; both jobs
  pinned `ruby-3.4.4`, below the gemspec's own `required_ruby_version` floor of
  `>= 3.4.9`, while `.ruby-version` said `4.0.5`; and the test step ran
  `bin/rails db:test:prepare test`, which this engine's `bin/rails` cannot
  parse - it loads `rails/engine/commands`, whose router hands the whole argv to
  rake once the first argument matches a task, leaving no `test` task to land on.
  Each break only became visible once the one before it was fixed.
- **No merge to `master` ever produced a CI build.** The workflow triggered
  post-merge runs on `push: branches: [main]`, naming a branch this repository
  has never had. The gemspec's `changelog_uri` was wrong the same way and then
  some, pointing at `/blob/main/CHANGELOG.md` when the file lives at
  `docs/CHANGELOG.md` - a 404 in either half, and the "Changelog" link on the
  eventual RubyGems listing.

### Changed

- **Rubocop is clean across the project.** With CI running again for the first
  time in months, the lint job surfaced a backlog of 840 offences that had never
  been enforced. 773 were fixed by `bin/rubocop -a` (safe autocorrect only,
  no `-A`), overwhelmingly `Style/StringLiterals` and
  `Layout/SpaceInsideArrayLiteralBrackets`. The remaining 16 were false
  positives: generator templates under `lib/generators/**/templates/` are ERB,
  not Ruby, and are now excluded along with `test/dummy/db/schema.rb` and
  `coverage/`.

## [0.2.8] - 2026-07-26

### Fixed

- **Activating a saved flow silently broke path-based steps.** A flow
  persisted by the admin Flow Editor is stored as JSON, and JSON can't hold a
  Proc, so any `path:` or `complete_if:` option was dropped when the flow was
  written. Once such a flow was active (`Flow.seed_default!` marks the
  seeded-from-config flow active), `Configuration#steps` returned the
  proc-less flow steps: a path-based step lost its `:path` and rendered the
  "This step is not yet fully configured" fallback instead of redirecting to
  its host-app page, and lost its `:complete_if` so it could never
  auto-advance. `Configuration#steps` now re-hydrates the code-only,
  Proc-valued options from the statically-configured step of the same name
  when an active flow is used - the flow still owns presentation and ordering,
  but behavior that can only live in code is restored. Added an end-to-end
  regression test that seeds an active flow from a config whose profile step
  has a Proc `path`/`complete_if` and asserts the step still redirects and
  auto-advances.

## [0.2.7] - 2026-07-26

### Fixed

- **The onboarding layout never loaded any JavaScript.**
  `application.html.erb` (used for the welcome/step/onboarding pages)
  only linked stylesheets, so none of the engine's own Stimulus
  controllers (progress bar, milestone celebration, tooltips, tour,
  navigation) ever had a chance to run there - `admin.html.erb` already
  included this same tag. Added the matching
  `javascript_include_tag "rails_onboarding/application"`; verified in a
  live browser session that it loads without errors. Note: this alone
  doesn't make those controllers register - nothing imports/registers
  them for the engine's own pages yet, that's left to the host app's
  importmap/Stimulus manifest per the existing docs.

## [0.2.6] - 2026-07-26

### Changed

- **Removed inline styles across the admin/onboarding views and their
  Stimulus controllers**, following on from the 0.2.5 funnel bar fix.
  Progress-fill bars (admin user list/detail, onboarding banner, progress
  indicator) now drive their width via CSS custom properties instead of
  literal `style="width:...%"`; static one-off inline styles (the flows
  preview alert's margin, the milestone celebration's `display: none`, the
  step debug panel's styling) moved into real CSS classes.
- `progress_controller.js` sets `--onboarding-progress-width` via
  `style.setProperty` instead of `style.width`, drops the now-redundant
  manual transition/rAF dance (CSS already transitions `width` on
  `.progress-fill`), toggles a `.step-marker-pulse` class instead of
  `style.animation`, and moves the step tooltip's static styling into a
  real `.step-tooltip` CSS rule - previously dead code, since only the
  class name (with no matching CSS) was ever set on the element.
- `milestone_celebration_controller.js` toggles `.is-hidden`/`.is-fading`
  classes instead of writing `display`/`opacity`/`transition` directly.
- Left inline styles where they're actually necessary: mailer templates
  (most email clients strip `<style>` blocks) and per-instance random
  confetti/tooltip positioning that can't be expressed as a CSS class.

## [0.2.5] - 2026-07-26

### Added

- **`onboarding_step_started` analytics event** for a true entry funnel. The
  onboarding controller records this first-class event on a user's first entry
  to each step (refreshes and back-navigation don't duplicate it), replacing
  the ad-hoc `onboarding_step_view` custom event, whose `step` key didn't match
  the `step_name` convention. The admin dashboard funnel counts distinct users
  who *reached* each step, and the flows report's "started" vs "completed"
  columns are now genuinely distinct instead of showing identical completion
  counts.

### Fixed

- **Onboarding funnel bar hid its own label at 0%.** The step title/user-count
  label was rendered *inside* the percentage-width `.admin-funnel-bar`, so a
  step with `percentage: 0` (e.g. a fresh install where `@onboarding_started`
  is still zero) collapsed the label along with the bar, truncating the
  display. The label now renders in its own full-width `.admin-funnel-label`
  above a fixed-width `.admin-funnel-track`, so it stays visible regardless of
  the fill percentage. Also replaced the funnel bar's and daily-completions
  chart's literal inline `style="width: ...%"` / `style="height: ...%"`
  declarations with CSS custom properties (`--admin-funnel-width`,
  `--admin-bar-height`) consumed by `admin.css`, keeping all actual styling
  out of the view.

- **Admin dashboard crashed when there were no onboarding completions in the
  last 7 days.** The Daily Completions chart divided each bar by `max_count`,
  which was 0 whenever every day's count was 0 (`.max || 1` doesn't catch a
  `0`), so `count / 0` produced `NaN` and `Float#round` raised
  `FloatDomainError: NaN`. `BaseController#handle_admin_error` swallowed it
  into a redirect back to the dashboard, making the page unreachable for
  essentially every fresh install. The divisor is now clamped to at least 1.
  (Previously undetected because every dashboard controller test was skipped;
  the dashboard now has real render coverage.)

- **Admin analytics crashed against MySQL/SQLite.** The admin dashboard,
  flows, and user-detail controllers queried a non-existent `metadata`
  column (with a `step` key) using the SQL JSON operator `->>`. Analytics
  payloads are actually stored in the `properties` column — a
  JSON-serialized text column — keyed by `step_name`/`tooltip_feature`, and
  `->>` only works on a native `json`/`jsonb` column. On MySQL the dashboard
  logged `Unknown column 'metadata'` (rescued into a degraded "Error loading
  analytics"), the step funnel and flow stats silently reported zero, and a
  user's detail page raised `NoMethodError: undefined method 'metadata'`.
  These now read `event.properties` with the correct keys and the real
  built-in event types (`onboarding_step_completed`), filtering in Ruby so
  the reporting is portable across PostgreSQL, MySQL, and SQLite.
- **A/B test results crashed on non-`jsonb` databases.** `AbTestsController`
  filtered users with `ab_test_assignments->>'test' = ?` and the
  PostgreSQL-only `ab_test_assignments ? key` operator. Because
  `ab_test_assignments` is a serialized text column except when it is a
  native `jsonb` column, variant counts, conversion/skip rates, completion
  times, and the per-variant funnel now compute in Ruby via
  `AbTestable#ab_test_variant`, matching `Admin::AbTestsController`.

## [0.2.0] - 2026-07-19

### Changed

- **Breaking (URLs only):** the onboarding flow is now anchored at the
  engine's mount point (`resource :onboarding, path: ""`), so mounting at
  `/onboarding` yields `/onboarding` instead of the doubled
  `/onboarding/onboarding` (and `/onboarding/next`, `/onboarding/skip`,
  etc.). Route helpers (`onboarding_path`, `next_onboarding_path`, ...)
  are unchanged, so helper-based code needs no migration - only
  hardcoded URLs and bookmarks are affected. Existing installs that want
  the old URLs back can change their mount point to
  `mount RailsOnboarding::Engine => "/onboarding/onboarding"`.
- `needs_onboarding?`'s onboarding-page check and the onboarding banner's
  self-hide check are now segment-aware: a host page like
  `/onboarding_help` no longer counts as being "on" an engine mounted at
  `/onboarding` just because it shares the prefix.

### Fixed

- The onboarding banner partial leaked part of its own header comment
  ("Self-contained on purpose: ...") into the page: the comment embedded
  an example ERB tag, and an ERB comment terminates at the first `%>`
  sequence it contains, cutting the comment short and rendering the rest
  as text. The example no longer uses ERB delimiters, and a regression
  test asserts no comment text reaches the page.

## [0.1.9] - 2026-07-17

### Added

- Steps can now live on real host-app pages instead of gem-rendered
  templates, eliminating the need to duplicate existing views and
  controller logic into `app/views/rails_onboarding/onboarding/`:
  - New `path:` step option (Symbol/String route helper or Proc). When the
    current step has one, `/onboarding` redirects to that page and the host
    app's own controller and view do the work. If the path can't be
    resolved, the gem logs an error and falls back to rendering a template
    rather than stranding the user.
  - New `complete_if:` step option - a predicate called with the user on
    each visit to `/onboarding`. Every consecutive satisfied step is
    completed automatically (milestones and analytics included), so host
    controllers don't need to know onboarding exists. A raising predicate
    is logged and treated as not-yet-complete instead of erroring.
  - New `advance_onboarding!(step_name)` helper in
    `RailsOnboarding::ControllerHelpers` for explicit completion from a
    host controller action; deliberately a no-op unless the named step is
    the user's current step.
  - New `rails_onboarding/shared/onboarding_banner` partial: self-guarding
    onboarding chrome (progress, current step, continue/skip) that host
    layouts can render unconditionally on their own pages.
  - `needs_onboarding?` now returns false on the current step's own page,
    so a host-app `redirect_to onboarding_path if needs_onboarding?` guard
    can't ping-pong with the step-page redirect.
  - The configuration validator accepts the new options and warns about
    `path:` steps that define neither `complete_if:` nor `skippable: true`,
    since those can only advance via an explicit `advance_onboarding!`
    call.

## [0.1.8] - 2026-07-16

### Fixed

- `getFeatureTooltipContent()` in `tooltip_controller.js` had a hardcoded
  dictionary of 5 feature names left over from the gem's original host
  app, silently ignored `config.feature_tooltips` entirely, and showed a
  generic message for any other feature. Replaced it with a console
  warning pointing at the `data-tooltip-target="content"` /
  `data-tooltip-text` path, since static JS can't read server-side Ruby
  config.
- `markTooltipSeen()` POSTed to a hardcoded
  `/rails_onboarding/tooltips/mark_shown` URL with the wrong engine mount
  prefix and the wrong route shape, so dismissing a tooltip never
  actually persisted server-side. Added a `dismissUrl` Stimulus value so
  the host app supplies the real `dismiss_tooltip_path`, and switched
  from `Rails.ajax` (requires rails-ujs, which many Turbo-only Rails 7/8
  apps don't load) to `fetch`.
- Updated README's "Working with Tooltips" section, which referenced a
  `tooltip_tag` helper that doesn't exist anywhere in the gem.

## [0.1.7] - 2026-07-16

### Fixed

- The post-install README never told users they need a view per
  configured step - the gem only ships `welcome.html.erb`, so the other
  default steps (`profile`, `first_action`, `explore`) silently render a
  generic "not yet configured" placeholder until real views are added.
  Added a step covering this, with an example.
- Fixed `next_step_onboarding_path`, which doesn't exist as a route, to
  the real `next_onboarding_path` helper, in `README.md`, the
  post-install README, and `docs/MIGRATION_GUIDE.md`'s upgrade test
  example.

## [0.1.6] - 2026-07-14

### Fixed

- Fixed the post-install README's "visit /onboarding to test your setup"
  instruction - the engine is mounted at `/onboarding` and the onboarding
  flow is a singular `:show` resource under that, so the real path is
  `/onboarding/onboarding`.

## [0.1.5] - 2026-07-14

### Fixed

- Fixed CSS silently missing on Propshaft (Rails 8's default asset
  pipeline, including with cssbundling-rails): `application.css` bundles
  the gem's other stylesheets (tooltips, tour, milestones, mobile, flash
  messages, utilities, accessibility, progressive disclosure) via
  Sprockets `require` directives, which Propshaft doesn't process. Every
  doc and the engine's own onboarding layout only linked
  `rails_onboarding/application`, so most of the gem's styling never
  loaded on Propshaft - including on the engine's own `/onboarding`
  pages, not just host app integration. Fixed the layout to link every
  partial when Propshaft is detected, and updated `ESBUILD_SETUP.md`,
  `README.md`, `docs/ASSET_LOADING_GUIDE.md`, and the generator's printed
  post-install README with Propshaft-specific instructions.
- Reworked `ESBUILD_SETUP.md`'s Stimulus registration steps: copying
  controllers into a `rails_onboarding/` subfolder made
  `stimulus:manifest:update` derive prefixed identifiers
  (`rails_onboarding--onboarding`) that don't match the flat identifiers
  the gem's views render (`onboarding`, `tooltip`, etc). Controllers now
  get copied flat into `app/javascript/controllers/` so manifest-based
  auto-registration actually works instead of silently registering under
  the wrong name.

## [0.1.4] - 2026-07-13

### Fixed

- Fixed `db:migrate` failing on MySQL/MariaDB with "BLOB, TEXT, GEOMETRY or
  JSON column 'milestones_achieved' can't have a default value".
  `add_milestone_tracking_to_users` set a literal `default: "[]"` on a
  `:text` column, which MySQL/MariaDB reject outright. Dropped the DB-level
  default - `Onboardable` already treats a nil `milestones_achieved` as an
  empty array in Ruby, so nothing else needed to change. Added a test that
  statically scans all migration templates for this class of bug.

## [0.1.3] - 2026-07-13

### Fixed

- The install generator now actually wires up the `add_milestone_tracking_to_users`,
  `add_onboarding_indexes`, and `add_robustness_fields_to_users` migration
  templates. They existed in the gem since the milestones system was added
  but were never invoked, so `rails generate rails_onboarding:install`
  silently skipped them - the generator now creates six migrations instead
  of three.
- Fixed a duplicate index name in `add_onboarding_indexes` that collided
  with an index already created by `add_analytics_to_rails_onboarding` for
  a different column set, which made `db:migrate` fail with "index already
  exists" on every fresh install. Added a regression test that runs the
  generated migrations against a real database, up and down.
- Fixed the engine's Importmap integration: it appended the engine's pins
  to `config.importmap.paths` inside `config.after_initialize`, but
  importmap-rails had already drawn that array into the live map earlier
  in boot, so the append was a no-op and none of the gem's Stimulus
  controllers were ever registered. Verified all 15 controller pins now
  register correctly.
- Corrected the "protect your controllers" instructions in both the
  generated README and the main README: they referenced
  `before_action :require_onboarding` and `skip_onboarding_requirement`,
  neither of which exist. The real API is `needs_onboarding?` (a
  predicate you call from your own `before_action`) and
  `skip_onboarding_check`.
- Replaced the generated README's Sprockets-only CSS include snippet,
  which Propshaft (Rails 8's default asset pipeline) silently ignores,
  with `stylesheet_link_tag`/`javascript_include_tag`, verified against a
  fresh Propshaft app.
- Removed the generated README's reference to `ESBUILD_SETUP.md`, which
  the gemspec doesn't ship to installed apps; it now links to the GitHub
  repository instead.
- Moved `ESBUILD_SETUP.md` to the project root (it's installation
  documentation and belongs next to `README.md`) and updated it to list
  all 14 Stimulus controllers the gem ships, not just the original 4.

## [0.1.2] - 2026-07-10

### Fixed

- Removed leftover references to the original host app ("LOLOL") from the
  generated `config/initializers/rails_onboarding.rb`, the onboarding step
  navigation help text, and the ESBuild setup guide. The generated
  initializer now uses generic defaults (e.g. `:root_path` instead of an
  app-specific `:dashboard_path`) and includes guidance comments explaining
  each configuration option.

## [0.1.1] - 2026-07-10

### Fixed

- Install generator's `next_migration_number` no longer generates duplicate
  timestamps when creating multiple migrations in the same second, which
  caused `ActiveRecord::DuplicateMigrationVersionError` on `db:migrate`.

## [0.1.0] - 2025-11-18

### Added

#### Core Features
- Rails engine for customizable onboarding flows
- Configuration system for defining onboarding steps, tooltips, and redirects
- Onboardable concern for User models with progress tracking
- Controller helpers for enforcing onboarding requirements
- Installation generator with migration templates
- Database migration support for onboarding fields

#### Views & UI
- Complete view templates for all onboarding steps (welcome, profile, first_action, explore)
- Progress indicator and step navigation partials
- Responsive design with comprehensive mobile support
- Dark mode support
- Accessibility features (ARIA labels, keyboard navigation, screen reader support)

#### JavaScript/Stimulus
- Onboarding controller for step navigation
- Progress tracker controller
- Advanced tooltip system with smart positioning and collision detection
- Tooltip scheduler for progressive disclosure
- Tour controller with spotlight effects and guided walkthroughs
- Navigation controller with Turbo support

#### CSS & Styling
- Complete stylesheet suite (application, tooltips, utilities, accessibility)
- Tour styles with modal/overlay support
- Responsive mobile styles with advanced features
- Animation and transition effects

#### Advanced Features
- **Milestone System**: Complete achievement tracking with points, celebrations, and customizable triggers
- **Analytics & Metrics**: Comprehensive event tracking, funnel analysis, and user journey metrics
- **Smart Tooltips**: Context-aware tooltips based on user behavior
- **A/B Testing**: Test different onboarding flows with variant assignment and conversion tracking
- **Personalization**: Adaptive onboarding flows based on user type/role
- **Progressive Disclosure**: Feature revelation with multiple condition types
- **Interactive Tours**: Guided walkthroughs with step-by-step navigation
- **Onboarding Templates**: 5 pre-built flows (SaaS, E-commerce, Marketplace, Community, Education)

#### Robustness
- Error recovery with retry logic and error tracking
- Session management with browser refresh/navigation support
- Skip logic with conditional step skipping
- Rollback support for restarting or going back in onboarding
- Multi-tenant support with configuration inheritance
- Internationalization (i18n) support for multiple languages (en, es, fr)

#### Integration & Compatibility
- Devise integration for authentication
- Full Turbo/Stimulus compatibility for Rails 8+
- Background job support for emails and notifications
- Complete integration examples with tests

#### Admin Interface
- Analytics dashboard with visual reporting
- Flow editor for creating onboarding flows
- User management to track onboarding progress
- A/B test management interface

#### Performance & Scalability
- Caching for onboarding state and configuration
- Database optimization with proper indexing
- Lazy loading for onboarding components
- CDN support for assets

#### Documentation
- Comprehensive README with examples
- MILESTONES_GUIDE.md for milestone system implementation
- ANALYTICS_GUIDE.md for metrics and tracking
- RESPONSIVE_DESIGN.md for mobile optimization
- PERFORMANCE_GUIDE.md for scalability
- ADVANCED_FEATURES.md covering all advanced features
- API documentation for all public methods
- Migration guide for version upgrades
- Complete code examples for all integrations

#### Testing
- Comprehensive minitest test suite
- Integration tests for core components
- Example applications for different use cases

### Dependencies
- Rails >= 8.0.0
- Ruby >= 3.4.9
- csv (runtime; no longer a Ruby default gem as of Ruby 3.4)
- Optional: stimulus-rails >= 1.0.0
- Optional: turbo-rails >= 1.0.0

[Unreleased]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.6...HEAD
[0.8.6]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.5...v0.8.6
[0.8.5]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.4...v0.8.5
[0.8.4]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.3...v0.8.4
[0.8.3]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.2...v0.8.3
[0.8.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.1...v0.8.2
[0.8.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.7.2...v0.8.0
[0.7.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.7.1...v0.7.2
[0.7.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.7.0...v0.7.1
[0.7.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.6.3...v0.7.0
[0.6.3]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.6.2...v0.6.3
[0.6.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.6.1...v0.6.2
[0.6.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.5.4...v0.6.0
[0.5.4]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.5.3...v0.5.4
[0.5.3]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.5.2...v0.5.3
[0.5.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.5.1...v0.5.2
[0.5.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.4.2...v0.5.0
[0.4.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.4.1...v0.4.2
[0.4.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.3.4...v0.4.0
[0.3.4]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.3.3...v0.3.4
[0.3.3]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.3.2...v0.3.3
[0.3.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.2.8...v0.3.0
[0.2.8]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.2.7...v0.2.8
[0.2.7]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.2.6...v0.2.7
[0.2.6]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.2.5...v0.2.6
[0.2.5]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.8...v0.2.5
[0.1.8]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.7...v0.1.8
[0.1.7]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.6...v0.1.7
[0.1.6]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.5...v0.1.6
[0.1.5]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/bunnahabhain/rails_onboarding/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/bunnahabhain/rails_onboarding/releases/tag/v0.1.0
