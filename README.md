
# Linux Infrastructure Handbook

**Linux | Infrastructure | Automation | DevOps | SRE**

![Linux](https://img.shields.io/badge/Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-EE0000?style=flat-square&logo=ansible&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white)
![Git](https://img.shields.io/badge/Git-F05032?style=flat-square&logo=git&logoColor=white)

**Português (Brasil)** | [English](README.en.md)

---

## Sobre o projeto

O Linux Infrastructure Handbook é um projeto pessoal de documentação técnica voltado à administração de sistemas Linux, infraestrutura, automação e práticas de DevOps e SRE.

Este repositório nasceu da necessidade de organizar conhecimentos adquiridos durante minha trajetória profissional, estudos e experiências em laboratório.

A proposta não é simplesmente reunir comandos, mas documentar problemas, compreender suas causas, apresentar soluções e demonstrar como validar os resultados.

O conteúdo será desenvolvido progressivamente, com foco em aplicações práticas, troubleshooting e ambientes reproduzíveis.

## Objetivos

- Consolidar conhecimentos em administração de sistemas e infraestrutura.
- Documentar procedimentos técnicos e soluções de problemas.
- Desenvolver scripts e ferramentas de automação.
- Construir laboratórios reproduzíveis.
- Explorar boas práticas de DevOps, SRE e segurança.
- Compartilhar conhecimento com a comunidade de tecnologia.

## Áreas de conhecimento

O projeto tem como escopo as seguintes áreas:

| Área | Tecnologias e assuntos |
| :--- | :--- |
| Linux | Administração de sistemas, serviços e troubleshooting |
| Networking | TCP/IP, DNS, roteamento e diagnóstico de redes |
| Automation | Bash, Python e Ansible |
| Containers | Docker e Podman |
| Orchestration | Kubernetes |
| Infrastructure as Code | Terraform |
| Cloud Computing | AWS |
| Virtualization | Proxmox VE, KVM e LXC |
| Observability | Zabbix e Grafana |
| Security | Hardening e segurança de infraestrutura |
| CI/CD | Git e GitHub Actions |

## Índice de conteúdo

### DevOps & CI/CD

- [Além do pipeline verde: quando passar nos testes não é suficiente](articles/devops/ci-cd/beyond-the-green-pipeline) — **Publicado**

### Containers & Docker

- [Comportamento do cache de build e invalidação no Docker BuildKit](technical-insights/docker/cache-invalidation) — **Publicado**

### Linux & Networking

- Diagnóstico de redes Linux com iproute2 — *Em desenvolvimento*

Novos conteúdos serão adicionados conforme forem desenvolvidos, revisados e validados.

## Organização do repositório

A estrutura do projeto cresce de forma modular conforme novos estudos e laboratórios são validados:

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

Laboratórios, scripts, recursos visuais e workflows de automação serão incorporados conforme a evolução do projeto.

## Metodologia

A produção do conteúdo segue os seguintes princípios:

- Contextualização do problema técnico.
- Identificação do ambiente e das ferramentas utilizadas.
- Documentação dos comandos e procedimentos.
- Validação prática em laboratório, sempre que aplicável.
- Registro dos resultados obtidos.
- Identificação de possíveis falhas e limitações.
- Consulta à documentação oficial e referências técnicas.

Exemplos ilustrativos serão identificados como tal e diferenciados dos resultados obtidos em testes reais.

## Ambiente de desenvolvimento

O desenvolvimento e a manutenção deste projeto são realizados em um ambiente Linux dedicado, utilizando:

- Proxmox VE
- Linux Containers (LXC)
- Ubuntu Server
- Bash
- Git e GitHub
- GitHub CLI
- Python
- Vim
- ShellCheck
- jq

A interação com o repositório é realizada prioritariamente pelo terminal, utilizando autenticação SSH.

## Sobre o autor

**Wellington F. Oliveira**

Analista de Infraestrutura com atuação em ambientes Windows e Linux, dedicado ao desenvolvimento de competências em automação, virtualização, monitoramento, segurança e engenharia de infraestrutura.

Atualmente, direciono meus estudos e projetos para práticas de SysOps, DevOps e Site Reliability Engineering (SRE).

Este repositório representa parte da minha evolução técnica e do meu compromisso com o aprendizado contínuo e o compartilhamento de conhecimento.

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/wellington-f-oliveira/)
[![GitHub](https://img.shields.io/badge/GitHub-181717?style=flat-square&logo=github&logoColor=white)](https://github.com/wellingt0n-0liveira)

---

Projeto pessoal de documentação técnica em evolução contínua.
