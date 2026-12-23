# Instructor guide • Operating the tower

Use this independent AI-built demonstration as a teaching aid. Preview [the answer key](../verification/AnswerKey.md) privately. Keep Instructor mode, automated Showcase and the key out of any unassisted student trial. Check local course rules before using AI material in assessed work.

## Observable objectives

| By the end, a learner can… | Ask them to show it |
|---|---|
| Distinguish entry into the kernel from approval of a protected operation, classify six service families and explain timer preemption. | Route a mixed stream of calls, observe a denial and predict which context a timer interrupt can restore. |
| Reconstruct a valid process trace from a PCB, queue and event record. | Explain why I/O completion can leave the CPU idle, pick the collector of an exit status and compare blocked threads. |
| Apply FCFS, non-preemptive SJF and Priority, then Round Robin, to a single CPU. | Draw one trace without hints, compute wait, response and turnaround, and explain a fairness trade-off. |
| Distinguish prevention, avoidance, detection and recovery. | Follow a graph cycle, test a tentative allocation, give a legal release sequence and justify the remaining stuck set. |
| Transfer a rule beyond the current scenario. | Change one input in a copy of the worksheet, predict the consequence and identify the model assumption responsible. |

## A compact classroom run

The time windows below are facilitation targets. They have no human timing data behind them. For the final playtest, administer the forms outside the play window and record actual duration.

| Minutes | Activity | Pause to ask |
|---|---|---|
| 0–2 | Select language, check legibility and show G, E and H. Start the Classroom route on a clean profile. | What is broken in the room? What would count as evidence of repair? |
| 2–6 | Boot 1–5. Let the learner route calls and handle a denial. | Which operation entered the kernel? Which operation checked permission? |
| 6–11 | Life 1–5. Inspect a PCB before switching. Compare the clone chambers. | Which values survive the switch? When can T2 still run? |
| 11–17 | Rail 1–4. Predict the first departure before each click. Keep q=4 in the lecture Round Robin case. | How do wait and response differ for the long job? |
| 17–25 | Vault 1, 4, 5, 6 and 7. Trace a wait-for edge, let the player propose a safe order and compare the two uses of Work. | Would an unsafe trial prove these holders are deadlocked right now? |
| 25–28 | Observe the restored floor, choose an ending and debrief. | Which decision changed the physical room? Which operating-system rule made the repair possible? |

**For complete coverage**, add the nine remaining missions through Training or use the full story. They are Identity reconstruction, Night freight, Fair access, Mixed arrivals, Quantum lab, Emergency rescue, Break the conditions, Instance chamber and The Nexus Protocol. The Classroom route by itself omits explicit prevention, the multi-instance graph and several extensions.

## Running a discussion

- Ask for a prediction before offering a hint. Record the original prediction separately from any corrected answer. For mixed-language groups, keep PID, PC, quantum and Work visible in either language.
- A student may say “the CPU switched when the interrupt fired”. Ask which PID ran before and after the device event, then compare the timer. A mode change can preserve the current process.
- For a reported “best scheduler”, ask which objective was optimized. In Night freight and Fair access, the longest first response improves while mean wait rises.
- The vault presents a misleading claim about cycles. Close the loop explicitly by having the learner identify the second instance and the process that releases it. A wait-for cycle in the single-instance ring and a cycle in a multiple-instance resource graph require different reasoning.
- Grade a proposed safety order by checking each vector and resulting Work. Any valid witness counts. Validate a deadlocked set only after exhausting the possible finishes. A disconnected waiter holding nothing is omitted from the holder set in this teaching model.
- The narrative uses copies of people to motivate process identity. The scheduler and resource manager operate on synthetic PIDs and vectors. The story makes no scientific claim about copying consciousness.

## Board or paper exercise

Give each pair a blank copy of the following. One learner dispatches or grants. The other verifies the invariant. Switch roles at the next checkpoint. Use individual unassisted attempts instead for a controlled evaluation.

| Case and policy | State before | Proposed action | Rule permitting or rejecting it | Predicted state | Observed state | Reason for any difference |
|---|---|---|---|---|---|---|
| | | | | | | |
| | | | | | | |
| | | | | | | |

| PID | Arrival | Burst | First execution | Completion | Wait | Turnaround | Response |
|---|---|---|---|---|---|---|---|
| | | | | | | | |
| | | | | | | | |
| | | | | | | | |

Record the Gantt boundaries, idle periods, charged switches, elapsed ticks, busy ticks and completions separately. Divide busy ticks by elapsed time for utilization. Divide completed jobs by elapsed time for throughput.

| PID | Work before | Held allocation | Need or current Request | All components fit? | Work after simulated finish |
|---|---|---|---|---|---|
| | | | | | |
| | | | | | |
| | | | | | |

Mark which demand definition you used. If no remaining row fits, record the exact process set and explain what the result means under that definition.

## Demonstrating live in five minutes

1. **0:00–0:40** · Start an interactive boot case. Ask the audience whether a call can be valid yet denied. Show the permission check.
2. **0:40–1:25** · Open Clone chambers. Trigger A’s read, then try T2. Repeat in B before completing its read.
3. **1:25–2:30** · Run Round Robin at q=4. Compare FCFS using Tab. Point to first response, then to completion. Use the saved Gantt sheet if projection fails.
4. **2:30–3:45** · Open Instance chamber. Draw the apparently fatal loop, then show how an independent holder lets execution continue. Contrast the jammed rack in Recovery bay.
5. **3:45–4:30** · Show the physical consequence in a prepared local story checkpoint or explain the change using a captured gameplay frame. Avoid overwriting a participant's save.
6. **4:30–5:00** · Show the metric audit and identify the evidence still missing. If switching to Showcase to save time, announce the automated playback and keep its performance out of assessment data.

[Map and verification status](Map.md) · [Playtest protocol](Playtest.md) · [Project and presentation structure](Portfolio.md)
