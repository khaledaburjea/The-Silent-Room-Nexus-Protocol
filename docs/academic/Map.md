# Concept–mechanic map and traceability

The rows below follow the four academic milestones named in Master Prompt §§4 and 43. The first number of each ID identifies the milestone. The second is the visible mission number within its chapter. Source indexes are one lower. **Pass** denotes a tested model behavior. It does not establish classroom effectiveness, completion by a person or acceptance by an assessor.

## M1 · Boot & Serve • chapters 1–2

Implementation in [BootMachine.gd](../../boot/BootMachine.gd) and [Board.gd](../../boot/Board.gd). The player takes the role of the OS between an application and a simulated device.

| ID and concept | Player action | Why the representation works | Check |
|---|---|---|---|
| 1.1 Startup and dependencies | Energize seven modules in dependency order. | Resident startup code initializes hardware and brings up a loader. The kernel and system initialization supply the services used by the session. This is one simplified boot chain. | B, K pass |
| 1.2 Six service categories | Route spawn and exit, file operations, device control, time query, message delivery and permission check to service gates. | Process control, file management, device management, information maintenance, communication and protection classify the **purpose** of the pictured requests. Incorrect routing leaves the outstanding request intact. | B, K pass |
| 1.3 Dual modes and authorization | Attempt a direct write, enter through a call, inspect caller permissions and return a denial or run a driver. | A trap transfers control to privileged code. Policy can still deny the operation. The caller returns to user mode. | B, K pass |
| 1.4 Interrupts and timer | Save the interrupted context, service the signaled vector, acknowledge, then resume or dispatch. | A device event permits a return to the same context. Exhausting a user budget gives the scheduler an opportunity to change the owner. The mapping illustrates one controller and dispatch policy. | B, K pass |
| 1.5 Service restoration | Drive the authorized fan, handle its completion and yield at the timer before sending status. | A protected service combines a synchronous request, asynchronous device completion and time sharing. The scene reward represents restored hardware service. | B, K pass |

## M2 · Process Life • chapters 3–4

Implementation in [Plant.gd](../../life/Plant.gd) and [Board.gd](../../life/Board.gd). One robot represents a process. The relay mailbox carries copied messages between distinct address spaces.

| ID and concept | Player action | Why the representation works | Check |
|---|---|---|---|
| 2.1 Five-state model | Admit, dispatch, request disk I/O, complete I/O, interrupt and exit. Inspect queues. | New enters Ready on admission. A dispatch consumes a ready entry. Running can block, be preempted or terminate. Completion moves Waiting to Ready. Only one task owns this CPU. | L, K pass |
| 2.2 PCB and fork | Inspect PID, state, PC, registers, priority, memory reference, I/O, parent and thread fields. Create a child and recover the parent from a saved bank. | Child execution diverges from copied state. Fork returns the child's PID to the parent and zero to the child. Separate state is saved and restored. The explicit PID-change charge models switch overhead. | L, K pass |
| 2.3 Termination and wait | Select the parent that can collect PID 318’s exit status. | A terminated child retains a record while its executing resources are released. A parent wait consumes that status. This case omits reparenting. | L, K pass |
| 2.4 Threads and blocking | Repeat a blocking read and a second-thread task in many-to-one and one-to-one chambers. | Threads within a process share code and mutable data with separate PC, register and stack state. Blocking the sole underlying kernel thread can stall all user threads. A distinct runnable kernel thread can still progress with available CPU capacity. | L, K pass |
| 2.5 IPC and backpressure | Send and receive fragments through two FIFO slots. | A full nonblocking send or empty receive fails without changing order. Receiving makes capacity available to the producer. | L, K pass |
| 2.6 Identity reconstruction | Schedule child senders, transfer tagged fragments, exit, restore the parent and collect both statuses. | Fragment ownership, preserved execution state and parent–child relations determine successful assembly. “Identity” is the fictional message payload. | L, K pass |

## M3 · Scheduler Challenge • chapter 5

Implementation in [Timetable.gd](../../rail/Timetable.gd) and [Board.gd](../../rail/Board.gd). The sole execution station is one CPU. Each train has a PID, arrival, burst, priority, remaining demand and completion data. Workbook IDs refer to [Scheduling.xlsx](../verification/Scheduling.xlsx).

