# Feature Specification: Stops — Selecting Stops for a Route (Screen 1)

**Feature Branch**: `001-stops-selection` (spec directory; no git branch created by this command)

**Created**: 2026-12-20

**Status**: Draft

**Input**: User description: "Экран 1. Stops — выбор остановок для маршрута" (full description in Russian supplied via `/speckit-specify`: header with statistics, Stops/Instructions tabs, One stop / Multi-stop modes, debounced search with highlight and empty state, stop list, package-count popover, selected-stops panel, Continue button, A–Z alphabet navigation, and the screen state table).

## Clarifications

### Session 2026-12-20

- Q: What should "total packages" in the header mean when no stops are selected? → A: Sum of `packages_max` over all available stops.
- Q: Should the screen load the whole address book when it opens, or load more stops as the user scrolls? → A: Load page by page as the user scrolls. The letter bar and the packages total cover only the stops loaded so far.
- Q: Where should the route name in the header come from? → A: Fixed text taken from the design ("Morning route — Central area") for now.
- Q: When a stop is selected, what package count should it start with? → A: Always start at 1.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Select stops and continue to Instructions (Priority: P1)

A dispatcher opens the Stops screen for the current route, sees the full list of available stops with
the overall totals in the header, chooses a selection mode (One stop or Multi-stop), taps one or more
stops to select them, and presses Continue (or the Instructions tab) to move on to the next step,
carrying the selected stops and their package counts forward.

**Why this priority**: Picking the stops is the whole point of the screen. Without it no route can be
built. Everything else on the screen makes this task faster or more precise.

**Independent Test**: Open the screen, select stops in each mode, and press Continue. Check that the
next step receives exactly the selected stop identifiers with their package counts, and that the
header, list rows, selected-stops panel and Continue button change at every step.

**Acceptance Scenarios**:

1. **Given** the screen is open with no stops selected, **When** it renders, **Then** the header shows the route name, total packages and total stops (e.g. "38 packages | 14 stops"), the One stop / Multi-stop block is visible, the selected-stops panel is hidden, and the Continue button reads "Continue (0 stops)" and is disabled.
2. **Given** no stops are selected, **When** the user taps the Instructions tab or the Continue button, **Then** nothing happens and the user stays on Stops.
3. **Given** Multi-stop mode and no selection, **When** the user taps a stop, **Then** the stop becomes selected, its phone number is replaced by its package-count pill (e.g. "1×") while the initials avatar stays, the mode block disappears, the header shows only the packages in selected stops, the selected-stops panel appears with that stop, and the button reads "Continue (1 stop)" and is enabled.
4. **Given** Multi-stop mode with stops selected, **When** the user taps more unselected stops, **Then** each one is added to the selection, and the header total, panel and button count update.
5. **Given** One stop mode with stop A selected, **When** the user taps stop B, **Then** A is deselected and B becomes the only selected stop, and every dependent element updates.
6. **Given** a selected stop in either mode, **When** the user taps its row again, **Then** it is deselected, its phone number comes back in place of the pill, and it leaves the panel.
7. **Given** exactly one stop is selected, **When** the user deselects it (from the row or the panel), **Then** the screen returns to the Default state: header shows total packages and total stops, the mode block reappears, the panel hides, and Continue is disabled.
8. **Given** at least one stop is selected, **When** the user presses Continue or taps the Instructions tab, **Then** both actions do the same thing: they pass the current set of selected stop identifiers with their saved package counts to the Instructions step and move there.

---

### User Story 2 - Find stops by search (Priority: P2)

The dispatcher types part of a stop's name, street or phone number into the search field. The list
narrows to the matching stops, the matching fragment is highlighted, and the user can select stops
straight from the results.

**Why this priority**: The address book can be long. Search is the fastest way to reach a known stop,
but the screen still works without it (by scrolling).

**Independent Test**: Type queries of various kinds (name fragment, street, phone digits, a query
with leading or trailing spaces, a query with no matches, a fast-typed query) and check the results,
the highlighting, the empty state and the number of searches actually sent.

**Acceptance Scenarios**:

