# Beyond the Green Pipeline: Building and Testing CI Reliability with GitHub Actions

*From vulnerability remediation to controlled failure simulation.*

**Author:** Wellington Oliveira
**Project:** Linux Infrastructure Handbook
**Category:** DevOps · DevSecOps · Infrastructure Engineering
**Experiment date:** December 6, 2026

[Português](README.md)

---

![Case study cover: Build, Break, Recover, Validate](diagrams/cover.svg)

## Abstract

This case study investigates how a continuous integration pipeline behaves under normal conditions, security issues, and controlled failures.

Using a Python application provided by the LINUXtips DevOps Professional training program, I performed local validation, remediated vulnerabilities in a Docker image, and implemented a GitHub Actions workflow with multi-version Python testing, caching, and security scanning.

The experiments resulted in:

- All 15 tests passing on all three evaluated Python versions, totaling 45 test/version combinations in local validation.
- Remediation of seven HIGH findings associated with three distinct CVEs, within the filter for vulnerabilities with available fixes.
- An observed 43.6% reduction in Build + Trivy job duration between the first and third runs.
- Detection of an intentional failure across all three Python versions.
- Automatic skipping of the dependent job.
- Pipeline recovery without compromising the main branch.
- Passing all tests in the official MESA assessment.

These results demonstrate CI behavior in the evaluated scenarios, not a guarantee of absolute security, availability, or production readiness.

---

## 1. Is a green pipeline enough?

A continuous integration pipeline completes successfully. Every indicator is green, the tests pass, and the Docker image is built.

But does that mean we can trust it?

During a challenge in the LINUXtips DevOps Professional training program, I decided to explore this question through practical experimentation.

The original assignment was to implement continuous integration for Giropops Status, a Python application using Flask and Redis.

The workflow had to perform code quality checks, automated tests, Docker image builds, and vulnerability scanning.

Meeting those requirements, however, would leave important questions unanswered.

What would happen if a test failed? Would the other Python versions still be evaluated? Would the image build be skipped? Could the pipeline recover after a correction?

These questions turned a continuous integration exercise into a case study on pipeline reliability.

The goal was not merely to make CI work, but to understand its behavior when something went wrong.

## 2. Experimental environment and methodology

The work was divided into three execution contexts, each with a specific purpose.

| Context | Purpose |
| --- | --- |
| Local Linux host | Development, version control, Docker management, and evidence collection |
| Local containers | Dependency validation, Python tests, linting, security scanning, and functional regression |
| GitHub Actions runners | Automated CI, evaluation of job dependencies, caching, and recovery |

This separation made it possible to identify issues before publishing the workflow and then determine whether the behavior evaluated locally was also observed remotely.

### Local environment

| Component | Configuration |
| --- | --- |
| Operating system | Ubuntu 24.04.5 LTS |
| Kernel | 7.0.0-113038-tuxedo |
| Docker Engine | 29.9.2 |
| Git | 2.43.0 |
| GitHub CLI | 2.45.0 |
| Docker Rootless | Enabled |

Docker Rootless was used to reduce the privileges of the daemon and containers relative to the host.

The configuration was confirmed with:

```bash
docker info --format '{{json .SecurityOptions}}'
```

Result:

```json
[
  "name=seccomp,profile=builtin",
  "name=rootless",
  "name=cgroupns"
]
```

This configuration reduces certain container execution risks but does not replace other security measures.

### Validation tools

| Tool | Version used locally |
| --- | --- |
| Flake8 | 7.5.0 |
| Pytest | 9.2.0 |
| Hadolint | 2.14.0 |
| Actionlint | 1.7.12 |
| Trivy | 0.70.0 |
| Python | 3.12, 3.13 and 3.14 |

GitHub Actions jobs ran on GitHub-hosted runners using `ubuntu-latest`.

The local laboratory's Rootless configuration should not be confused with the configuration of the remote runners.

Remote logs recorded Python 3.12.16, 3.13.18, and 3.14.10, with Pytest 9.2.0. Flake8 7.5.0 was declared in the development dependencies. Remote Trivy reported version 0.70.0. Hadolint 2.14.0 refers to the local execution; the remote binary version was not directly confirmed in the logs. Actionlint was used locally.