| ID and concept | Player action | Why the representation works | Check |
|---|---|---|---|
| 3.1 FCFS | Send the oldest eligible train first. | A long first burst makes short jobs wait behind it, illustrating a convoy. | R, V pass R01 |
| 3.2 SJF | Select the shortest **eligible** burst. | Non-preemptive service runs to completion. The model supplies known bursts as a teaching assumption. | R, V pass R02 |
| 3.3 Priority | Dispatch the lowest numbered ready priority. | Rank 1 is highest. Ready order breaks equal ranks. | R, V pass R03 |
| 3.4 Round Robin | Run a bounded slice and return unfinished trains to the queue. | The CPU executes min(remaining, q). Arrivals enter before the just-expired job. Finished jobs leave. | R, V pass R04 |
| 3.5 Starvation risk | Continue receiving high-ranked trains ahead of P1. | A stream of arrivals can keep a lower-ranked process waiting. This finite sample shows postponement for 12 ticks. | R, V pass R05 |
| 3.6 Aging | Retry the same workload with increasing seniority. | A ready job gains one priority level per two full ticks, capped at rank 1. P1 starts at tick 6. | R, V pass R06 |
| 3.7 Arrival and idle time | Dispatch among arrived trains, including intervals with no ready work. | The clock can advance with no execution. Gantt and utilization account for the gap. | R, V pass R07 |
| 3.8 Quantum overhead | Compare the effect of q and a charged switch on worst response and elapsed time. | Frequent transfers between active owners consume time. Consecutive slices of one PID incur no transfer charge here. | R, K, V pass R08, R36–38 |
| 3.9 Deadlines and dependencies | Read the manifest, follow prerequisites and complete emergency services by their deadlines. | Release occurs after arrival and all prerequisites. Dispatch remains non-preemptive. This extends the baseline policies. | R, V pass R09 |
| All 9 · metrics | Compare the current trace and alternatives, rewind a departure, then recompute. | First start and completion produce response, turnaround and wait. The trace gives switch count, elapsed time, throughput and useful CPU utilization. Rewind is an experiment on copied simulator state. | R, V pass R01–42 |

## M4 · Deadlock Escape • chapter 8

Implementation in [Allocation.gd](../../net/Allocation.gd), [Kernel.gd](../../net/Kernel.gd), [Resources.gd](../../vault/Resources.gd), [Chamber.gd](../../vault/Chamber.gd) and [Board.gd](../../vault/Board.gd). The first exercise grants a second lock and releases both in one atomic step. Matrix exercises track units separately. The [Deadlock workbook](../verification/Deadlock.xlsx) uses the same matrices.

| ID and concept | Player action | Why the representation works | Check |
|---|---|---|---|
| 4.1 Single-instance deadlock | Follow process-to-owner wait edges. Roll back a cycle member, then avoid a new cycle. | Under exclusive single-instance locks with no spontaneous release, a circular wait leaves every member blocked. A pre-lock checkpoint allows one specific intervention. | N, K pass |
| 4.2 Four conditions and prevention | Enable sharing, all-at-once acquisition, eligible preemption or global lock order on the appropriate station. | The interventions individually remove mutual exclusion for readers, hold and wait, no preemption or circular wait. Each trades flexibility, capacity or restoration work. | K pass |
| 4.3 Multi-instance resource-allocation graph | Distinguish unit-to-process assignments from process-to-type requests and simulate a release. | A second instance can be released outside a cycle. The current request test finds the resulting completion path. | D, V, K pass |
| 4.4 Avoidance and safety | Compare Need = Max − Allocation with Work, simulate finishes and free held units. | The safety algorithm checks whether every maximum claim can be met in some order. The process returns its held units after completion. Sixteen witnesses are accepted. | D, V, K pass |
| 4.5 Resource requests | Reject excess claims, wait for scarce units or run a tentative allocation and safety proof. | Both bounds are checked before the trial. Only a safe grant commits. Rejection leaves resources unchanged. | D, V, K pass |
| 4.6 Multi-instance detection | Exhaust finishes under current requests and mark remaining holders. | Detection uses the outstanding request matrix. It answers a different question from safety based on future maximum claims. | D, V, K pass |
| 4.7 Recovery | Choose a legal cache preemption, checkpoint restoration or termination. | Only specified resources can be reclaimed. Suspended work must reacquire them. Termination sacrifices progress. Every successful option maintains total units. | D, V, K pass |
| 4.8 Integrated protocol | Apply SJF eligibility, kernel entry, I/O waiting and wake-up, safety, detection and rollback. | Each step constrains the next. The buffer bank and failed channel rack are separate pools. The decision about Lina follows the simulated repair. | K pass |

## Evidence and scope

Run the following from the imported project root using Godot 4.7.2 Standard.

| ID | Executed test | Observed result |
|---|---|---|
| B | `godot --headless --script res://boot/tests/BootTest.gd` | 405 assertions passed |
| L | `godot --headless --script res://life/tests/PlantTest.gd` | 1,864 assertions, zero errors |
| R | `godot --headless --script res://rail/Test.gd` | 42 policy/workload runs, zero errors |
| N | `godot --headless --script res://net/tests/AllocationTest.gd` | 25 reachable positions, 67 transitions, zero errors |
| D | `godot --headless --script res://vault/Verify.gd` | 16 safe orders and five valid repairs, zero errors |
| K | `godot --headless --script res://docs/verification/Keys.gd` | 28 explicit model routes, 344 checks, zero errors |
| V | [Independent verifier and workbook commands](../verification/AnswerKey.md#verification-and-limits) | 42 schedules, 167 process results, 236 intervals, four reproduced §44 examples, resource cases and eight workbook sheets passed |

The story, recovery of a saved game, language rendering, user input and exports have separate runtime checks in the [development status](../../DEVELOPMENT_STATUS.md). Selection and presentation controls, collecting optional echoes, rewinding and choosing an ending are narrative or experiment controls. They are outside the OS model. Progression never changes a real machine's scheduler, processes or permissions.

The separate guide, its rubric and its resource examples remain unverified. The [requirements register](README.md) marks which evidence is still required from people.
