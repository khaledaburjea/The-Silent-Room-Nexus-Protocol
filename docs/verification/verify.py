"""Independent checks for the Nexus demonstration. Requires Python 3.9+ only.

Run on the two Godot JSON reports as described in AnswerKey.md.
All assertions are explicit so that python -O still runs every check.
"""
import argparse
import itertools
import json
import math
import statistics
from copy import deepcopy
from pathlib import Path


def check(actual, expected, label):
    if isinstance(expected, float):
        if math.isclose(expected, actual, rel_tol=1e-9, abs_tol=1e-9):
            return
    elif actual == expected:
        return
    raise ValueError(f"{label}: expected {expected}, received {actual}")


# Independent fixtures. Lecture times and means are from Master Prompt §44.
LECTURE = [
    ([(1, 24), (2, 27), (3, 30)], 17, 27),
    ([(4, 3), (1, 9), (3, 16), (2, 24)], 7, 13),
    ([(2, 1), (5, 6), (1, 16), (3, 18), (4, 19)], 8.2, 12),
    ([(1, 4), (2, 7), (3, 10), (1, 30)], 17 / 3, 47 / 3),
]
DECKS = [
    [(0, 24, 1), (0, 3, 1), (0, 3, 1)],
    [(0, 6, 1), (0, 8, 1), (0, 7, 1), (0, 3, 1)],
    [(0, 10, 3), (0, 1, 1), (0, 2, 4), (0, 1, 5), (0, 5, 2)],
    [(0, 24, 1), (0, 3, 1), (0, 3, 1)],
    [(0, 4, 4), (0, 3, 1), (2, 3, 1), (5, 3, 1), (8, 3, 1)],
    [(0, 4, 4), (0, 3, 1), (2, 3, 1), (5, 3, 1), (8, 3, 1)],
    [(2, 4, 3), (3, 2, 2), (5, 1, 1), (11, 3, 2)],
    [(0, 9, 3), (0, 4, 2), (0, 2, 1)],
    [(0, 3, 2), (0, 2, 1), (1, 2, 3), (0, 2, 4)],
]
DEFAULTS = "FCFS SJF Priority RR Priority Aging SJF RR EDF".split()
PREDECESSORS = [[], [], [0], [1, 2]]
DEADLINES = [5, 4, 7, 9]


