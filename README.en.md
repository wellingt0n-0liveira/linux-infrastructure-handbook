
# Linux Infrastructure Handbook

**Linux | Infrastructure | Automation | DevOps | SRE**

![Linux](https://img.shields.io/badge/Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-EE0000?style=flat-square&logo=ansible&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white)
![Git](https://img.shields.io/badge/Git-F05032?style=flat-square&logo=git&logoColor=white)

[Português (Brasil)](README.md) | **English**

---

## About the Project

The Linux Infrastructure Handbook is a personal technical documentation project focused on Linux system administration, infrastructure, automation, and DevOps and SRE practices.

This repository was created to organize knowledge gained through my professional experience, technical studies, and hands-on laboratory work.

Rather than simply collecting commands, the goal is to document technical problems, understand their root causes, present solutions, and demonstrate how to validate the results.

Content will be developed incrementally, with an emphasis on practical applications, troubleshooting, and reproducible environments.

## Objectives

- Strengthen knowledge of system administration and infrastructure.
- Document technical procedures and troubleshooting solutions.
- Develop automation scripts and tools.
- Build reproducible lab environments.
- Explore DevOps, SRE, and security best practices.
- Share knowledge with the technology community.

## Technical Scope

The project covers the following technical areas:

| Area | Technologies and Topics |
| :--- | :--- |
| Linux | System administration, services, and troubleshooting |
| Networking | TCP/IP, DNS, routing, and network diagnostics |
| Automation | Bash, Python, and Ansible |
| Containers | Docker and Podman |
| Orchestration | Kubernetes |
| Infrastructure as Code | Terraform |
| Cloud Computing | AWS |
| Virtualization | Proxmox VE, KVM, and LXC |
| Observability | Zabbix and Grafana |
| Security | System hardening and infrastructure security |
| CI/CD | Git and GitHub Actions |

## Table of Contents

### DevOps & CI/CD

- [Beyond the Green Pipeline: When Passing Tests Is Not Enough](articles/devops/ci-cd/beyond-the-green-pipeline) — **Published**

### Containers & Docker

- [Build Cache Behavior and Invalidation in Docker BuildKit](technical-insights/docker/cache-invalidation) — **Published**

### Linux & Networking

- Linux Network Diagnostics with iproute2 — *In development*

New content will be added as it is developed, reviewed, and validated.

## Repository Structure

The project structure grows modularly as new studies and labs are validated:

```text
linux-infrastructure-handbook/
├── README.md
├── README.en.md
├── LICENSE
├── .gitignore
├── articles/
│   └── devops/
│       └── ci-cd/
│           └── beyond-the-green-pipeline/
└── technical-insights/
    └── docker/
        └── cache-invalidation/
```

Labs, scripts, visual assets, and automation workflows will be introduced as the project evolves.

## Methodology

Content development follows these principles:

- Provide context for each technical problem.
- Identify the environment and tools being used.
- Document commands and implementation procedures.
- Validate procedures in a lab environment whenever applicable.
- Record actual test results.
- Identify potential failures and limitations.
- Consult official documentation and reliable technical references.

Illustrative examples will be clearly identified and distinguished from actual test results.

## Development Environment

This project is developed and maintained in a dedicated Linux environment using:

- Proxmox VE
- Linux Containers (LXC)
- Ubuntu Server
- Bash
- Git and GitHub
- GitHub CLI
- Python
- Vim
- ShellCheck
- jq

Repository operations are performed primarily through the command line using SSH authentication.

## About the Author

**Wellington F. Oliveira**

Infrastructure Analyst working with Windows and Linux environments, focused on developing expertise in automation, virtualization, monitoring, security, and infrastructure engineering.

My current studies and technical projects focus on SysOps, DevOps, and Site Reliability Engineering (SRE) practices.

This repository reflects my ongoing technical development and commitment to continuous learning and knowledge sharing.

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/wellington-f-oliveira/)
[![GitHub](https://img.shields.io/badge/GitHub-181717?style=flat-square&logo=github&logoColor=white)](https://github.com/wellingt0n-0liveira)

---

A personal technical documentation project under continuous development.
