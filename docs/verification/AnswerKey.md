# The Silent Room • Instructor answer key

**Contains solutions.** For an unspoiled run, start with the [player rules](../academic/Rules.md). This AI-generated technical reference demonstrates the included simulation. Keep it separate from student assessment and authorship.

Numbering below follows the on-screen mission order, starting at 1 in each world. Source arrays start at 0. Trains and the first robot puzzle use P1 as the first label. Matrix puzzles and the combined challenge use P0. A label identifies a process within one scenario.

## 1 · Boot & Serve

| Mission | One successful route | What to look for |
|---|---|---|
| Cold start | Firmware → hardware initialization → bootloader → kernel → system init → services → user session | The kernel loads before ordinary applications can request OS services. |
| Call router | fork → process control, open → file management, clock_gettime → information maintenance, read of the log → file management, access → protection, ioctl for the fan → device management, sendmsg → communication, exit → process control | Classify the specific requested service. The same API can serve other kinds of objects. The board models logical services, including a time query that some real systems can serve in user space. |
| Kernel gate | PID 17 calls → check → reject → return. PID 22 calls → check → run driver → return. | One denial. The fan starts only on the permitted call. Executing in kernel mode cannot replace authorization. |
| Interrupt emergency | Save → device handler → acknowledge → restore. Allow three user ticks. Save → timer handler → acknowledge → dispatch → restore. | PID 17 leaves PC 304 and register 13. PID 31 resumes with PC 91 and register 5. The handler preserves context on entry, and the timer returns scheduling control to the OS. |
| Restore life support | Device management → check → run driver → return. One user tick. Save → device handler → acknowledge → restore. Two more user ticks. Save → timer handler → acknowledge → dispatch → restore. Route sendmsg to communication. | The device interrupt reports completion. User execution consumes the three-tick budget. The timer does not grant a fresh slice at the device interrupt. |

Here the return address is latched by hardware. A software prologue saves registers. The simulated controller acknowledges after servicing its interrupt, with no nesting. Architectures differ in save and acknowledge order.

## 2 · Process Life

| Mission | One successful route | Validation |
|---|---|---|
| The assembly line | Admit → dispatch → disk read → I/O complete → dispatch → interrupt → dispatch → exit | New → Ready → Running → Waiting → Ready → Running → Ready → Running → Terminated. The dispatcher alone enters Running. |
| Broken checkpoint | Fork → interrupt parent → dispatch child → interrupt child → repair B → dispatch parent | PID 317 restores PC 142, R0 7 and R1 318. PID 318 has its own execution state. Two PID changes cost four ticks. |
| Ghost in the ledger | Select 317 to call waitpid(318) | The child's status is collected. The terminated child cannot be dispatched. The case assumes no reparenting. |
| Clone chambers | A read → A complete → A run T2. B read → B run T2 → B complete. | Both chambers share code and data within their process. Each thread has its own PC, registers and stack. B alone can advance T2 while T1 waits here. |
| The relay | Send, send, receive, send, receive, send, receive, receive | Two slots. FIFO delivery gives LI, NA, 03, 17. An empty receive or full send makes no progress. |
| Identity reconstruction | Dispatch 318, post, exit. Dispatch 319, post, exit. Dispatch 317, collect twice, join. | The parent consumes both messages with PC advancing to 144 and R0 remaining 7. It reaps both children. Fragment ownership recovers LINA. |

The process board charges two ticks for changes between PIDs. Initial dispatch is free. Interrupting and redispatching the same PID costs zero in this simplified accounting. Training scenarios begin with their own fixtures.

## 3 · Scheduler Challenge

[Scheduling.xlsx](Scheduling.xlsx) contains nine winning runs and 33 comparison runs. **Results** shows aggregate metrics. **Gantt** expands every execution, idle and paid-switch tick. **Processes** lists arrivals, bursts, priorities, dependencies, deadlines, first starts, completions, waits, turnaround, response and slack. **Engine** stores the game observations. Read the same run ID across sheets. A match checks simulation arithmetic, including for runs that miss the mission target.

Use a single CPU and integer ticks. All intervals are half-open. Each entry below gives the owner and the **end** of that interval. Start at zero. Thus “P1·24 P2·27” means P1 on [0,24) followed by P2 on [24,27). Repeated slices with the same owner have been merged for readability. I denotes idle, CS denotes a paid context switch.