## 3. Understand before automating

Automating an application without understanding its initial state can make failures harder to diagnose.

Before building the workflow, I therefore performed a local code quality assessment.

Flake8 identified two findings:

| Code | Issue |
| --- | --- |
| F401 | Unused import |
| F841 | Local variable assigned but never used |

The first correction removed an unnecessary import.

For the second, rather than simply deleting the unused variable, I used its contents to improve the test responsible for service removal.

```python
assert response.status_code == 200
assert "removido" in data["message"]
```

The test now checked both the HTTP status code and part of the response body.

After these corrections, Flake8 returned zero errors.

This step reinforced an important principle: a code quality warning may reveal an opportunity to improve validation itself, rather than merely a line that needs deleting.

## 4. Compatibility should not be assumed

An application that works on one Python version does not necessarily behave identically on others.

To investigate this possibility, tests ran in disposable containers without changing host dependencies.

Python 3.12, 3.13, and 3.14 defined the compatibility scope of this experiment, in line with the challenge's multi-version validation requirement. This selection does not represent the entire range of versions the application might support.

| Version | Passed | Failed |
| --- | ---: | ---: |
| Python 3.12 | 15 | 0 |
| Python 3.13 | 15 | 0 |
| Python 3.14 | 15 | 0 |
| **Total** | **45** | **0** |

These are 15 distinct tests executed in three environments, totaling 45 successful test/version combinations.

This validation established a behavioral baseline before implementing the GitHub Actions matrix.

The results demonstrate compatibility for the behaviors covered by the tests on the three evaluated versions, not unrestricted compatibility with other versions or functionality.

## 5. Security: the problem extended beyond the code

With the tests passing, an important question remained: did the image used to run the application contain known vulnerabilities?

To answer it, I built the Docker image and scanned its contents with Trivy.

The scanning policy was configured to reject images containing HIGH or CRITICAL vulnerabilities with available fixes.

```bash
trivy image \
    --input giropops-status.tar \
    --scanners vuln \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1
```

Trivy ran in a local container. The image was supplied as a TAR archive, avoiding the need to expose the Docker socket to the scanner.

The initial result contained seven HIGH vulnerability findings associated with three distinct CVEs.

| CVE | Affected packages | Findings |
| --- | --- | ---: |
| CVE-2026-140044 | busybox, busybox-binsh, ssl_client | 3 |
| CVE-2026-107494 | libcrypto3, libssl3 | 2 |
| CVE-2026-124709 | libcrypto3, libssl3 | 2 |

The scanner returned exit code 1.

The findings concerned operating system packages in the image. No findings matching the configured filter were identified in the scanned Python dependencies.

This demonstrated that an application can pass every automated test and still contain relevant security issues in its runtime environment.

## 6. Remediate rather than silence

![Before and after remediation: seven HIGH findings reduced to zero](diagrams/vulnerability-remediation.svg)

After the scanner rejected the image, relaxing the security criteria could have produced a successful run.

That approach, however, would have concealed the problem instead of addressing it.

I chose to investigate the affected packages and check whether fixed versions were available in the Alpine repositories.

In a disposable container, I inspected available versions and simulated upgrades:

```bash
apk update

apk policy busybox busybox-binsh ssl_client libcrypto3 libssl3

apk upgrade --simulate
```

The simulation confirmed that fixes were available.

To incorporate these updates into the image, I added an instruction to the Dockerfile:

```dockerfile
FROM python:3.13-alpine

RUN apk upgrade --no-cache
```

A general package upgrade was chosen for its simplicity within the laboratory's scope. In production, this decision would require additional versioning and reproducibility controls.

A new image was built by checking for the current base image and without reusing previous layers.

```bash
docker build --pull --no-cache \
    -t giropops-status:ci-remediated .
```

The comparison confirmed the updated versions of the affected packages.

| Package | Before | After |
| --- | --- | --- |
| busybox | 1.37.0-r31 | 1.37.0-r32 |
| busybox-binsh | 1.37.0-r31 | 1.37.0-r32 |
| ssl_client | 1.37.0-r31 | 1.37.0-r32 |
| libcrypto3 | 3.5.9-r0 | 3.5.10-r0 |
| libssl3 | 3.5.9-r0 | 3.5.10-r0 |