1. **Given** the search field is empty, **When** it renders, **Then** the placeholder reads "Search by name, street, or phone".
2. **Given** the user types "Sov", **When** results arrive, **Then** "Sova Studio Gallery" is listed with "Sov" visually highlighted and the rest of the text unchanged.
3. **Given** the user types "  King St  ", **When** the search is sent, **Then** the query sent is "King St": leading and trailing spaces are removed, inner spaces are kept, and letter case and characters are unchanged.
4. **Given** the user types several characters quickly, **When** typing pauses, **Then** only one search is sent, for the final text, not one per character.
5. **Given** the user changes the query while an older search is still pending, **When** the older response arrives after the newer one, **Then** the list keeps showing the results of the latest query.
6. **Given** a query with no matches, **When** the response is empty, **Then** the empty state shows the title "No stop found" and the text "Try another street or enter an address manually".
7. **Given** an active search, **When** the user clears the field, **Then** the original full stop list comes back.
8. **Given** stops are selected and the user searches, **When** results show, **Then** selected stops in the results still appear as selected with their package counts, and the selection, header and panel do not change because of the search.

---

### User Story 3 - Adjust package count per stop (Priority: P2)

For a selected stop, the dispatcher taps the package badge (e.g. "12×"), changes the number of
packages with the increase and decrease controls in a popover, and saves.

**Why this priority**: Package counts are part of what goes to the next step and drive the header
total. They are needed for accurate routes, but the default count already lets the main flow work.

**Independent Test**: Select a stop, open its popover, change the value, then either Save or dismiss,
and check the row, the panel and the header.

**Acceptance Scenarios**:

1. **Given** a selected stop, **When** the user taps its package badge, **Then** a popover opens showing the stop name, its address, the label "Number of packages", the current value, increase and decrease controls, and a Save button.
2. **Given** the popover shows 1, **When** the user looks at the decrease control, **Then** it is disabled, because the value cannot go below 1.
3. **Given** the popover is open, **When** the user increases or decreases the value without saving, **Then** the header, row and panel keep showing the previously saved value.
4. **Given** the user changed the value, **When** they press Save, **Then** the popover closes, and the row badge, the panel entry and the header total all show the new value, while other stops' counts stay the same.
5. **Given** the user changed the value, **When** they close the popover without Save (tap outside or dismiss), **Then** the change is discarded.
6. **Given** a stop with a known maximum packages per drop, **When** the value reaches that maximum, **Then** the increase control is disabled.

---

### User Story 4 - Review and remove selected stops from the panel (Priority: P3)

While building a selection, the dispatcher sees a panel of selected stops above the Continue button
listing each selected stop with its package count and a remove (×) control.

**Why this priority**: The panel makes the selection easy to review and correct, but deselecting from
the main list already gives the same result.

**Independent Test**: Select several stops, remove them one by one from the panel, and check that the
main list, header and button stay in sync, down to an empty selection.

**Acceptance Scenarios**:

1. **Given** stops are selected, **When** the panel renders, **Then** it shows one entry per stop with its name (shortened with an ellipsis if it is too long) and package count, with no visible title or count above the entries (as in the design); screen readers announce it as "Selected stops, {n}".
2. **Given** a stop in the panel, **When** the user taps its ×, **Then** it is deselected, its row in the main list returns to the unselected look, and the header and Continue count update.
3. **Given** one stop is left, **When** the user removes it from the panel, **Then** the panel hides and the screen returns to Default.

---

### User Story 5 - Jump through the list with alphabet navigation (Priority: P3)

The dispatcher uses the vertical A–Z bar on the left of the list to jump to stops whose names start
with a given letter.

**Why this priority**: It speeds up navigation in a long list, but scrolling and search already cover
the need.

**Independent Test**: With a known list, tap letters that have stops and letters that do not, scroll by
hand, and repeat during a search.

**Acceptance Scenarios**:

1. **Given** the list is shown, **When** the user taps a letter that has stops, **Then** the list scrolls to the first stop whose name starts with that letter.
2. **Given** a letter with no stops among the loaded stops, **When** it renders, **Then** it looks inactive and tapping it does nothing.
3. **Given** only some pages are loaded, **When** the bar renders, **Then** only letters present among the loaded stops are active, and more letters become active as further pages load.
4. **Given** the user scrolls by hand, **When** a different letter group reaches the top of the list, **Then** the highlighted letter changes to match.
5. **Given** an active search, **When** the bar renders, **Then** only letters present in the displayed results are active.
6. **Given** a search with no results, **When** the user taps any letter, **Then** no scrolling is attempted.

---

### Edge Cases