| Run | Rule | Execution and end times | Mean wait | Mean turnaround | Mean response | Switches |
|---|---|---|---:|---:|---:|---:|
| R01 Convoy | FCFS | P1·24 P2·27 P3·30 | 17 | 27 | 17 | 2 |
| R02 Short lines | SJF | P4·3 P1·9 P3·16 P2·24 | 7 | 13 | 7 | 3 |
| R03 Services | Priority | P2·1 P5·6 P1·16 P3·18 P4·19 | 8.2 | 12 | 8.2 | 4 |
| R04 Time slices | RR, q=4 | P1·4 P2·7 P3·10 P1·30 | 17/3 | 47/3 | 11/3 | 3 |
| R05 Night freight | Priority | P2·3 P3·6 P4·9 P5·12 P1·16 | 3 | 6.2 | 3 | 4 |
| R06 Fair access | Aging | P2·3 P3·6 P1·10 P4·13 P5·16 | 3.4 | 6.6 | 3.4 | 4 |
| R07 Mixed arrivals | SJF | I·2 P1·6 P3·7 P2·9 I·11 P4·14 | 1.25 | 3.75 | 1.25 | 2 |
| R08 Quantum lab | RR, q=4 | P1·4 CS·5 P2·9 CS·10 P3·12 CS·13 P1·18 | 8 | 13 | 5 | 3 |
| R09 Emergency rescue | Earliest eligible deadline | P2·2 P1·5 P3·7 P4·9 | 3.25 | 5.5 | 3.25 | 3 |

### Reading the results

- PIDs break ties among otherwise identical arrivals. The queue honors eligibility order, then original arrival and PID. SJF and Priority are non-preemptive. Lower priority numbers go first. A new arrival at a Round Robin boundary enters before the just-expired process.
- For each process, turnaround = completion − arrival, wait = turnaround − CPU burst, response = first execution − arrival. In the rescue this wait convention **includes dependency delay**. It is total non-CPU time since arrival. A strict ready-queue metric would subtract time blocked on prerequisites.
- CPU use = total burst / elapsed. Throughput = completions / elapsed. The clock starts at zero, including initial idle. A change of active PID counts as one switch, even at zero cost. Dispatch after idle and consecutive slices of the same PID do not count. Only Quantum Lab costs one tick per switch.
- In R04, P1 executes five more slices after t=10. P1 waits 6 ticks, P2 waits 4 and P3 waits 7. The waits total 17. Their first responses total 11.
- R05 is a finite illustration of **starvation risk**. Under sustained higher-priority arrivals P1 could wait indefinitely. In R06, effective rank is max(1, base rank − floor(ready wait / 2)). At t=6, P1 ties the highest rank and wins by ready order. Its response drops from 12 to 6, while average wait increases from 3 to 3.4.
- R07 has 10 busy ticks in 14 elapsed ticks, about 71.43% useful CPU time. The idle interval breaks the switch chain.
- R08 requires at most four switches and a maximum individual response of ten ticks. The opening q=2 yields five changes. Of integer quanta 1–24, only q=4 satisfies both constraints. Compare the following saved runs.

| Run | q | Paid switches | Worst response | Useful CPU time | Goal |
|---|---:|---:|---:|---:|---|
| R36 | 1 | 10 | 4 | 60% | Switch limit exceeded |
| R37 | 2 | 5 | 6 | 75% | Switch limit exceeded |
| R08 | 4 | 3 | 10 | 83.33% | Both bounds met |
| R38 | 10 | 2 | 15 | 88.24% | Response limit exceeded |

R09 has deadlines 5, 4, 7 and 9 in PID order. P3 arrives at t=1 and requires P1. P4 needs both P2 and P3. Start P1 first and the earliest P2 finish becomes 5, already too late. Rewind that departure. This is a non-preemptive exercise in deadlines and prerequisites. No general optimality claim follows.

R01–R04 match all times and means stated in Master Prompt §44, including its compressed RR tail. The other decks are demonstration workloads.

## 4 · Deadlock Escape

[Deadlock.xlsx](Deadlock.xlsx) uses the same input matrices as the simulation. Read each proof in displayed order. The row label gives the PID, which may differ from the row index. Compare vectors component by component. Total resources must equal Available plus all held allocations.

### 1. Robot interlock

Open the wait-for view. In act one, P1 owns A and waits for B. P2 owns B and waits for A. Select **P1 → P2 → P1 → P1**. The first command rolls P1 back to a pre-lock checkpoint. P2 then takes A, commits and releases both. P1 can retry. In act two choose **P2 → P1 → P3 → P3**. C starts free. Giving it to P3 first closes a new three-way cycle. A single-instance, exclusive, non-preemptible wait-for cycle suffices to identify deadlock in this model.

### 2. Break the conditions

| Station | Intervention | Condition broken | Trade-off |
|---|---|---|---|
| Render farm | Allow cache preemption | No preemption | Preserve reloadable state and pay to restore it. |
| Mirror archive | Share read access | Mutual exclusion among readers | A writer would still need coordination. |
| Cooling loop | Always take A before B | Circular wait | The global order restricts acquisition. |
| Pump | Acquire both units or neither | Hold and wait | Early reservation can waste capacity. |

### 3. Instance chamber

The rack contains two units of A and one B. P0 and P2 hold A, P1 holds B. In the resource-allocation graph a request points from a process to a type. An assignment points from an instance to a process. P0 and P1 participate in a cycle, yet P2 has no pending request. Finishing **P2 → P1 → P0** changes Work from (0,0) to (1,0), (1,1) and (2,1). A cycle alone cannot prove deadlock with multiple instances. See Detection rows 17–19.

### 4. Banker’s vault