The remediated image was subjected to the same security policy, without changing the acceptance criteria.

| Indicator | Original | Remediated |
| --- | ---: | ---: |
| HIGH findings | 7 | 0 |
| CRITICAL findings | 0 | 0 |
| Trivy exit code | 1 | 0 |
| Disk Usage | 92.9 MB | 105 MB |
| Application UID | 1000 | 1000 |

Remediation eliminated all initially identified findings within the configured scope.

This does not establish the absolute absence of vulnerabilities; it establishes compliance with the policy and scanner data available at that time.

### The observed cost of remediation

The remediated image showed an approximately 13% increase in Docker's reported Disk Usage, from 92.9 MB to 105 MB.

This raises an engineering trade-off: security improvements may come with increased image size and storage consumption.

Because the rebuild did not isolate each variable, the entire increase cannot be attributed exclusively to package upgrades.

The experiment did not assess effects on CPU consumption, memory, or application performance.

## 7. Remediation does not end with the scanner

Passing a Trivy scan does not demonstrate that an application still functions correctly.

Updates to libraries and operating system components can introduce incompatibilities. The remediated image therefore underwent functional regression testing.

A temporary environment was created with the application and a Redis instance connected through a dedicated Docker network.

The application was published exclusively on the host's loopback interface, avoiding unnecessary exposure to external networks.

| Check | Result |
| --- | --- |
| Redis communication | PONG |
| `/health` endpoint | Healthy |
| Main endpoint | HTTP 200 |
| `/metrics` endpoint | Metrics available |
| Application user | UID 1000 |

The health endpoint returned:

```json
{
  "redis": "connected",
  "status": "healthy",
  "version": "1.0.0"
}
```

The checks confirmed that the evaluated behaviors remained functional after remediation.

Only then was the image considered suitable for proceeding with continuous integration.

## 8. Pipeline architecture: decisions before configuration

![CI architecture: local validation, lint and Python matrix, dependent build and Trivy jobs](diagrams/ci-architecture.svg)

With the initial state understood and identified issues addressed locally, the next step was to automate the checks in GitHub Actions.

The architecture was organized into three groups:

- Linting with Flake8 and Hadolint.
- Automated testing in a Python matrix.
- Docker image building and security scanning with Trivy.

Each architectural decision addressed a specific experimental requirement.

### 8.1. Triggers and scope

The repository contains several training projects and activities.

To avoid unnecessary runs, path filters restricted push and pull request events to changes related to the chapter and the workflow itself.

`workflow_dispatch` was also enabled, allowing on-demand checks without artificial code changes.

### 8.2. Test matrix

The matrix reproduced the compatibility scope previously evaluated in the local laboratory within the remote environment.

```yaml
strategy:
  fail-fast: false
  matrix:
    python-version: ["3.12", "3.13", "3.14"]
```

`fail-fast: false` was chosen because the objective was to observe all versions even if one failed.

A run could therefore provide a more complete compatibility diagnosis instead of canceling remaining tests after the first error.

### 8.3. Parallelism and dependencies

Linting and automated tests are independent. Running them in parallel makes their results available sooner.

The image build, however, should not proceed if code quality checks or tests fail.

This dependency was established through:

```yaml
build-scan:
  needs: [lint, testes]
```

This decision reduces unnecessary processing of changes that have already failed earlier checks.

### 8.4. Principle of least privilege

The workflow did not need to modify the repository, create releases, or publish packages.

Permissions were therefore limited to reading content:

```yaml
permissions:
  contents: read
```

This configuration reduces the privileges available to the automatic GitHub Actions token within the workflow's scope.

### 8.5. Building without publishing

The experiment aimed to validate image construction and submit the image to Trivy, not test distribution or consumption by other systems.

```yaml
with:
  push: false
  pull: true
  load: true
```

The image was made available locally on the runner for scanning without publishing it to a registry.

This choice reduces operational scope and removes the need for publishing credentials, but the study does not demonstrate an image distribution workflow.

### 8.6. Supply chain security

Third-party Actions used for Hadolint, Docker Buildx, Docker Build, and Trivy were referenced by commit hashes.

The motivation was to reduce the risk of unexpected changes to workflow references.