def replay(game):
    """Advance the CPU one tick at a time. A ready ticket is ordered by
    eligibility time, new arrival before expired slice, arrival and then PID.
    """
    deck, policy, q = game["mission"], game["policy"], game["q"]
    label = f"{deck+1} {policy} q={q}"
    jobs = DECKS[deck]
    n = len(jobs)
    trace, timeline = [], []
    first, finish, tickets = [None]*n, [None]*n, [None]*n
    remaining = [job[1] for job in jobs]
    deps = PREDECESSORS if deck == 8 else [[] for _ in jobs]
    due = DEADLINES if deck == 8 else [-1]*n
    last, switches, cost = None, 0, int(deck == 7)

    def key(i):
        rank = jobs[i][2]
        aged = max(1, rank - (time - tickets[i][0]) // 2)
        return ({"EDF": due[i], "Aging": aged, "Priority": rank,
                 "SJF": jobs[i][1]}.get(policy, 0), *tickets[i], jobs[i][0], i)

    def segment(owner, length):
        trace.append(dict(pid=owner, start=len(timeline), end=len(timeline)+length))
        timeline.extend([owner]*length)

    while any(remaining):
        time = len(timeline)
        for i, (arrival, _, _) in enumerate(jobs):
            if not remaining[i] or tickets[i]:
                continue
            if all(finish[k] is not None for k in deps[i]):
                tickets[i] = max([arrival] + [finish[k] for k in deps[i]]), 0
        eligible = [i for i, ticket in enumerate(tickets) if ticket and ticket[0] <= time]
        if not eligible:
            segment("IDLE", min(t[0] for t in tickets if t) - time)
            last = None
            continue
        i = min(eligible, key=key)
        if last is not None and last != i:
            switches += 1
            if cost:
                segment("CS", cost)
        last = i
        if first[i] is None:
            first[i] = len(timeline)
        start = len(timeline)
        while remaining[i] and (policy != "RR" or len(timeline) - start < q):
            timeline.append(f"P{i+1}")
            remaining[i] -= 1
        trace.append(dict(pid=f"P{i+1}", start=start, end=len(timeline)))
        tickets[i] = (len(timeline), 1) if remaining[i] else None
        if not remaining[i]:
            finish[i] = len(timeline)

    result = []
    for i, (arrival, burst, priority) in enumerate(jobs):
        result.append(dict(pid=f"P{i+1}", arrival=arrival, burst=burst,
                           priority=priority, needs=deps[i], deadline=due[i],
                           first=first[i], completion=finish[i], remaining=0,
                           response=first[i]-arrival, turnaround=finish[i]-arrival,
                           waiting=finish[i]-arrival-burst))
    elapsed = len(timeline)
    expected = dict(cost=cost, jobs=result, gantt=trace, elapsed=elapsed,
                    switches=switches, throughput=n/elapsed,
                    utilization=100*sum(j[1] for j in jobs)/elapsed)
    for metric in ("waiting", "response", "turnaround"):
        expected[metric] = statistics.fmean(j[metric] for j in result)
    for field, value in expected.items():
        check(game[field], value, f"{label} {field}")
    if deck < 4 and DEFAULTS[deck] == policy:
        target, wait, turnaround = LECTURE[deck]
        ticks, start = [], 0
        for pid, stop in target:
            ticks.extend([f"P{pid}"] * (stop - start))
            start = stop
        check(timeline, ticks, label + " lecture intervals")
        check(expected["waiting"], float(wait), label + " lecture wait")
        check(expected["turnaround"], float(turnaround), label + " lecture turnaround")
    if deck == 7 and policy == "RR":
        check(switches <= 4 and max(j["response"] for j in result) <= 10,
              q == 4, label + " time budget")
    if policy == "EDF":
        check(all(f <= d for f, d in zip(finish, due)), True, label + " deadlines")


def rail_checks(runs):
    expected = []
    for deck in range(9):
        policies = ["FCFS", "SJF", "Priority", "RR"]
        if deck in (4, 5):
            policies.append("Aging")
        if deck == 8:
            policies.append("EDF")
        for policy in policies:
            for q in ([1, 2, 4, 10] if deck == 7 and policy == "RR" else [2 if deck == 7 else 4]):
                expected.append((deck, policy, q))
    check(sorted((d["mission"], d["policy"], d["q"]) for d in runs), sorted(expected), "run coverage")
    for run in runs:
        replay(run)


def plus(x, y):
    return [a+b for a, b in zip(x, y)]


def minus(x, y):
    return [a-b for a, b in zip(x, y)]


def orders(available, held, target):
    """Exhaust all finish permutations. A legal prefix is maximal when no other
    process can finish with the current Work vector. All prefixes that are
    maximal must leave the same set behind, even with different finish orders.
    """
    maximal = set()
    for order in itertools.permutations(range(len(held))):
        work, path = available, ()
        for i in order:
            if min(minus(work, target[i])) < 0:
                break
            work = plus(work, held[i])
            path += (i,)
        if all(k in path or min(minus(work, target[k])) < 0 for k in order):
            maximal.add(path)
    best = list(min(maximal))
    for path in maximal:
        check(set(path), set(best), "maximal completion set")
    return best, sorted(maximal)


def verify_snapshot(data, free, alloc, demand, safety=True):
    """Check process rows, totals and the optional reported witness."""
    check(data["allocation"], alloc, "allocation")
    check(data["available"], free, "available")
    total = [sum(col) for col in zip(free, *alloc)]
    if safety:
        check(total, [10, 5, 7], "bank total")
        check(data["max"], demand, "maximum")
        demand = [minus(m, a) for m, a in zip(demand, alloc)]
        check(data["need"], demand, "need")
    else:
        check(total, [7, 2, 6] if len(alloc) == 5 else [2, 1], "detection total")
        check(data["request"], demand, "current requests")
    check(all(min(row) >= 0 for row in [free, *alloc, *demand]), True, "nonnegative state")
    seq, witnesses = orders(free, alloc, demand)
    if "sequence" in data and "status" not in data:
        check(data["sequence"], seq, "lexicographically first maximal order")
    if not safety:
        # Detection ignores processes that hold nothing. We also test that a
        # suspended process can reacquire its resources after the holders exit.
        stuck = [i for i, row in enumerate(alloc) if any(row) and i not in seq]
        check(data["dead"], stuck, "deadlocked holders")
    return witnesses


def vault_checks(report):
    alloc = [[0, 1, 0], [2, 0, 0], [3, 0, 2], [2, 1, 1], [0, 0, 2]]
    limit = [[7, 5, 3], [3, 2, 2], [9, 0, 2], [2, 2, 2], [4, 3, 3]]
    free = [3, 3, 2]
    witnesses = verify_snapshot(report["bank"], free, alloc, limit)
    check((len(witnesses), len(witnesses[0])), (16, 5), "Banker safety orders")
    checks = [(1, [1, 0, 2]), (4, [3, 3, 0]), (0, [0, 2, 0]), (3, [1, 0, 0])]
    check(len(report["requests"]), len(checks), "request count")
    for (i, amount), test in zip(checks, report["requests"]):
        check((test["pid"], test["request"]), (i, amount), "request")
        verify_snapshot(test, free, alloc, limit)
        seq = []
        trial = deepcopy(alloc)
        trial[i] = plus(trial[i], amount)
        need = [minus(m, a) for m, a in zip(limit, trial)]
        new_free = minus(free, amount)
        if min(need[i]) < 0:
            verdict = "invalid"
        elif min(new_free) < 0:
            verdict = "wait"
        else:
            seq, _ = orders(new_free, trial, need)
            verdict = "unsafe"
            if len(seq) == len(alloc):
                verdict = "grant"
                free, alloc = new_free, trial
        check(test["status"], verdict, f"P{i} request")
        check(test["sequence"], seq, "trial sequence")
        check(test["post_available"], free, "post-request available")
    scan = [[0, 1, 0], [2, 0, 0], [3, 0, 3], [2, 1, 1], [0, 0, 2]]
    demand = [[0, 0, 0], [2, 0, 2], [0, 0, 1], [1, 0, 0], [0, 0, 2]]
    verify_snapshot(report["detection"], [0, 0, 0], scan, demand, False)
    rack = [[1, 0], [0, 1], [1, 0]]
    waiting = [[0, 1], [1, 0], [0, 0]]
    verify_snapshot(report["rag"], [0, 0], rack, waiting, False)
    waiting[2][1] = 1
    verify_snapshot(report["recovery"], [0, 0], rack, waiting, False)
    allowed = [("preempt", 0), ("rollback", 2), *[("terminate", i) for i in range(3)]]
    check(sorted((r["method"], r["pid"]) for r in report["repairs"]), allowed, "repair coverage")
    paths = []
    for repair in report["repairs"]:
        i = repair["pid"]
        held, pending = deepcopy(rack), deepcopy(waiting)
        held[i] = [0, 0]
        pending[i] = [0, 0] if repair["method"] == "terminate" else plus(pending[i], rack[i])
        legal = verify_snapshot(repair, rack[i], held, pending, False)
        check(len(legal[0]), 3, "repair completion")
        paths.append([p for p in legal[0] if p != i or repair["method"] != "terminate"])
    return {"witnesses": witnesses, "repairs": paths}


def workbook(filename):
    """Read the saved formula caches, without depending on an office application."""
    import xml.etree.ElementTree as xml
    from zipfile import ZipFile

    sheets = {}
    formulas = 0
    with ZipFile(Path(__file__).with_name(filename)) as archive:
        index = xml.fromstring(archive.read("xl/workbook.xml"))
        strings = xml.fromstring(archive.read("xl/sharedStrings.xml"))
        pool = ["".join(s.itertext()) for s in strings]
        for i, spec in enumerate(index.findall(".//{*}sheet"), start=1):
            name = spec.get("name")
            cells = sheets[name] = {}
            data = archive.read(f"xl/worksheets/sheet{i}.xml")
            for cell in xml.fromstring(data).iterfind(".//{*}c"):
                ref, kind = cell.get("r"), cell.get("t", "n")
                value = cell.findtext("{*}v")
                label = f"{filename} {name}!{ref}"
                if kind == "e":
                    raise ValueError(f"{label} {value}")
                if cell.find("{*}f") is not None:
                    formulas += 1
                    if value is None:
                        raise ValueError(f"{label} no cached result")
                if value is not None:
                    cells[ref] = (float(value) if kind == "n" else
                                  pool[int(value)] if kind == "s" else value)

    def confirm(sheet, row, cols, values):
        check(len(cols), len(values), "fixture width")
        for c, expected in zip(cols, values):
            key = c+str(row)
            check(sheets[sheet].get(key), expected, f"{filename} {sheet}!{key}")

    return confirm, formulas


def check_books(runs, data, extras):
    """Validate the exported workbook snapshots against verified model reports."""
    import string
    schedule, count_a = workbook("Scheduling.xlsx")
    book, count_b = workbook("Deadlock.xlsx")
    def alternative(d):
        if d["mission"] == 7:
            return d["policy"] != "RR" or d["q"] != 4
        return not d["primary"]

    j = 6
    for i, r in enumerate(sorted(runs, key=alternative), 1):
        run = f"R{i:02d}"
        method = r["policy"] + (f" q{r['q']}" if r["policy"] == "RR" else "")
        header = [run, str(r["mission"]+1)+"   "+r["title"], method]
        stats = [*header, r["elapsed"], r["switches"], r["utilization"]/100,
                 r["throughput"], r["waiting"], r["turnaround"], r["response"]]
        schedule("Results", i+5, "ABCDEFGHIJK", stats + ["Match"])
        schedule("Engine", i+5, "ABCDEFGHIJK", stats + [r["cost"]])
        cells = [*header]
        for block in r["gantt"]:
            owner = "I" if block["pid"] == "IDLE" else block["pid"]
            cells.extend([owner] * (block["end"] - block["start"]))
        cols = list(string.ascii_uppercase) + ["A"+c for c in "ABCDEFG"]
        schedule("Gantt", i+5, cols, cells + [None]*(len(cols)-len(cells)))
        for p in r["jobs"]:
            due = p["deadline"] if p["deadline"] >= 0 else None
            deps = ", ".join(f"P{k+1}" for k in p["needs"]) or None
            schedule("Processes", j, "ABCDEFGHIJKLMN", [
                run, p["pid"], p["arrival"], p["burst"], p["priority"], deps, due,
                p["first"], p["completion"], p["waiting"], p["turnaround"],
                p["response"], due-p["completion"] if due else None, "Match"])
            j += 1

    def matrix(sheet, start, state, route):
        held = state["allocation"]
        free = state["available"]
        rows = [*route, *(p for p in range(len(held)) if p not in route)]
        amount = len(free)
        work = free
        for row, p in enumerate(rows, start):
            out = state.get("method") == "terminate" and state["pid"] == p
            target = state.get("max", state.get("request"))[p]
            need = minus(target, held[p]) if sheet == "Safety" else target
            fits = min(minus(work, need)) >= 0 and not out
            check(fits, p in route, f"{sheet} witness P{p}")
            after = plus(work, held[p]) if fits else work
            book(sheet, row, "A", [f"P{p}" + (" out" if out else "")])
            book(sheet, row, "N", ["Out" if out else "Yes" if fits else "No"])
            for col, values in zip(("BCD", "EFG", "HIJ", "KLM", "OPQ"),
                                   (held[p], target, need if sheet == "Safety" else free,
                                    work, after)):
                book(sheet, row, col[:amount], values)
            work = after
        book(sheet, start+len(rows), "N", ["Match"])

    baseline = data["bank"]
    safe = extras["witnesses"][0]
    matrix("Safety", 7, baseline, safe)
    granted = deepcopy(data["requests"][1])
    matrix("Safety", 17, granted, safe)
    trial = deepcopy(granted)
    trial["available"] = minus(granted["available"], [0, 2, 0])
    trial["allocation"][0] = plus(granted["allocation"][0], [0, 2, 0])
    matrix("Safety", 27, trial, [])
    for i, request in enumerate(data["requests"]):
        p, amount = request["pid"], request["request"]
        book("Requests", 6+i, "ABCDEFGHIJKLM", [
            f"P{p}", *amount, *request["need"][p], *request["available"],
            request["status"], request["status"], "Match"])
        book("Requests", 13+i, "ABCDEFGHIJKLM", [
            f"P{p}", *granted["allocation"][p], *granted["need"][p],
            *request["post_available"], *request["post_available"]])
    for name, start in zip(("detection", "rag", "recovery"), (7, 17, 25)):
        matrix("Detection", start, data[name], data[name]["sequence"])
    for i, repair in enumerate(data["repairs"]):
        matrix("Recovery", 7+8*i, repair, extras["repairs"][i])
    print(f"PASS   8 sheets, {count_a+count_b} formula caches, schedules and resource traces")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("schedules", type=Path)
    parser.add_argument("resources", type=Path)
    parser.add_argument("--witnesses", type=Path, help="optional JSON file for independent finish orders")
    parser.add_argument("--workbooks", action="store_true", help="also check the two bundled XLSX snapshots")
    args = parser.parse_args()
    runs, vault = [json.loads(p.read_text(encoding="utf-8")) for p in (args.schedules, args.resources)]
    rail_checks(runs)
    extras = vault_checks(vault)
    print(f"PASS   {len(runs)} schedules, {sum(len(r['jobs']) for r in runs)} process results, "
          f"{sum(len(r['gantt']) for r in runs)} intervals, 4 lecture examples")
    print("PASS   16 safe orders, 4 requests, 3 detection states, 5 recovery choices")
    if args.workbooks:
        check_books(runs, vault, extras)
    if args.witnesses:
        args.witnesses.write_text(json.dumps(extras, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