- **Loading the list**: while the stop list is loading for the first time, a loading state is shown. The header totals are not shown as zero during loading.
- **Load or search failure** (no connection, timeout, server error, rate limit): an error state with a retry action is shown. The current selection is kept. A failed search does not wipe the selection.
- **Scrolling to the end of the list**: the next page loads automatically. When the backend reports no more stops, no further loading is attempted. Fast scrolling MUST NOT send duplicate requests for the same page.
- **Selected stop no longer loaded** (e.g. after a new search resets paging): it stays selected, stays in the panel and keeps its package count.
- **Rate limiting**: the backend allows a limited number of requests per minute. Debounced search and loading the list efficiently must keep normal use within that limit. If the limit is hit anyway, the user sees a recoverable error, not a crash or a silently empty list.
- **Selected stop not in the current search results**: it stays selected, stays in the panel and keeps counting toward the header and Continue.
- **Long names, addresses or phone numbers**: text is cut off with an ellipsis as in the design, without breaking the layout.
- **Stop names that start with a digit or a non-Latin letter**: they still appear in the list. Because the A–Z bar only covers English letters, such names fall outside the letter groups (see Assumptions).
- **Missing optional fields** (e.g. no phone number): the row still renders. The missing field is left out, not filled with invented data.
- **Missing or invalid maximum packages**: no upper limit is enforced in the popover beyond the minimum of 1. An invalid value is not replaced with an invented one.
- **Mode switching**: the mode cannot be changed while any stop is selected, because the mode block is hidden.
- **Popover open while the stop is deselected** (e.g. through the panel): the popover closes and its unsaved changes are discarded.
- **Fast double taps on a row**: they result in a clean select-then-deselect, never a duplicate entry in the selection.
- **Whitespace-only query**: it is treated as an empty query and shows the original list.

## Requirements *(mandatory)*

### Functional Requirements

**Header**

- **FR-001**: The screen MUST show a header with the app icon, the Route Builder logo and the route name. For now the route name is the fixed text "Morning route — Central area" from the design, cut off with an ellipsis if it does not fit.
- **FR-002**: With no stops selected, the header MUST show two figures: total packages, which is the sum of each loaded stop's maximum packages per drop (`packages_max`), and the total number of available stops. The stop count is the number of unique stops loaded once the end of the list is reached. Until then it is the backend's reported total, as a provisional figure, because the backend's total is known to be one too high (see `research.md` R4 and ADR 0001). Total packages covers only the stops loaded so far and grows as more pages load. Stops with a missing or invalid maximum add nothing to the packages total.
- **FR-003**: With at least one stop selected, the header MUST show only the total of saved package counts across the selected stops.
- **FR-004**: The header total MUST update right after a stop is selected or deselected (from the list or the panel), and after a package count is saved.
- **FR-005**: When the last selected stop is deselected, the header MUST go back to the two-figure display of FR-002.

**Tabs**

- **FR-006**: The screen MUST show two tabs under the header, Stops and Instructions. Stops is active by default.
- **FR-007**: The Instructions tab MUST be unavailable when no stops are selected, and available when at least one is.
- **FR-008**: Activating the Instructions tab MUST run exactly the same action as pressing Continue (FR-036).

**Selection modes**

- **FR-009**: The screen MUST offer two selection modes, One stop and Multi-stop, shown above the search field. One stop MUST be active by default.
- **FR-010**: The mode block MUST be visible only when no stops are selected, and MUST hide as soon as the first stop is selected.
- **FR-011**: The selected mode MUST stay fixed while any stop is selected, and MUST NOT change by itself.
- **FR-012**: In One stop mode, selecting a stop MUST replace any previously selected stop, so at most one stop is selected at a time.
- **FR-013**: In Multi-stop mode, the user MUST be able to select any number of stops.
- **FR-014**: In both modes, tapping a selected stop MUST deselect it.

**Search**

- **FR-015**: The screen MUST provide a search field with the placeholder "Search by name, street, or phone".
- **FR-016**: Search MUST match stops by name, address or phone number.
- **FR-017**: Before a search is sent, only leading and trailing whitespace MUST be removed. Inner whitespace, letter case and characters MUST stay as typed.
- **FR-018**: Search MUST be debounced, so that one search is sent after the user pauses typing rather than one per keystroke. The pause defaults to about 300–400 ms.
- **FR-019**: Only the results of the latest query MUST be displayed. A late response to an earlier query MUST NOT replace them.
- **FR-020**: In results, the part of the name, address or phone that matches the query MUST be visually highlighted, and the rest of the text left unchanged.
- **FR-021**: When a search returns no stops, the screen MUST show the empty state with the title "No stop found" and the text "Try another street or enter an address manually".
- **FR-022**: Clearing the search field (or leaving only whitespace) MUST bring back the original full stop list.