SHA pinning improves control over the executed version but does not guarantee that its contents are secure. Reviewing and updating these dependencies remains necessary.

Official Actions remained referenced by major versions, representing an opportunity for future improvement. The review did not confirm the correspondence between the declared Docker Build Push Action tag v7.4.1 and the SHA used; the hash remains the effective workflow reference.

### 8.7. Security gate

The locally validated security policy was incorporated into the workflow.

```yaml
with:
  scanners: vuln
  severity: HIGH,CRITICAL
  ignore-unfixed: true
  exit-code: "1"
  format: table
  output: trivy-report.txt
```

The objective was to make vulnerability scanning an effective acceptance criterion rather than merely generate an informational report.

### 8.8. Reporting and retention

To facilitate investigation, the Trivy report was made available in the Job Summary and stored as an artifact.

Seven-day retention was chosen as a review window appropriate to the temporary nature of the laboratory.

Because this period does not guarantee historical preservation, relevant reports were also downloaded and stored locally.

Before publication, the workflow was validated with Actionlint, which returned exit code 0.

## 9. Caching: measure before drawing conclusions

![Job durations across three healthy runs, with Build + Trivy decreasing from 55 to 31 seconds](diagrams/cache-performance.svg)

Repeated downloads, dependency installation, and layer builds can increase pipeline execution time.

To reduce repetitive work, caching was used in three components:

| Component | Purpose |
| --- | --- |
| Pip | Reuse Python dependency files |
| Docker Buildx | Reuse build layers |
| Trivy | Reuse the scanner binary and data |

Remote execution logs confirmed cache restoration and Docker layer reuse.

Timing comparisons were made directly from GitHub Actions metadata.

| Job | Run 1 | Run 2 | Run 3 |
| --- | ---: | ---: | ---: |
| Lint | 27s | 17s | 14s |
| Python 3.12 | 14s | 13s | 13s |
| Python 3.13 | 17s | 16s | 15s |
| Python 3.14 | 12s | 13s | 15s |
| Build + Trivy | 55s | 44s | 31s |
| **Cumulative** | **125s** | **103s** | **88s** |

Between the first and third runs, the following reductions were observed:

- Build and Trivy: 43.6%.
- Cumulative job duration: 29.6%.

Not every job improved. Python 3.14 testing, for example, increased from 12 to 15 seconds.

This reinforces the need to analyze the full set of results rather than only favorable indicators.

Cumulative job duration must also be distinguished from total workflow elapsed time because some stages run in parallel.

Logs demonstrated actual cache use. However, network conditions, runner availability, and external services prevent attributing the entire reduction exclusively to caching.

The results are experimental observations, not a controlled benchmark.

The second run recorded reuse of the `RUN apk upgrade --no-cache` layer. Performance gains do not demonstrate that packages were updated: build caching and scanner vulnerability database updates are separate mechanisms. A rebuild policy must consider both.

## 10. The real test: making the pipeline fail

After three successful runs, the work could have been considered complete.

However, the question motivating this case study remained unanswered.

Would the pipeline fail for the right reason?

To investigate, an experimental branch was created:

```bash
git switch -c teste-ci-quebrado
```

The isolated branch allowed the experiment to proceed without directly modifying main.

The application was not changed.

Instead, I deliberately changed the expectation of an automated test responsible for checking service creation.

```diff
- assert response.status_code == 201
+ assert response.status_code == 200
```

This change produced a deterministic, easily identifiable failure independent of external conditions.

The objective was to evaluate pipeline behavior when a test failed, not introduce an actual application defect.

### 10.1. Experimental hypotheses

Before remote execution, the expected behaviors were established:

| Component | Expected behavior |
| --- | --- |
| Lint | Success |
| Python 3.12 | Failure |
| Python 3.13 | Failure |
| Python 3.14 | Failure |
| Build + Trivy | Skipped |
| Pipeline | Failure |
| Main branch | Preserved |

Local validation confirmed that the change did not introduce static analysis issues.

Pytest, however, reported:

```text
AssertionError: assert 201 == 200

1 failed, 14 passed
```

The change was recorded in a dedicated commit:

```text
f4a71d0 test(giropops-status): introduce intentional CI failure
```

