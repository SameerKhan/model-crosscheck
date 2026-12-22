# Which gate fits which change

Advisory. The user, or a repo rule that asks for more, always wins.
Pick the tier before a run starts.
Once a plan or review skill runs, every lens and pass it defines runs
every round: cutting a lens mid-run was tried and rejected (2.9.0).

| Change | Plan stage | Review gate |
|---|---|---|
| Typo, copy, styling, docs with no executable effect | none: Claude writes it | `/code-review`, or /dual-review where the repo rule asks |
| Ordinary code in one repo: no data shape, auth, tenancy, credentials, queues, sockets, deploy or billing | none, or /dual-plan if the approach is unclear | /dual-review |
| Playbooks, skills, prompts, agent config | none, or /dual-plan for a rewrite | /dual-review (the walkthrough pass always runs) |
| Data shape, auth, tenancy, credentials, queue or socket message shapes, migrations, CI, IaC, deploy | /dual-plan; /tri-plan when hard to reverse or crossing repos | /tri-review (with the operations pass when it gets executed) |
| Hard-to-reverse technical decision (datastore, framework, protocol, build vs buy) | /tri-decide, then the plan row that fits | as that row |
| Hard-to-reverse business decision (pricing, packaging, market, GTM, hiring shape) | /tri-strategy | n/a |
| External facts becoming load-bearing in a memo or decision | /tri-research first | n/a |

A plan that mixes rows is split by risk (plan skills, step 1); each part
takes its own row. Unsure between two rows: take the stricter and say why.