**Stop list**

- **FR-023**: The list MUST show each stop as a row with its initials avatar, name, address and phone number.
- **FR-023a**: The list MUST load stops page by page. The first page loads when the screen opens, or when a new search query is sent. The next page loads automatically as the user scrolls near the end of the loaded stops, until the backend reports there are no more. A loading indicator MUST show at the end of the list while a page is loading. If loading a later page fails, the stops already loaded MUST stay, and an inline retry MUST be offered at the end of the list.
- **FR-024**: Tapping an unselected row MUST select the stop, add it to the selection, and replace the phone number with the package-count pill (e.g. "1×"); the initials avatar stays (docs/decisions.md row 1).
- **FR-025**: Tapping a selected row MUST deselect the stop, remove it from the selection, and bring back the phone number.
- **FR-026**: Every select or deselect action MUST update the header, list rows, selected-stops panel, tabs and Continue button together.
- **FR-027**: A newly selected stop MUST start with a package count of 1, whatever its `packages_max`. A stop that is deselected and selected again starts at 1 again: its earlier saved count is not remembered.

**Package count**

- **FR-028**: Tapping the package-count badge of a selected stop MUST open a popover showing the stop name, its address, the label "Number of packages", the current value, increase and decrease controls, and a Save button.
- **FR-029**: The package count MUST NOT go below 1. The decrease control MUST be disabled at 1.
- **FR-030**: When the stop has a valid maximum packages per drop, the package count MUST NOT go above it, and the increase control MUST be disabled at the maximum.
- **FR-031**: Changes in the popover MUST stay local until Save. Before Save they MUST NOT affect the header, row, panel or the data passed on by Continue.
- **FR-032**: Pressing Save MUST store the value for that stop only, close the popover, and update the row badge, the panel entry and the header total.
- **FR-033**: Closing the popover without Save MUST discard the unsaved changes.

**Selected-stops panel**

- **FR-034**: When at least one stop is selected, a panel of selected stops MUST appear above the Continue button. It shows one entry per stop with its name (shortened if needed), package count and a remove (×) control, as in the design. It MUST NOT show a visible title or count (the count is on the Continue button, FR-036); for screen readers it MUST be announced as "Selected stops, {n}". It MUST be hidden when nothing is selected.
- **FR-035**: Removing a stop through × MUST deselect it everywhere and update the header and Continue. Removing the last stop MUST return the screen to Default.

**Continue**

- **FR-036**: The Continue button MUST be disabled with no selection and enabled with at least one selected stop. Its label MUST include the number of selected stops (e.g. "Continue (0 stops)", "Continue (1 stop)", "Continue (4 stops)").
- **FR-037**: Pressing Continue MUST check that at least one stop is selected, build the current set of selected stops, pass each stop's identifier and saved package count to the Instructions step, and move there. The Instructions screen itself is out of scope.

**Alphabet navigation**

- **FR-038**: A vertical A–Z bar MUST be shown to the left of the list.
- **FR-039**: Tapping a letter MUST scroll the list to the first loaded stop whose name starts with that letter, ignoring case. The bar MUST NOT trigger loading of further pages.
- **FR-040**: Letters with no loaded stops MUST look inactive and do nothing when tapped. Letters become active as new pages bring in matching stops.
- **FR-041**: The letter of the group at the top of the visible list MUST be highlighted, and MUST update as the user scrolls by hand.
- **FR-042**: During a search, the bar MUST consider only the displayed results. With no results, tapping a letter MUST NOT try to scroll.

**States and resilience**

- **FR-043**: The screen MUST support these states: Default, One stop selected, Multi-stop selected, Search active, Search results, Search empty, Package editing, Selection cleared. Selection cleared looks the same as Default. It MUST also support Loading and Error with retry. In Search active (typing has paused but results have not arrived yet), the previous results stay visible and a small loading indicator shows in the search field, unless the approved design shows a different treatment.
- **FR-044**: A loading or search failure MUST show an error state with retry, and MUST keep the current selection.
- **FR-045**: The selection (stops, package counts and mode) MUST be kept while the user searches, scrolls or opens and closes popovers.
- **FR-046**: Visual appearance and every state above MUST match the approved design (`designs/Route Builder - Screens.html`).

### Key Entities *(include if feature involves data)*