The branch was then published and a pull request was opened against main.

## 11. When failure represents success

![Controlled failure across three Python versions, skipped build, and subsequent recovery](diagrams/failure-recovery.svg)

Remote execution exhibited exactly the expected behavior.

| Job | Result |
| --- | --- |
| Flake8 and Hadolint | Success |
| Python 3.12 | Failure |
| Python 3.13 | Failure |
| Python 3.14 | Failure |
| Build + Trivy | Skipped |
| Pipeline | Failure |

All three Python environments executed their tests and identified the same mismatch.

Linting remained successful because the change was not a static analysis issue.

The image build and scan job did not run because its dependencies had failed.

Monitoring the run through GitHub CLI returned exit code 1.

The experiment confirmed two important architectural properties:

- `fail-fast: false` allowed results from all three Python versions to be observed.
- The dependency established by `needs` prevented the image build and scan job from running.

In this scenario, a red pipeline represented a successful experimental outcome.

The failure also demonstrated the difference between static analysis and behavioral validation. Code can comply with style rules while producing results inconsistent with test expectations.

The experiment alone does not demonstrate that a merge would be blocked. That guarantee would depend on configuring and validating mechanisms such as required status checks and main branch protection.

## 12. Recover without erasing history

![Git history of the experimental branch, revert, and main preserved without merging](diagrams/git-timeline.svg)

After demonstrating pipeline behavior under failure, the healthy state had to be restored.

Git revert was chosen over rewriting history because it records the correction as a new operation, preserving the experimental sequence.

```bash
git revert --no-edit f4a71d0
```

The operation generated the commit:

```text
d192bc1 Revert "test(giropops-status): introduce intentional CI failure"
```

Because the revert eliminated content differences between the experimental branch and main, a manual workflow run was used to validate recovery without relying on pull request path filters.

```bash
gh workflow run fase-4-cap-01.yml \
    --ref teste-ci-quebrado
```

All five jobs passed.

| Job | Result | Duration |
| --- | --- | ---: |
| Lint | Success | 19s |
| Python 3.12 | Success | 11s |
| Python 3.13 | Success | 11s |
| Python 3.14 | Success | 15s |
| Build + Trivy | Success | 31s |

Monitoring the run through GitHub CLI returned exit code 0.

Cumulative job duration was 87 seconds, compared with 125 seconds in the first healthy run.

Recovery demonstrated CI operation on the restored content. However, it was validated through `workflow_dispatch`, not a new `pull_request` event.

Equality between the recovered content and main was subsequently confirmed:

```bash
git diff --exit-code main d192bc1
```

Result:

```text
Diff - Exit code: 0
```

The pull request was closed without merging because there were no functional changes to incorporate.

The experimental branch was removed locally and remotely, and main remained intact and synchronized with the remote repository.

## 13. Results and traceability

All five GitHub Actions runs were preserved locally, including logs, metadata, and Trivy reports from the four successful runs.

| Experiment | Trigger | Expected | Observed |
| --- | --- | --- | --- |
| Initial implementation | Push | Success | Success |
| Cache validation | Manual | Success | Success |
| Badge publication | Push | Success | Success |
| Intentional failure | Pull Request | Failure | Failure |
| Recovery | Manual | Success | Success |

All five experiments exhibited the expected behavior.

### Consolidated indicators

| Indicator | Result |
| --- | --- |
| Distinct tests | 15 |
| Test/version combinations per healthy matrix | 45 |
| Python versions evaluated | 3 |
| HIGH findings remediated within filter scope | 7 of 7 |
| Distinct CVEs addressed | 3 |
| Expected experimental behaviors | 5 of 5 |
| Observed Build + Trivy reduction | 43.6% |
| Cumulative duration reduction from initial run to recovery | 30.4% |
| Main branch integrity | Preserved |

After final validation, the project was submitted to the official LINUXtips MESA assessment and passed all tests, according to the author's result.

## 14. Limitations and opportunities for improvement

The results must be interpreted within the experiment's boundaries.

