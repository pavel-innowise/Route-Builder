# Feature Specification: Instructions — Driver Instructions per Stop (Screen 2)

**Feature Branch**: `002-stop-instructions` (spec directory; no git branch created by this command)

**Created**: 2026-12-21

**Status**: Draft

**Input**: User description: "Screen 2 — Instructions" (full description in Russian supplied via
`/speckit-specify`: vertical feed of stop cards, stop name and package count, address, photos from
the last delivery, special instructions field with a 250-character counter and Clear all, Photo of
the drop-off point entry, automatic saving, position indicator, swipe right to remove a stop, the
pinned Finish instructions button with the "instructions required" warning, and the table of
screen states). Backend, API and server logic were explicitly left out of the description.

Design reference: Screen 2 · Instructions (states 5 "At rest", 6 "Keyboard open, instruction
missing", 7 "Removing a stop") in `designs/Route Builder - Screens.html`. The description refers to
it as `Route Builder - Screens(1).html`; it is the same file.

## Clarifications

### Session 2026-12-21

- Q: What does tapping "Photo of the drop-off point" do in this release? → A: The entry is shown; tapping it shows a "coming soon" message and changes nothing else.
- Q: What does a successful Finish lead to? → A: The route is created and the driver is notified about every stop; a success confirmation appears and the user returns to an empty Stops screen.

### Session 2026-12-21 (planning)

- Q: The design, this spec and `backend/API.md` allow 250 characters of instructions, but the real service keeps only the first 200 and drops the rest without an error. What should the screen do? → A: Limit the field to 200 characters and show the counter as "n/200", so the driver always receives exactly what was typed. This is the only change from the design's "/250"; the limit is one setting and returns to 250 when the service is fixed (ADR 0002).
- Design check: design state 6 shows the keyboard covering the Finish instructions button, so the spec now follows the design (User Story 2 scenario 4, FR-038).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Write instructions for every stop and finish (Priority: P1)

After choosing stops on the Stops screen, the dispatcher lands on the Instructions screen. It shows
one card per selected stop in a vertical feed. The dispatcher scrolls from card to card, types
special instructions for the driver into each card, and presses Finish instructions when every
stop has instructions.

**Why this priority**: Writing per-stop instructions and finishing the step is the purpose of the
screen. Everything else on the screen supports this task.

**Independent Test**: Arrive from Stops with several selected stops, type instructions into each
card, scroll between cards, and press Finish instructions. Check that every card shows the right
stop, that typed text is kept when moving between cards, and that finishing hands over each stop
with its package count and its instructions.

**Acceptance Scenarios**:

1. **Given** the user arrives from Stops with N selected stops, **When** the screen opens, **Then** it shows N cards in the same order as the selection, the first card is active in the centre, the next card is partly visible below it, the position indicator on the left shows N marks with the first one highlighted, and the Finish instructions button is pinned at the bottom.
2. **Given** a card, **When** it renders, **Then** it shows the stop name and its package count on one line (for example "Sova Studio Gallery" and "12×"), the address on the next line (for example "42 King St, Northbridge"), the "Photos from the last delivery" block, the instructions field, the counter with Clear all, the "Photo of the drop-off point" entry, and the caption "Instructions save automatically and go to the driver when you finish".
3. **Given** an empty instructions field, **When** it renders, **Then** it shows the placeholder "Special instructions for the driver…" and the counter reads "0/200".
4. **Given** the user types "Leave it at the main entrance with the guard. Ring twice and wait outside." (74 characters), **When** each character is entered, **Then** the counter updates on every keystroke and ends at "74/200".
5. **Given** the user typed instructions in one card, **When** they scroll to another card and back, **Then** the text is still there, without any Save action.
6. **Given** every stop has instructions, **When** the user presses Finish instructions, **Then** the step completes and every stop is handed over with its identifier, its package count from the Stops screen, and its instructions text: the route is created, the driver is notified about every stop, a success confirmation appears, and the user returns to an empty Stops screen.

---

### User Story 2 - Be stopped from finishing with a stop that has no instructions (Priority: P1)

The dispatcher presses Finish instructions while one or more stops still have no instructions. The
screen does not finish. It brings the first stop without instructions into view and marks every
such stop with a warning, so the dispatcher can fill them in.

**Why this priority**: Instructions are mandatory per the design. Without this rule a route could be
sent to the driver with stops that have no guidance.

**Independent Test**: Leave one or more cards empty (or containing only spaces), press Finish
instructions, and check that nothing is handed over, the warnings appear on exactly the empty
cards, and the first empty card is brought into view. Fill them in and check that the warnings
clear and Finish succeeds.

**Acceptance Scenarios**:

1. **Given** at least one stop has no instructions, **When** the user presses Finish instructions, **Then** nothing is handed over and the user stays on the screen.
2. **Given** the same press, **When** the screen reacts, **Then** every stop without instructions shows its field with the warning border and the message "Add instructions for this stop before finishing" under it, and the feed scrolls so the first such stop is the active card.
3. **Given** a stop shows the warning, **When** the user types at least one non-space character into it, **Then** the warning border and message disappear from that card.
4. **Given** a stop shows the warning and the user taps its field, **When** the keyboard opens, **Then** the field and the warning stay visible above the keyboard, and the Finish instructions button is covered by the keyboard until it closes, as in design state 6.
5. **Given** a field contains only spaces or line breaks, **When** the user presses Finish instructions, **Then** that stop counts as having no instructions.
6. **Given** the user has not yet pressed Finish instructions, **When** a card's field is empty, **Then** no warning is shown; the warning appears only after a Finish attempt.

---

### User Story 3 - Clear instructions in one tap (Priority: P2)

The dispatcher wants to rewrite a stop's instructions from scratch and taps Clear all under the
field.

**Why this priority**: It is a convenience. The text can also be deleted by hand.

**Independent Test**: Type text, tap Clear all, and check the field, the counter and the link
state. Tap Clear all on an empty field and check that nothing happens.

**Acceptance Scenarios**:

1. **Given** a field with text, **When** the user taps Clear all, **Then** the text is removed, the placeholder shows again, and the counter reads "0/200".
2. **Given** an empty field, **When** it renders, **Then** Clear all looks inactive and tapping it does nothing.
3. **Given** a field with text, **When** it renders, **Then** Clear all looks active.
4. **Given** the user cleared a field with Clear all, **When** they press Finish instructions, **Then** that stop counts as having no instructions (User Story 2).

---

### User Story 4 - Remove a stop from the route by swiping (Priority: P2)

While reviewing the feed, the dispatcher decides a stop should not be in the route. They swipe its
card to the right. A dark area with "Remove from route" opens behind the card. Continuing the swipe
removes the stop.

**Why this priority**: It corrects the route without going back to the Stops screen, but going back
and deselecting the stop gives the same result.

**Independent Test**: Swipe a card partway and release, then swipe one past the removal point.
Check the card, the feed, the indicator and what is handed over on Finish. Remove the last
remaining stop and check where the user ends up.

**Acceptance Scenarios**:

1. **Given** a card, **When** the user drags it to the right, **Then** the card follows the finger and a dark area with the label "Remove from route" is revealed on its left (design state 7).
2. **Given** a partial swipe, **When** the user releases before the removal point, **Then** the card slides back and nothing changes.
3. **Given** a swipe, **When** the user continues past the removal point, **Then** the stop is removed at once: its card leaves the feed, the next card (or the previous one if it was the last) becomes active, and the indicator loses one mark.
4. **Given** a stop was removed, **When** the user presses Finish instructions, **Then** the removed stop is neither handed over nor checked for instructions.
5. **Given** a stop was removed, **When** the user goes back to the Stops screen, **Then** that stop is no longer selected there, and the header, panel and Continue button show the smaller selection.
6. **Given** only one stop is left, **When** the user removes it, **Then** the user is returned to the Stops screen with no stops selected.
7. **Given** a screen-reader user, **When** focus is on a card, **Then** a "Remove from route" action is available without the swipe gesture.

---

### User Story 5 - See photos from the last delivery (Priority: P3)

To write accurate instructions, the dispatcher looks at photos taken at this stop during the last
delivery (for example "Entrance", "Parking", "Back door").

**Why this priority**: The photos help, but instructions can be written without them.

**Independent Test**: Open cards for stops with three photos, fewer photos, no photos, and photos
that fail to load. Check the layout and labels in each case.

**Acceptance Scenarios**:

1. **Given** a stop with photos from the last delivery, **When** its card renders, **Then** the "Photos from the last delivery" heading is shown with the photos side by side in one row, each with its label (Entrance, Parking or Back door) on a dark strip at the bottom.
2. **Given** the photos are still loading, **When** the card renders, **Then** placeholder tiles of the same size are shown in their place.
3. **Given** a stop with no photos from the last delivery, **When** its card renders, **Then** the block shows the heading and the text "No photos from the last delivery" instead of tiles.
4. **Given** the photos could not be loaded, **When** the card renders, **Then** the block says the photos could not be loaded and offers a retry, and the rest of the card works normally.
5. **Given** one photo image fails while the others load, **When** the card renders, **Then** the failed tile shows the placeholder pattern with its label, and the other photos show normally.

---

### User Story 6 - Add a photo of the drop-off point (Priority: P3)

The dispatcher taps "Photo of the drop-off point" on a card to attach a photo of the spot where the
parcel should be left.

**Why this priority**: The design shows only the entry point. The flow behind it is not designed, so this release shows the entry and tells the user the feature is coming soon (clarified 2026-12-21).

**Independent Test**: Tap the entry on a card and check that the "coming soon" message appears and nothing else changes.

**Acceptance Scenarios**:

1. **Given** a card, **When** it renders, **Then** the "Photo of the drop-off point" entry is shown as its own row with a dashed border, a camera icon on the left, the label, and a chevron on the right.
2. **Given** a card, **When** the user taps the entry, **Then** a short message says that adding a drop-off photo is coming soon, and nothing else changes.

---

### Edge Cases

- **Long stop name**: the name is cut with "…" at the card width; the package count is never cut or pushed out of the line.
- **Long address**: the address is cut with "…" on one line.
- **Typing past the limit**: input stops at 200 characters; extra typed characters are ignored.
- **Pasting past the limit**: pasted text is cut so the field holds at most 200 characters, and the counter reads "200/200".
- **Characters such as emoji**: the counter and the limit use the same measure as the receiving service, so the number on screen always matches the limit check. Some emoji count as 2, and an emoji is never cut in half.
- **Multi-line instructions**: line breaks are allowed and count as characters; the field grows up to the card's space and then scrolls inside itself.
- **Only spaces**: a field holding only spaces or line breaks counts as having no instructions (User Story 2, scenario 5). The text itself is kept as typed until the user changes it.
- **One selected stop**: the feed has one card, the indicator shows one highlighted mark, and no neighbouring cards are visible.
- **Many selected stops**: the indicator shows one mark per stop; if the marks do not fit the indicator's height, they shrink so that all still fit and the active mark stays distinguishable.
- **Keyboard open**: the active card's field stays above the keyboard; the user can still scroll the feed; tapping outside the field closes the keyboard.
- **Swipe while typing**: starting a swipe closes the keyboard first; the text already typed is kept.
- **Vertical scroll vs. swipe**: a mostly vertical drag scrolls the feed and never starts a removal; a mostly horizontal drag to the right starts a removal; a drag to the left does nothing.
- **Removing the active card after a Finish attempt**: the warning state of the remaining cards is kept.
- **Back to Stops and returning**: instructions typed for stops that are still selected are kept for the rest of the session; stops that were deselected on Stops lose their instructions; newly selected stops arrive with empty fields.
- **App sent to the background**: on return, the typed instructions are still there.
- **Hand-over fails** (for example, no connection): if the route was not created, the user stays with all instructions intact and can retry (FR-040b). If the create request got no usable answer, the route may exist on the server: the message says so, and a retry may leave that route behind as an unnotified draft. If the route was created but some stops were not notified, only those stops are retried, with no duplicate route or duplicate notification (FR-040c).
- **Back during hand-over**: going back is not possible while Finish is in progress, nor while a created route still has stops the driver was not notified about (FR-041). If the service no longer knows the route, the next Finish creates it again and Back becomes possible once the content is no longer locked.

## Requirements *(mandatory)*

### Functional Requirements

**Screen structure and feed**

- **FR-001**: The screen MUST show a vertical feed with one card per stop received from the Stops screen, in the order they were received.
- **FR-002**: The user MUST move between cards by scrolling up and down. When scrolling ends, the feed MUST settle so that one card is the active card in the centre area.
- **FR-003**: Neighbouring cards MUST be partly visible above and below the active card and MUST look de-emphasised (smaller, blurred and faded) as in the design.
- **FR-004**: A vertical position indicator MUST be shown on the left, centred vertically, with one mark per stop. The active stop's mark MUST be an elongated mark in the accent colour; the other marks MUST be small neutral dots.
- **FR-005**: The indicator MUST update as soon as a different card becomes active.
- **FR-006**: The Finish instructions button MUST be pinned to the bottom of the screen, in the primary accent colour, and MUST NOT move with the feed.
- **FR-007**: The screen MUST follow the approved design for layout, typography, colours, spacing and states (design states 5, 6 and 7).

**Card header**

- **FR-008**: Each card MUST show the stop name and the package count on one line. The count MUST use the format "{n}×" (for example "12×") and MUST be the saved count from the Stops screen.
- **FR-009**: A stop name that does not fit MUST be cut with "…"; the package count MUST stay fully visible.
- **FR-010**: The stop address MUST be shown on its own line under the name, in the accent colour and smaller text as in the design.

**Photos from the last delivery**

- **FR-011**: Each card MUST show a block titled "Photos from the last delivery".
- **FR-012**: The block MUST show the stop's photos from the last delivery side by side in one row. Each photo MUST show its label (Entrance, Parking, Back door) when the photo has one.
- **FR-013**: When a stop has more photos than fit in the row, the row MUST scroll horizontally.
- **FR-014**: The block MUST have distinct loading, empty ("No photos from the last delivery") and error (message plus retry) states, as described in User Story 5. A failure in this block MUST NOT block the rest of the card.

**Special instructions field**

- **FR-015**: Each card MUST have an editable multi-line field for special instructions to the driver, with the placeholder "Special instructions for the driver…" when empty.
- **FR-016**: The field MUST accept at most 200 characters. Typing or pasting beyond the limit MUST be prevented (pasted text is cut at the limit). Characters are counted the way the receiving service counts them (research R2), so some emoji count as 2; the same count is used for the limit and the counter.
- **FR-017**: A counter in the format "{count}/200" MUST be shown under the field and MUST update on every change. An empty field MUST show "0/200".
- **FR-018**: A Clear all link MUST be shown to the right of the counter.
- **FR-019**: When the field has text, Clear all MUST look active; tapping it MUST empty the field, show the placeholder again and reset the counter to "0/200".
- **FR-020**: When the field is empty, Clear all MUST look inactive and tapping it MUST do nothing.
- **FR-021**: A stop "has instructions" only when its text contains at least one character that is not a space or line break.

**Automatic saving**

- **FR-022**: Changes to instructions MUST be kept automatically as the user types. There MUST be no Save button on a card.
- **FR-023**: Typed instructions MUST be kept when the user moves between cards, opens or closes the keyboard, or sends the app to the background and returns.
- **FR-024**: Typed instructions MUST be kept for stops that stay selected when the user goes back to the Stops screen and returns (Edge Cases).
- **FR-025**: Each card MUST show the caption "Instructions save automatically and go to the driver when you finish" under the drop-off photo entry.

**Removing a stop**

- **FR-026**: Swiping a card to the right MUST move the card with the finger and reveal a dark area behind it with the label "Remove from route".
- **FR-027**: Releasing before the removal point MUST return the card to its place with no change. Continuing past the removal point MUST remove the stop from the route at once. No confirmation and no undo are shown, matching the design.
- **FR-028**: After a removal, the feed, the indicator and the set of stops handed over on Finish MUST no longer include the stop. The stop MUST also be deselected on the Stops screen.
- **FR-029**: Removing the last remaining stop MUST return the user to the Stops screen with no stops selected.
- **FR-030**: The removal MUST also be available as an accessibility action on each card, labelled "Remove from route".

**Photo of the drop-off point**

- **FR-031**: Each card MUST show the "Photo of the drop-off point" entry (dashed border, camera icon, label, chevron). In this release, tapping it MUST show a short, non-blocking message that adding a drop-off photo is coming soon, and MUST change nothing else. The capture, preview, replace and delete flow is out of scope until it is designed and there is a way to deliver the photo to the driver.

**Finish instructions and the required-instructions rule**

- **FR-032**: Pressing Finish instructions MUST check every stop still in the route for instructions (FR-021).
- **FR-033**: If at least one stop has no instructions, the step MUST NOT finish and nothing MUST be handed over.
- **FR-034**: In that case, every stop without instructions MUST show its field with the warning border and the message "Add instructions for this stop before finishing", with the warning icon, under the field.
- **FR-035**: In that case, the feed MUST scroll so that the first stop without instructions (in feed order) becomes the active card.
- **FR-036**: A card's warning MUST disappear as soon as that stop has instructions, and MUST NOT appear on any card before the first Finish attempt.
- **FR-037**: Pressing Finish instructions while a previous Finish is in progress MUST NOT start a second one.
- **FR-038**: When the keyboard is open, the active field, its warning (if any) and its counter MUST stay visible above the keyboard. The Finish instructions button stays pinned to the bottom of the screen and is covered by the keyboard, as in design state 6.
- **FR-039**: When every stop has instructions, pressing Finish instructions MUST hand over, for every stop in the route, its identifier, its saved package count and its instructions text.
- **FR-040**: Handing over MUST create the route from the stops, package counts and instructions, and then notify the driver about every stop in the route. While this is in progress, the Finish instructions button MUST show a busy state and the user MUST NOT be able to edit or remove stops.
- **FR-040a**: When the route is created and the driver is notified about every stop, the user MUST see a short success confirmation and MUST be returned to the Stops screen with no stops selected, ready to build a new route. The instructions of the finished route MUST be cleared.
- **FR-040b**: If the route cannot be created, the user MUST stay on the screen with all instructions intact, see a clear error message, and be able to try again. When the outcome is unknown (no answer in time, a server error or an unreadable answer), the message MUST say that the route may already have been created without notifying the driver. The service cannot be asked, and creating a route is not idempotent, so trying again may leave the earlier route on the server as a draft nobody was notified about (ADR 0003). A connection that could not be opened, or a rejected request, is reported as "not created".
- **FR-040c**: If the route is created but the driver cannot be notified about one or more stops, the user MUST stay on the screen, see which stops the driver was not notified about, and be able to retry only those stops. Trying again MUST NOT create a second route or notify the driver twice about a stop that was already notified. After all stops are notified, FR-040a applies.

**Navigation**

- **FR-041**: Going back from this screen (system back or gesture) MUST return to the Stops screen with the selection and package counts intact, minus any stops removed here. Exceptions: going back MUST NOT be possible while Finish is in progress, or while a route has been created but the driver has not yet been notified about every stop (FR-040c), so a half-sent route is never left behind unnoticed.

**Accessibility**

- **FR-042**: The instructions field MUST be announced with its purpose and its current count; the warning message MUST be announced when it appears; each photo MUST have its label as its description; the indicator MUST announce the position as "Stop {i} of {n}".

### Key Entities *(include if feature involves data)*

- **Route stop**: a stop chosen on the Stops screen. Identifier, name, address, saved package count. Order in the feed equals the order received.
- **Stop instructions**: the free text for the driver for one route stop. 0–200 characters, counted as in FR-016. Counts as present only when it contains a non-space character. Kept for the session while the stop stays in the route.
- **Last-delivery photo**: a photo taken at the stop during the previous delivery. Image and an optional label (Entrance, Parking, Back door). Read-only on this screen.
- **Drop-off photo**: a photo of the point where the parcel should be left, attached to one route stop. Not captured in this release (FR-031).
- **Route**: the result of a successful Finish. The stops in order, each with package count and instructions, plus whether the driver has been notified about each stop.
- **Finish attempt state**: whether the user has already pressed Finish instructions on this visit. Controls whether warnings are shown.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A dispatcher can write instructions for a 5-stop route and finish in under 3 minutes, without looking for a Save action.
- **SC-002**: In 100% of test cases, a Finish attempt with at least one stop without instructions hands over nothing and warns on exactly the stops without instructions.
- **SC-003**: In 100% of test cases, the data handed over on Finish matches what is on screen: the same stops in the same order, with the same package counts and instructions text.
- **SC-004**: No typed instructions are lost when moving between cards, opening or closing the keyboard, going to the background, or going back to Stops and returning (for stops still selected), in 100% of test cases.
- **SC-005**: The counter always equals the length used for the limit (FR-016) and never exceeds 200, including after a paste.
- **SC-006**: In usability checks, at least 9 out of 10 dispatchers can tell which stop they are on and how many stops are left by looking at the screen, and can remove a stop by swipe on the first or second try.
- **SC-007**: The screen matches design states 5, 6 and 7 on visual review, with no unapproved differences.
- **SC-008**: A partial swipe that is released before the removal point never removes a stop.
- **SC-009**: After a successful Finish, the driver has been notified about every stop of the route exactly once, in 100% of test cases, including cases where a retry was needed. Exception: if the service loses a route mid-way (`404 route_not_found`), the route is created again and every stop is notified on the new route, including stops notified on the lost one. The lost route no longer exists for the driver (ADR 0003).

## Assumptions

- **Scope**: this spec covers the Instructions screen only. Backend, API and server logic are out of scope per the description; how Finish creates the route and notifies the driver is left to planning.
- **Entry**: the screen is reached from the Stops screen (Continue or the Instructions tab), which passes the selected stops with their saved package counts (Feature 001, FR-037). The order of the cards is the order in which the stops are passed.
- **No header or tabs**: the design for Screen 2 shows only the feed, the indicator and the Finish button, so no header or Stops/Instructions tabs are shown on this screen. Going back uses the system back action.
- **Instructions start empty**: the filled text in design state 5 is example content. Previous instructions for a stop are not loaded.
- **Warnings appear only after a Finish attempt**: design state 6 shows the warning while the field is empty and focused, which is read as the state after a failed Finish.
- **Removal is immediate**: there is no confirmation or undo, as the design shows none and the description notes it. The removal point is a design-tuned distance (roughly the width of the revealed "Remove from route" area); the exact value is left to planning.
- **Removal syncs back**: a stop removed here is also deselected on Stops, so the two screens never disagree about which stops are in the route.
- **"Saved automatically" means kept on the device for this session**: nothing is sent to the driver until Finish succeeds, as the caption says.
- **Last-delivery photos are view-only**: opening a photo full screen is not designed and not in scope.
- **Empty and error states for photos** are not designed; they are built from the design's existing tokens and documented as a design decision per the constitution.
- **Indicator with many stops**: the design shows 4 marks. For longer routes the marks shrink to fit, as described in Edge Cases.
- **Success confirmation**: not designed; built from the design's existing tokens and documented as a design decision per the constitution. The same applies to the "coming soon" message for the drop-off photo and the partial-notification error.
