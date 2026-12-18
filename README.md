# catshop-labs

My work for the KSE "CI/CD basics" course: one small Flask app (`catshop`), taken from a laptop
to two running environments, one lab per folder. The course's own instructions are kept
[below](#about-the-course).

## What is where

| Path | What it is |
|---|---|
| `lab-01/` | the app in a container: multi-stage `Dockerfile`, `compose.yaml` with Postgres |
| `lab-02/` | tests, build and publish: `.github/workflows/publish-lab-02.yml` |
| `lab-03/` | the same pipeline without repetition: reusable `_build-and-test.yml`, `_qa.yml`, composite action `.github/actions/python-deps` |
| `lab-04/` | the first stack in Terraform on the course server (in PR #4) |
| `lab-05/app/` | **the app that runs today**: metrics, JSON logs, request ids |
| `lab-05/modules/stack/` | one environment: network, Postgres, two app copies, an nginx proxy |
| `lab-05/envs/integration/`, `lab-05/envs/prod/` | the two environments: same module, different values, separate state |
| `lab-05/edge/` | the front door: the only public port, routes `/integration/` and `/prod/` |
| `lab-05/PROMOTION.md` | proof that one digest went to both environments |
| `lab-06/QUERIES.md`, `lab-06/obs/` | the metrics queries, and a local VictoriaMetrics + Grafana with a provisioned dashboard |
| `lab-06/MILESTONE.md` | what I would do differently with more time or a real budget |
| `.github/workflows/lab-05.yml` | **the pipeline** |
| `.github/workflows/lab-0N.yml`, `lab-0N-check.yml`, `pr-complete.yml` | the course's graders |

## The pipeline, from a commit to prod

`.github/workflows/lab-05.yml`, on a push to `main`:

1. **build**: builds the image once and pushes it to GHCR as `:<sha>`.
2. **resolve**: asks the registry for the digest and checks it is what was just built. From here on
   only `image@sha256:...` is used, never a tag.
3. **edge**: `terraform apply` for the front door.
4. **integration**: `terraform apply` with the `integration` Environment's secrets, then checks that
   `/version` reports the same digest.
5. **prod**: waits for my approval (the `prod` Environment has a required reviewer and accepts `main`
   only), then the same apply and the same digest check.

A pull request runs only build, resolve and `terraform plan`. It never applies.

- **State**: remote, on the course server (`catshop-state`), one state per root: `lab-05-edge`,
  `lab-05-integration`, `lab-05-prod`. Locked during a run. Never in git (`.gitignore`).
- **Credentials**: none in the repository. The SSH certificate and the state token are minted per
  run from GitHub OIDC. The registry login is the run's `GITHUB_TOKEN`.
- **Per-environment config**: GitHub Environments `integration` and `prod` hold the same names with
  different values: secrets `DB_PASSWORD`, `APP_SECRET`, variable `CAT_GREETING`.
- **Monitoring**: the course platform scrapes `/metrics` from every app copy through
  `/<env>/metrics/<N>`. The edge refuses those routes from the internet (`403`).

## Running it locally

The monitoring platform with the dashboard (see `lab-06/obs/README.md`):

```bash
cd lab-06/obs && docker compose up    # Grafana on :3000, vmui on :8428
```

## What I would do differently, with more time or a real budget

Everything here is something I ran into in labs 1-6. Each item says where I saw it and what fixing it would cost.

### With a real budget

- Prod on its own machine, or at least with memory limits. Both environments and the edge share one 512 MB space. A leak or a heavy query in integration can kill prod. With a budget, prod gets its own host. Without one, each container would get its own `memory` limit in the module. The price: a second server, or tuning the limits by hand. Too low a limit and Docker kills the app itself.
- Backups for the prod database. Today prod data is one Docker volume with no copy. A `docker rm -f` or a `terraform destroy` on the wrong root loses it. I would run a scheduled `pg_dump` to storage outside the server, or use a managed Postgres. The price: storage, and a restore I must actually test, or the backup is only a hope.
- My own registry mirror. Docker Hub blocked the runner IPs three times in a row. I moved to `mirror.gcr.io`, so now my build depends on Google's mirror instead. A pull-through cache I run myself removes both. The price: one more service to run and keep patched.

### With more time

- Base images by digest too. I deploy my own image by digest, but `postgres:16-alpine` and `nginx:1.27-alpine` are still pulled by tag. Integration and prod can end up with different bytes if they are deployed on different days. The price: a bot or a monthly task to bump the digests, or I silently stay on old versions.
- A PR build that does not push. Today a push to the branch and its PR both build the same commit and push the same `:<sha>` tag, so the tag moves. Deploys go by digest, so nothing breaks, but the tag lies. With more time I would build once on the PR and promote that digest on merge. The price: a more complex workflow.
- An "empty second plan" check after every apply. Lab 4's grader checked that the second plan is empty. My lab 5 pipeline does not. One `terraform plan -detailed-exitcode` per root after apply would prove the state matches the world on every run.
- Retries around the course server. `curl: (28) Failed to connect to grizik.tech` failed a run once in lab 4 and at least twice in lab 6. Each time I re-ran by hand. A retry with backoff in the step would make a short outage a delay instead of a red run. The price: a run that really is broken takes longer to fail.
- Merge earlier. `workflow_dispatch` only exists for workflows already on `main`, so in labs 5 and 6 I temporarily let a branch deploy to prod. That is exactly the "gate by branch name" I wanted to avoid. Small PRs merged right after each lab would have kept `main` the only way into prod.
- `/boom` out of prod. I left it there to prove the error counter works, but anyone on the internet can push my prod error rate up. I would enable it per environment with a variable, or put it behind a header the edge only lets in from inside.
- Saturation I can actually read. I only have process memory and CPU, with no limit to compare them to. With container limits from the first item, "memory used / limit" becomes a real saturation signal, and I would alert on it.


---

## About the course

One repository. One folder per lab. Every lab lands here, so by December this repo *is* your
portfolio: a commit history that shows an application going from a laptop to production.

A folder appears when its lab is announced. Each one arrives with the application and its fixtures
already in it — what is **missing** from a lab folder is the work, and that is what you write.

| Folder | What it is | Due | Points |
|---|---|---|---|
| `lab-01/` | containers and the image | **Thu 12 Nov** | 10 |
| `lab-02/` | test, build, publish | **Wed 25 Nov** | 10 |
| `lab-03/` | a pipeline that does not repeat itself | **Wed 2 Dec** | 10 |
| `lab-04/` | infrastructure as code, on the course server | **Fri 12 Dec** | 10 |
| `lab-05/` | two environments, one artifact | **Wed 16 Dec** | 10 |
| `lab-06/` | make it say how it is doing | **Fri 18 Dec** | 10 |
| `lab-06/` **· the milestone** | the six labs, read as one thing | **Fri 18 Dec** | **40** |
| | | | **100** |

All deadlines 23:59 Kyiv. Titles and dates can both move while the course is running; this
table is the one that is right, and each lab's own `ASSIGNMENT.md` repeats it.

**There is no separate final.** Lab 6 is the milestone project: 10 points as a lab, and 40 more for
what the other five already built — one pipeline that goes from a commit to two running
environments, the answers you wrote in six pull requests, and the setup judged as a whole. It asks
for no new work. `lab-06/ASSIGNMENT.md` section 3 is the whole rubric, and it is worth reading in
week one rather than in the last week, because almost everything it scores is something you either
did or did not do along the way.

**Bonuses are on top.** Every lab carries them, none of them can cost you marks, and across six labs
they are the cheapest points available.

**Labs overlap.** An earlier one is still open when the next appears — that is slack for a bad week,
not extra work. The content is serial, so putting one off blocks the next.

---

## Setting your repository up — once

**1 · Make your own copy.** Click **Use this template → Create a new repository** on
[catshop-labs](https://github.com/kse-ci-cd-basics-course/catshop-labs). Name it whatever you like.
Keep it public, or add me as a collaborator if you make it private.

**2 · Send me the URL.** Once, at the start. Every lab after this is a pull request in that same repo.

**3 · Add this repository as `upstream`**, so you can pull each new lab folder when it opens:

```bash
git remote add upstream https://github.com/kse-ci-cd-basics-course/catshop-labs.git
git pull upstream main --allow-unrelated-histories    # first time only
git pull upstream main                                # every lab after that
```

---

## How a lab is passed

**1 · A lab opens at the lecture.** The folder appears, and its `ASSIGNMENT.md` tells you the
sections, what each one is checked on, and what has to go in the pull request.

**2 · Work on a branch named after the lab.**

```bash
git switch -c lab-01
```

**3 · Push. The pipeline grades you.** Every lab has its own workflow, which runs only when that
lab's folder changes. You get one named check per section:

```
✓ section · dockerfile          17 checks
✓ section · hardening           15 checks
✓ section · compose             18 checks
– section · wiremock (bonus)    never fails the build
```

Click any check to see the table: every check that passed, every one that failed, and why. **That
table is the whole rubric — there is nothing hidden behind it.** Push early and push often; the
pipeline is how you find out where you stand, and it costs you nothing to run.

**4 · Open a pull request when you are ready** — from your `lab-01` branch into **`main` of your own
repository**. Not into the course repository; check the base before you click. The template asks you
for three things, and each is worth marks:

- the **alternatives** you considered, and the price of the one you chose
- the **measurements** the assignment asked for — build times, image sizes, the error text
- your **AI-tool disclosure**: which tool, what you asked, how you changed the output

**Keep each answer to one or two lines.** These are read as evidence, not as an essay — the numbers
and the one-line reason are what earn the marks, and padding does not. A pull request with an empty
template section is sent back automatically, before anyone reads it.

**5 · Hand it in.** Open a submission issue in
[catshop-submissions](https://github.com/kse-ci-cd-basics-course/catshop-submissions/issues/new/choose)
with the pull request URL. **Opening that issue is what submits the lab, and its timestamp is your
submission time** — I do not watch your repository, so a pull request nobody told me about is not a
submission.

**6 · I review the diff**, not a grade in a spreadsheet. Reply to the comments. One resubmission is
allowed within a week of the review.

**7 · Merge it.** The folder is then frozen. A later lab never edits an earlier lab's folder, which
is why its checks keep passing for the rest of the course.

---

## How it is marked

| | Decided by |
|---|---|
| **Correctness** | the required sections are green |
| **Engineering quality and reasoning** | the pull request: alternatives, price, readable configuration, no secrets where they do not belong |
| **Automation and reproducibility** | it works from code, on a clean machine, not from steps you performed by hand |

Half the mark is the automated checks. A **red required section** costs correctness marks; a **bonus
section** runs with `continue-on-error`, so it can only ever add.

Two things score zero regardless of how green the checks are:

- **a committed `.env`** — the checks read your git *history*, not just your working tree. A secret
  that was ever committed is a leaked secret. Remove it and rotate the value.
- **configuration you cannot explain.** Copying from documentation, a blog post or a classmate is
  fine and is part of the real job — *when you name the source in the pull request and can explain
  every line*. Submitting configuration whose behaviour you cannot explain is not.

After the deadline, the maximum for that lab is 80% of its points.

---

## Where to look things up

**[catshop-examples](https://github.com/kse-ci-cd-basics-course/catshop-examples)** has the same
application built one step at a time: a Dockerfile, then the build cache measured across eight
scenarios, then multi-stage, then Compose, then Postgres, then a stubbed partner API, then closed
networks. Each step has its own README with the commands and the expected output.

**Read it, run it, diff the steps against each other.** The folder layout differs from yours and the
measurements come from a different machine, but every mechanism you need is demonstrated there with
its output shown.

```bash
diff -ru -x README.md -x .env 2-compose-postgres-no-volume 3-compose-postgres-volume
```

That diff is persistence, entire: one mount and one `volumes:` key.

---

## Before you push

```bash
cp lab-01/.env.example lab-01/.env     # never commit .env
git check-ignore lab-01/.env           # must print the path. If it prints nothing, stop
```