| Aspect | Limitation or proposed improvement |
| --- | --- |
| Reproducibility | Pin base images by digest and control package upgrades |
| Security caching | Ensure periodic rebuilds rerun updates |
| Trivy policy | Also track vulnerabilities without available fixes |
| Remote security gate | Simulate a specific Trivy rejection in GitHub Actions |
| Main protection | Configure and validate required status checks |
| Path filters | Evaluate their interaction with required pull request checks |
| Recovery | Also test automatic recovery through a pull_request event |
| Distribution | Validate image publication and consumption through a registry |
| Supply chain | Extend SHA pinning to all Actions |
| Application | Evaluate a production-appropriate WSGI server |
| Performance | Benchmark with larger samples and controlled conditions |
| Portability | Reproduce the laboratory in other Linux environments |
| Evidence | Retain sanitized records beyond artifact retention |

A particularly important issue is the interaction between caching and security updates.

Reusing a layer containing `apk upgrade` can prevent new fixes from being incorporated into the image. `pull: true` alone does not guarantee that all RUN instructions are executed again.

Path filters also require attention when combined with required status checks. A workflow skipped by these filters may leave a required check pending, preventing a pull request from being merged. This interaction was not evaluated in the experiment.

The security experiments must also be distinguished: Trivy rejection was demonstrated locally, whereas the controlled GitHub Actions failure was triggered by an automated test.

Validating a security gate rejection directly in the remote environment remains a future extension of this work.

During the subsequent documentary review, sufficient independent historical records were not located for the local Python matrix, Rootless mode, HTTP 200 from the main endpoint, and the `/metrics` response. These original results remain author-reported observations. All four controls were subsequently reproduced and documented separately; see the following section and the reproduction record. A later reproduction does not replace original historical evidence.

These limitations do not invalidate the results. They define the scope of the conclusions and establish concrete opportunities for improvement.

## When the validation mechanism itself fails

![Three levels of reliability](diagrams/validation-reliability.svg)

[Subsequent reproduction record](evidence/functional/reproduction.md).

*Who validates the validator?*

During local reproduction, the build completed, but Python could not open `/app/app.py` (Errno 13). The application exited with code 2. Version 1.2 explicitly preserved permissions during extraction and checked readability as UID 1000. The health check, HTTP 200, and metrics checks passed, with execution and cleanup both returning zero. Earlier file modes were not recorded, so the failure cannot be attributed exclusively to umask.

In the recovery experiment, Trivy 0.70.0 returned zero and reported 15 targets with zero findings within the HIGH/CRITICAL scope with available fixes. The automation returned 1 because it required a total line absent from the table. Manual review confirmed the experimental control without altering the execution record. The scanner warned about third-party SBOMs and the absence of the Alpine version from its EOL list. The correction adopted JSON and subsequently passed the R05 integrated regression.

A successful build does not guarantee availability; failed automation does not necessarily mean that the evaluated system failed. Validation tools themselves must be validated.

The R05 integrated regression completed in 6 minutes and 35 seconds, with exit code 0 across all three stages. The Python matrix recorded 45 successful test/version combinations; functional regression, controlled failure, and recovery also passed. The JSON report contained two result groups, with 29 Alpine packages and 14 Python packages inventoried, and no HIGH/CRITICAL findings with available fixes. SHA-256 integrity checks verified 39 experimental records.

**Reliability is not the absence of failures, but the ability to detect, understand, and correct them, and to demonstrate recovery through verifiable evidence.**

---

## 15. Conclusion

Building a continuous integration pipeline involves more than arranging commands in a YAML file.

It requires understanding tool behavior, establishing acceptance criteria, investigating issues, and verifying that decisions produce the expected results.

In this case study, implementation was accompanied by compatibility testing, security scanning, vulnerability remediation, functional regression, performance observation, and controlled failure simulation.

The most relevant aspect was not the number of green indicators.

It was the ability to trigger a predictable failure, observe its consequences, confirm that dependent stages were skipped, and restore a healthy state without compromising main.

Pipeline reliability cannot be assumed from a successful run. It must be investigated through scenarios that reveal behavior, including under failure conditions.

A pipeline that works when everything is right is useful.

A pipeline whose behavior we understand when something goes wrong is one we are beginning to truly understand.

**Build. Break. Recover. Validate.**

---

## Appendix A — Experimental evidence

The links below point to the original runs, subject to repository availability and permissions. External checks during the review did not confirm access to the five runs or the pull request; this does not establish that the links are invalid. Results were analyzed from locally preserved records.

