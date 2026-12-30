# Strasburg Railroad train UI review

Impeccable native review · Roblox Studio · Operate mode · build 6182 and follow-up

The split cab gives a clear sightline through the front window. The driver can read motion below the track and reach the brake on the left. The brass instruments and firebox belong to No. 90. Keep those anchors. The biggest source of confusion was a second layer of instructions and controls appearing at the same time.

## Heuristic assessment before fixes

| Heuristic | Score out of 4 | Observation |
|---|---:|---|
| Visibility | 3 | Speed, pressure and brake state are visible. Selection feedback competed with the target. |
| Match to the task | 3 | The dial faces and moving levers use familiar rail controls. |
| Control and freedom | 3 | U folds the cab and C exits first person. Deselect remains available. |
| Consistency | 2 | The old cab kit and the shared HUD could both display instruments. |
| Error prevention | 2 | The spawn control looked available without a train. |
| Recognition | 3 | Compact keycaps explain most actions. The firing switch was ambiguous. |
| Efficiency | 3 | Hotkeys and direct manipulation cover seated and remote driving. |
| Minimalism | 2 | Duplicate instructions competed with the engine itself. |
| Error recovery | 2 | There was no clear preview delay state. |
| Help | 3 | Startup prompts guide solo driving and the cab guide explains shared controls. |

Total 26/40. This is a design judgment, separate from measured performance.

## Findings and fixes

| ID | Priority | Heuristic | Location | Finding | Change |
|---|---|---|---|---|---|
| F1 | P1 | 8 | Train Remote | Server and client both supplied the selection prompt | Removed the release message and idle panel. Show only the local gold outline and engine name on hover. |
| F2 | P1 | 4 | Standard cabs | A legacy speedometer and whistle could overlay the common cab | Use one cab on equipped driver seats. Keep legacy assets stored and gate any second whistle on a usable output. |
| F3 | P2 | 6 | Fireman | The mode selector gave two possible readings | Show the current mode in the heading and the destination on the button. |
| F4 | P2 | 5 | Spawn board | Spawn appeared available with no selection | Disable it until selection and explain how to begin in the preview area. |
| F5 | P2 | 9 | Spawn board | Empty and slow previews looked alike | Supply loading feedback and a retry message. |
| F6 | P2 | 1 | Engineer V2 | Throttle in neutral could appear unresponsive | Suggest E or Q on a power request with no direction. |
| F7 | P3 | 4 | Lead menu | The pilot name wrapped across three uneven lines | Use a two-line list name, preserving the full preview name. |

A first-time engineer needs a single next step before applying power. A lead moving between engines needs a clear transition from hover to shared control. A seated operator needs one signal panel and an unobstructed view. Small-screen legibility still needs a physical touch-device check. Network tests used one Studio client and simulated crew identities. Browser markup checks do not apply to Roblox GUI objects.

The owner selected hover-only feedback after reviewing the first iteration. Check [Studio evidence](ui-review.json) and the [cab guide](../../performance/engineer-90.html) for the recorded states.