Need = Max − Allocation. In PID order P0…P4 the Need vectors are (7,4,3), (1,2,2), (6,0,0), (0,1,1), (4,3,1). The total pool is (10,5,7). Initialize Work to (3,3,2). A process can finish if Need ≤ Work. It borrows its unmet claim and then returns everything, so the **net increase** in Work is its prior allocation.

One witness in Safety rows 7–11 is P1 → P3 → P0 → P2 → P4. Work after each finish is (5,3,2), (7,4,3), (7,5,3), (10,5,5), (10,5,7). Accept every legal sequence. The entire set of 16 orders can be generated by four prefix rules.

| First processes | Remaining processes in any order | Count |
|---|---|---:|
| P1, P3 | P0, P2, P4 | 6 |
| P3, P1 | P0, P2, P4 | 6 |
| P1, P4, P3 | P0, P2 | 2 |
| P3, P4, P1 | P0, P2 | 2 |

### 5. Request airlock

Start with the original ledger. Apply decisions **in sequence**. Check the declared Need, then Available. Only a tentative grant passing safety can change the live ledger.

| PID and request | Decision | Reason |
|---|---|---|
| P1 (1,0,2) | Grant | Trial leaves (2,3,0). P1 → P3 → P0 → P2 → P4 can finish. |
| P4 (3,3,0) | Wait | The claim allows it, but only two A units are free. |
| P0 (0,2,0) | Revert unsafe trial | Trial Work (2,1,0) permits no first finish under the remaining maxima. Restore (2,3,0). |
| P3 (1,0,0) | Reject invalid | P3 already owns its maximum of A. |

Unsafe means the system lacks a guarantee under the stated maximum claims. It may still make progress under actual demand. Use the Requests sheet to inspect the difference between a trial and a committed update. The supported fixtures have fixed witnesses. A changed input may require a new witness search.

### 6. Deadlock scan

Use current Requests, ignoring processes with no holdings for the stuck-holder test. Work starts at (0,0,0). P0 can finish and release (0,1,0). No remaining request fits. Mark **P1, P2, P3 and P4**, then run detection. The totals are (7,2,6). In a counterfactual case setting P2’s pending C request to zero, progress resumes. See Detection rows 7–11.

### 7. Recovery bay

The two-A rack now has P2 asking for B as well. All three holders are deadlocked. A recovery must release an actual holding without creating or destroying resources. Each row below starts fresh. After a suspension, a process must re-request its relinquished unit. The in-game charges are scenario assumptions.

| Intervention | Cost | One feasible subsequent completion order |
|---|---:|---|
| Preempt P0’s recoverable cache | 2 ticks | P1 → P0 → P2 |
| Restore P2’s checkpoint | 4 ticks | P1 → P0 → P2 |
| Terminate P0 | 9 ticks | P1 → P2 |
| Terminate P1 | 9 ticks | P0 → P2 |
| Terminate P2 | 9 ticks | P1 → P0 |

P2 alone has a checkpoint. P0 alone has a reclaimable allocation. Termination loses the victim’s uncommitted work. These costs and eligibility rules belong to the case.

### 8. The Nexus Protocol

Dispatch **P1** under SJF. P2 is waiting despite its shorter burst. Enter through a **system call**, move P1 to **Waiting** for its blocking read, then dispatch **P2** after a separate interrupt wakes it. **Grant** the safe P1 buffer request from the original Banker ledger. Now analyze the separate jammed channel rack. Mark **P0, P1 and P2**, run detection and restore **P2** from its checkpoint. The subsequent choice about Lina is an ethical story decision with no scored OS answer.

## Verification and limits

From the project root, use the standard Godot 4.7.2 command and Python 3.9 or later. The following examples use a POSIX shell. The output paths refer to a new temporary directory.

```sh
godot --headless --import
out="$(mktemp -d)"
godot --headless --script res://docs/verification/Keys.gd
godot --headless --script res://rail/Test.gd -- --out="$out/rail.json"
godot --headless --script res://vault/Verify.gd -- "$out/vault.json"
python3 docs/verification/verify.py "$out/rail.json" "$out/vault.json" --workbooks --witnesses "$out/paths.json"
```

- [Keys.gd](Keys.gd) replays explicit answers through all 28 mission models, explores all 16 safe orders and checks all 24 permitted quanta in Quantum Lab. This bypasses the UI.
- [verify.py](verify.py) independently simulates the CPU and enumerates resource finish permutations from explicit fixtures. It checks 42 schedules, 167 process results, 236 intervals, all four §44 traces, 16 safe orders, four request verdicts, three detection states and five repairs. Its optional workbook check reads the saved values of eight sheets, checks for missing or error formula results and compares the traces with the model exports. The checker does not invoke Excel or recalculate arbitrary edits.
- A useful spreadsheet exercise is to change Processes!D6 in a copy of Scheduling from 24 to 25. Results!K6 should turn to Check. Restore 24. In a copy of Deadlock, change Requests!B6 from 1 to 2 and inspect M6, then restore 1. These changes test whether discrepancies are surfaced.
- The separate official PBL guide was unavailable. Resource examples adapt standard teaching fixtures and custom graph and recovery cases. Equivalence to Appendix E remains **unverified**. See the [requirements and provenance register](../academic/README.md).