| Experiment | Evidence |
| --- | --- |
| Initial implementation | [Run 47707556028](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47707556028) |
| Cache validation | [Run 47708370154](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47708370154) |
| Badge publication | [Run 47708810428](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47708810428) |
| Intentional failure | [Run 47709447268](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47709447268) |
| Recovery | [Run 47709832255](https://github.com/wellingt0n-0liveira/linuxtips-workspace/actions/runs/47709832255) |
| Experimental pull request | [PR #1](https://github.com/wellingt0n-0liveira/linuxtips-workspace/pull/1) |

### Inventory of preserved evidence

- Five GitHub Actions execution logs.
- Five JSON files containing execution metadata.
- Four Trivy reports from remote CI.
- Two Trivy reports from local scans.
- Two Docker images exported as TAR archives.
- Consolidated local validation report.
- Final validation report.
- Record of the evidence preservation operation.

Local preservation of these files was completed successfully. The review identified 19 candidate textual evidence files, five of which underwent selective sanitization. The originals were preserved.

The publication strategy follows data minimization: complete logs, TAR images, and internal reports remain private. Only necessary technical extracts and selected reports will be made available after specific review. Extracts are not equivalent to complete files. Automated auditing does not guarantee the absence of sensitive information.

## Appendix B — Git history

| Commit | Purpose |
| --- | --- |
| [`b095ebf`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/b095ebff7b4ef1040ea02d2bdead13462efe0f8b) | CI implementation and remediation |
| [`4cab9c0`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe) | Badge publication |
| [`f4a71d0`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/f4a71d0cefe6b5e062bdd86b08a7f825d2750829) | Introduction of controlled failure |
| [`d192bc1`](https://github.com/wellingt0n-0liveira/linuxtips-workspace/commit/d192bc10104e07c4132c5628e01a11e50804cb61) | Revert of the experimental change |

The last two commits belonged to the experimental branch and were not merged into main.

The final commit submitted for assessment was:

```text
4cab9c0ca744704ebe85c7c2ce671bd83dc1fdfe
```

## Technical references

- [GitHub Actions](https://docs.github.com/en/actions)
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [Docker Rootless](https://docs.docker.com/engine/security/rootless/)
- [Docker Build Cache](https://docs.docker.com/build/cache/)
- [Trivy](https://trivy.dev/)
- [Pytest](https://docs.pytest.org/)
- [Flake8](https://flake8.pycqa.org/)
- [Hadolint](https://github.com/hadolint/hadolint)
- [Actionlint](https://github.com/rhysd/actionlint)
- [Git revert](https://git-scm.com/docs/git-revert)
- [LINUXtips](https://linuxtips.io/)
- [Docker — cache invalidation](https://docs.docker.com/build/cache/invalidation/)
- [Docker — GitHub Actions cache backend](https://docs.docker.com/build/cache/backends/gha/)
- [Trivy 0.70 — vulnerability filtering](https://trivy.dev/docs/v0.70/configuration/filtering/)
- [Pytest — exit codes](https://docs.pytest.org/en/stable/reference/exit-codes.html)
- [GitHub Actions — secure use](https://docs.github.com/en/actions/reference/security/secure-use)
- [Hadolint 2.14.0](https://github.com/hadolint/hadolint/releases/tag/v2.14.0)
- [Actionlint 1.7.12](https://github.com/rhysd/actionlint/releases/tag/v1.7.12)
- [Pytest 9.2.0](https://pypi.org/project/pytest/9.2.0/)
- [Flake8 7.5.0](https://pypi.org/project/flake8/7.5.0/)
- [Trivy 0.70.0](https://github.com/aquasecurity/trivy/releases/tag/v0.70.0)

## Credits and transparency

This case study originated from a challenge in the LINUXtips DevOps Professional training program.

The original application and training materials belong to their respective authors. The analyses, validations, additional experiments, and technical decisions documented here represent the development of this case study.

The work was developed collaboratively with ChatGPT, used as a partner for planning, technical guidance, review, and editorial organization.

The commands, experiments, and validations were executed by the author in a real environment. The reported results were obtained from the corresponding experimental evidence.
