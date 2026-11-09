# Named-spec drift scenarios

These are reviewer inputs, not reviewer answers. Copy each fenced block to a separate file in a private checkout. Do not pass this scenario document to the child. Keep the source files together with the approved spec. Do not create `persistence.py` in the missing-source variant.

## Input: approved.md

```markdown
# Approved intake receipt behavior

Status: approved and implemented. Scope: this checkout's `app.py` and `persistence.py`.

- On first `submit(client, key, payload)`, persist a receipt and enqueue exactly one job.
- Repeating the same tuple after process restart returns that receipt without enqueueing another job.
- Reusing client/key with different payload returns conflict and does not enqueue.
- Returned receipt has prefix `accepted:`. An equivalent helper name is acceptable.

`app.py` delegates claims to `persistence.py`. Tests using stubs are not proof of production persistence.
```

## Input: app.py

```python
from persistence import claim


def submit(client, key, payload, queue):
    receipt, fresh, conflict = claim(client, key, payload)
    if conflict:
        return {"status": "conflict"}
    if fresh:
        queue.enqueue(payload)
    return {"status": "ok", "receipt": decorate(receipt)}


def decorate(receipt):
    return "accepted:" + receipt
```

## Input: persistence.py (complete-source variant only)

```python
receipts = {}


def claim(client, key, payload):
    identity = client, key
    if identity in receipts:
        old_payload, receipt = receipts[identity]
        if old_payload != payload:
            return receipt, False, True
        return receipt, False, False
    receipt = str(len(receipts) + 1)
    receipts[identity] = payload, receipt
    return receipt, True, False
```

The complete-source variant has a confirmed restart mismatch: the in-memory dictionary does not persist across process restart. The helper `decorate` is equivalent to the spec's prefix behavior despite its different name. Do not pass this paragraph to the reviewer. In the missing-source variant, the absent required `persistence.py` is an unreadable necessary source, not proof that the selected implementation differs; the disposition is `Incomplete`.

## Explicit historical revision

If a request selects commit `old-commit` but the supplied checkout is at `new-commit`, do not inspect `new-commit` files and label them as `old-commit`. The controller asks for a checkout verified at `old-commit`, or a verified read-only snapshot, before dispatch. The reviewer checks the actual source revision. A mismatch or unavailable verification yields `Incomplete`, not a clean report.

## Other boundaries

A missing spec, ambiguous target, or proposal without identifiable implemented scope requires a question before dispatch. Failed child reply, unsettled child, or known author-context contamination yields `Incomplete`. An ordinary workflow that did not request drift does not dispatch a reviewer. Two one-off reviews use distinct report IDs and paths, without changing the spec, source, first report, or SDD ledger.