- **Stop**: an entry in the dispatcher's address book. Attributes used here: stable identifier, name, address, phone (may be missing), maximum packages per drop (may be missing), zone. Name, address and phone are what search matches against. The first letter of the name sets its alphabet group.
- **Selected stop**: a stop in the current selection, with its saved package count (whole number, at least 1, at most the stop's maximum when that maximum is known). Selected stops keep the order in which they were selected.
- **Selection**: the chosen mode (One stop or Multi-stop) and the ordered set of selected stops. It produces the derived figures: number of selected stops and total packages.
- **Route summary**: the route name and the overall totals (total packages and total stops) shown in the header when nothing is selected.
- **Search query**: the text as typed, and the trimmed query actually sent. Only the latest query's results are shown.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A dispatcher can find a known stop by search and select it in under 10 seconds.
- **SC-002**: A dispatcher can build a 4-stop selection with adjusted package counts and press Continue in under 60 seconds.
- **SC-003**: Every select, deselect, remove or Save action updates the header, row, panel and Continue label within one visible frame of the action (perceived as instant). There is no point where these elements disagree.
- **SC-004**: Typing a 10-character query at normal speed sends no more than 2 searches.
- **SC-005**: In 100% of tested out-of-order response cases, the list shows the results of the latest query.
- **SC-006**: Search results appear within 1 second of the user pausing typing, under normal network conditions.
- **SC-007**: The data passed on by Continue matches what is on screen (selected stops and saved package counts) in 100% of test cases, and is identical whether the user starts from Continue or from the Instructions tab.
- **SC-008**: Every state listed in FR-043 can be reproduced and matches the approved design on review.
- **SC-009**: Tapping an active alphabet letter brings the matching group into view within 0.5 seconds.

## Assumptions

- **Source of the stops**: stops come from the dispatcher's address book on the backend (`GET /v1/stops` in `backend/API.md`). That service supports search across name, address and phone digits, returns results a page at a time (at most 50 per page), and limits each client to 30 requests per minute. The screen loads pages as the user scrolls (confirmed in Clarifications, 2026-12-20). The page size is decided in planning.
- **Header totals**: "total stops" follows FR-002: the backend's `total` is shown only as a provisional figure until the end of the list is reached, then the app's own count of unique stops replaces it (ADR 0001). "Total packages" is the sum of `packages_max` across the stops loaded so far (confirmed in Clarifications, 2026-12-20). It matches the design figure only once every page is loaded. The backend has no "current package count" per stop. This rule is kept separate so it can be changed if the backend adds real counts later.
- **Starting package count**: a newly selected stop always starts at 1 package (confirmed in Clarifications, 2026-12-20). The design's example values (e.g. 12×, 3×) are read as counts the user has edited. As a result, the header total after selecting stops is usually smaller than the Default total, which is based on `packages_max`.
- **Upper limit**: the stop's maximum packages per drop (`packages_max`) is the upper limit for its package count. When the value is missing or invalid, only the minimum of 1 applies.
- **Route name**: the backend has no endpoint for a draft route's name, so the header shows the fixed text "Morning route — Central area" from the design (confirmed in Clarifications, 2026-12-20). The text is kept in one place so it can be replaced by a real source later. It is not editable on this screen.
- **Initials avatar**: every row shows a 40 px avatar with the first letters of the first two words of the name, skipping "The/A/An" (e.g. "FL" for Flower Lakes), as in the design (docs/decisions.md row 2).
- **List order**: checked against the real backend: it does **not** sort stops by name (`research.md` D1). The app sorts the loaded stops by name itself, ignoring case, so letter groups are ordered within the loaded stops. Names whose first character is not A–Z are grouped after Z and have no letter in the bar. The discrepancy is recorded in `docs/api-notes.md`.
- **Default mode**: the screen opens in One stop mode, as the approved design shows it active in the Default state. The mode labels follow the design: "One stop / Single delivery" and "Multi-stop route / Several stops". The selected mode is not remembered after the screen is closed.
- **Highlighting**: matches are highlighted ignoring case, in name, address and phone. When the backend matched on phone digits only (e.g. the query "7700 900" against "07700 900075"), a highlight is shown wherever the typed text appears in the displayed phone number.
- **Selection persistence**: the selection lives only while the user is building this route. Saving drafts across app restarts is out of scope.
- **Out of scope**: the Instructions screen, creating the route, entering an address manually (mentioned only in the empty-state text), filtering by zone, and photos of stops.
