<p align="center">
  <img src="assets/basilica-ex-machina.png" alt="Basilica Ex Machina" width="810" />
</p>


# Basilica Ex Machina

> *«O código é o produto residual da teoria da construção do projeto.»*  
> — frase adaptada de Peter Naur

Compilado de **skills**, **rules**, **agents** e **boilerplates** para iniciar um projeto com o **Claude Code**, o **Cursor** ou o **OpenCode** já orientado por convenções, guardrails e fluxos de trabalho repetíveis.

Não é uma aplicação executável: é o núcleo de uma construção guiada pelo próprio projeto — docs do humano, especs derivadas pela IA e código derivado de ambos.

| IDE / CLI | Pasta do kit | Extensão das rules |
|-----------|--------------|--------------------|
| **Claude Code** | `.claude/` | `.md` |
| **Cursor** | `.cursor/` | `.mdc` |
| **OpenCode** | `.opencode/` + `AGENTS.md` na raiz | `.md` |

O conteúdo (skills, agents, regras) é o mesmo nos três hosts; muda o caminho, a extensão das rules e a forma como cada host as carrega. O OpenCode lê o `AGENTS.md` da raiz como ponto de entrada, regista as rules sempre ativas em `.opencode/opencode.jsonc` (`instructions`) e guarda cada sub-agente no seu próprio ficheiro em `.opencode/agents/`.

**Repositório:** [BrunoMartino/Basilica-Ex-Machina](https://github.com/BrunoMartino/Basilica-Ex-Machina)

[English](README-ENG.md)

## O que inclui

O toolkit organiza a construção **à volta do projeto como núcleo**: o humano escreve a teoria do projeto em `docs/` (com o harness em `docs/harness/`), o Graphify mantém o grafo do código em `graphify-out/`, a IA deriva dessa teoria as especificações em `especs/` (design docs, waves, fases Red/Green, handoffs, reports) e só então gera código, banco, APIs e testes a partir de `docs/harness/` + `especs/`. Skills, rules e agents são as ferramentas; o núcleo é sempre o projeto.

### Agents (`.claude/agents/`, `.cursor/agents/` ou `.opencode/agents/`)

O `inventore` (ideação) e a tríade de construção — invocados **só pelo utilizador**, como thread principal (Claude Code: `claude --agent <nome>`; Cursor: como agente principal; OpenCode: o seletor de agentes ou `opencode run --agent <nome>`), para poderem lançar sub-agentes em paralelo:

| Agent | Função |
|-------|--------|
| `inventore` | Ideação, a montante da tríade: opera a skill `scuola` para transformar um conceito cru num Schizzo pesquisado e posto à prova (`especs/scuola/<nomeProjeto>Schizzo.md`) — clarifica o problema com o utilizador, lança sub-agentes "astrolabio" para a pesquisa na web (evidência de comunidade sobretudo em Reddit, Substack e Medium) e sub-agentes "avversario" para a revisão adversarial pelas 7 lentes, e refina até a ideia sobreviver. Não escreve specs, código nem docs harness |
| `scultore` | Orquestrador de waves: lê `especs/design-docs/implementation.md` e executa cada wave — Red com `tester`, Green com `design-patterns-coder` — para as camadas **DB e Backend**, com sub-agentes "cinzel" por lane em paralelo. Nunca escreve frontend: entrega essa camada ao Pittore por handoff manual (`especs/tdd/wave{N}/`) |
| `pittore` | Frontend e acabamento: `/cast` (design system existente) ou `/paint` (design system novo) com sub-agentes "brush" sobre a skill `amaterasu`; mantém o Graphify actualizado, gera o fluxograma com `sistina-arch`, verifica performance e compatibilidade (Chrome/Safari/Firefox) e audita o código contra o harness, sinalizando correcções de backend ao Scultore |
| `ingegnere` | Qualidade e segurança: detecta o stack, instala a toolchain de análise estática (format, static, dead code, complexidade ciclomática/cognitiva, segurança, duplicação) com Lefthook a correr o mesmo Quality Run, lê só as falhas do relatório SARIF/JSON e corrige em loop até o gate passar — sem quebrar a arquitectura nem os padrões de design. Lança sub-agentes "squadra" para as auditorias `controspia` e `coupling-analizer` |

Os sub-agentes são lançados só pelo agente pai, nunca pelo utilizador. No Claude Code e no Cursor o pai lança-os como sub-agentes general-purpose a partir das suas próprias instruções; no OpenCode cada um é um ficheiro em `.opencode/agents/`:

| Sub-agente | Pai | Trabalho |
|------------|-----|----------|
| `astrolabio` | `inventore` | Pesquisa na web sobre um ângulo do Schizzo |
| `avversario` | `inventore` | Revisão adversarial do Schizzo por uma lente, em contexto limpo |
| `cinzel` | `scultore` | Uma lane de uma wave numa fase (Red ou Green), só DB/Backend |
| `brush` | `pittore` | Uma área independente do frontend, em modo `/cast` ou `/paint` |
| `canva` | `pittore` | Performance em runtime e compatibilidade Chrome/Safari/Firefox do frontend alterado |
| `scribe` | `pittore` | Corre a `legacy-explainer` em modo update para o `graphify-out/` corresponder ao código depois de uma passagem de frontend |
| `squadra` | `ingegnere` | Uma auditoria (`controspia` ou `coupling-analizer`) sobre um scope, só findings |

### Como usar a tríade em projetos longos

**Preparação (uma vez):**

1. Gere o harness com `harness-create` (greenfield) ou `legacy-explainer` (brownfield), incluindo um `docs/harness/features/feature-{name}.md` por feature.
2. Gere o grafo com `legacy-explainer` (`graphify-out/`).
3. Invoque `design-docs-creator` para **cada feature listada** — um TDD por feature em `especs/design-docs/`. Com mais de uma feature, a skill gera também `especs/design-docs/implementation.md` com as **waves**.

**Como as waves são montadas:** uma wave é um conjunto de features que agentes independentes podem implementar **em paralelo** — sem escritas nos mesmos ficheiros, módulos ou tabelas e sem depender de artefactos de outra feature da mesma wave. Qualquer dependência (schema, contrato de API, módulo partilhado, migração) empurra a feature para uma wave posterior. Cada feature é uma **lane** com os paths que pode tocar; as waves são sequenciais (a N+1 só começa com a N integrada e verde).

**Fluxo recomendado — projeto inteiro:**

1. `scultore` em modo `backend-first` — todo o DB/Backend de todas as waves, sem parar entre elas.
2. `pittore` — todo o frontend e o acabamento a partir dos handoffs; os sinais de backend voltam ao Scultore, que os corrige e fecha o gate final.
3. `ingegnere` — segurança e qualidade de código sobre o repositório inteiro.

**Fluxo por wave:** em modo `per-wave` (default), cada wave passa por Scultore (DB/Backend) → Pittore (Frontend) → Scultore (gate de saída) antes da seguinte; o `ingegnere` pode correr no fim de cada wave com o scope `especs/tdd/wave{N}/`.

**Tarefas avulsas:** cada agente também pode ser chamado individualmente, fora da `implementation.md` — o Pittore para um redesign (`/cast`, `/paint`), um fluxograma ou uma auditoria; o Ingegnere para um conjunto de paths ou o repositório inteiro; o Scultore para uma wave específica que o utilizador nomeie.


### Skills (`.claude/skills/`, `.cursor/skills/` ou `.opencode/skills/`)

Instruções especializadas que o agente pode invocar em tarefas concretas:

| Skill | Função |
|-------|--------|
| `scuola` | Ideação antes do harness de features: perguntas abertas, pesquisa na web, revisão adversarial por 7 lentes em contextos limpos e refinamento; compila tudo o que foi perguntado, pesquisado, debatido e decidido, mais o desenho Mermaid do projeto, em `especs/scuola/<nomeProjeto>Schizzo.md`. Operada pelo `inventore` |
| `harness-create` | Cria os docs harness interactivamente (perguntas só para o que falta) e instala a rule `all-for-harness` |
| `tester` | TDD: testes a falhar primeiro, depois código mínimo; triangulação em 4 eixos (happy, boundary, negative, adversarial); handoff Green em `especs/tdd/fase{N}.md` + `fase{N}Task.md` |
| `design-patterns-coder` | Padrões GoF só a partir da documentação do desenvolvedor (docs-mcp `gof-design-patterns`; fallback no GitHub); composição sobre herança |
| `code-commenter` | Comentários e documentação em bloco para lógica não trivial |
| `design-docs-creator` | TDD técnico: specs, RFCs e propostas de arquitetura via descoberta interactiva; fases de implementação em Red/Green |
| `coupling-analizer` | Análise de acoplamento entre módulos (força, distância, volatilidade) |
| `babylon-gardens` | Toolchain de análise estática na máquina (PATH, nunca dependência do projeto) + Lefthook para Go, Python, TypeScript/JavaScript, PHP e C#; Quality Run check-only (`check.sh`) com relatório só de falhas em `.quality/report.json`. Usada pelo `ingegnere` |
| `legacy-explainer` | Graphify: explica codebase legado E regenera/actualiza o grafo (`graphify-out/`); preenche os docs harness |
| `sistina-arch` | Companion do Graphify: página de arquitetura legível — mapa do sistema em camadas, fluxos reais passo a passo, zooms por módulo, hotspots, anomalias e censo de ficheiros gerado; diagramas pequenos (≤ 12 nós) com painel de detalhe; estilo e build via `abbelire` |
| `abbelire` | Estilo da casa para artifacts de report e documentação sobre a `amaterasu-paint`: tokens, tipografia, esqueleto e entrega fixos, widgets variam com o conteúdo; o script de build injeta o stylesheet e rejeita estilos fora do sistema |
| `get-that-task` | Consulta Jira: issues abertas do utilizador e não atribuídas |
| `get-my-tools` | Inventaria e instala skills, rules e docs deste toolkit no projeto actual (útil em dev containers) |
| `wordpress-developer` | Scan e mitigação das vulnerabilidades comuns de WordPress via tema local (xmlrpc, feeds, comentários, CORS, …) |
| `shopify-developer` | Referência completa de desenvolvimento Shopify (Liquid, temas OS 2.0, GraphQL, Hydrogen, Functions) |
| `learn-live-canvas` | Docs e hooks de LiveCanvas + Picostrap 5 a partir de cache local sincronizada |
| `node-express-project` | Scaffold Node+Express+TS (npm/bun, Zod, Prisma/Drizzle, paralelismo, ESM, Vitest) |
| `node-fastify-project` | Scaffold Node+Fastify+TS (npm/bun, Zod, Prisma/Drizzle, paralelismo, ESM, Vitest) |
| `nest-project` | Scaffold NestJS optimizado (SWC/Vite, validadores, Prisma/Drizzle, segurança, Jest) |
| `laravel-project` | Instalação Laravel optimizada com API (Sanctum), Eloquent, FormRequests, PHPUnit e strict types (Larastan) |
| `django-project` | Django API (DRF) ou monolito com Vue; pytest, Pydantic, SQLAlchemy, pandas/numpy opcionais |
| `django-fastapi-project` | Django + FastAPI montados no mesmo ASGI; pytest, Pydantic, SQLAlchemy |
| `make-etl-project` | Projeto ETL Python (SQLAlchemy, pandas, numpy) com bancos source/target e pytest por estágio E/T/L |
| `create-minio-docker` | Gera MinIO (Dockerfile + docker-compose) e `install.md` para deploy no Coolify (API/Console, buckets, credenciais) |
| `database-postgres-mcp` | Instala o MCP-explorer-for-Postgress e regista-o na config MCP do agente |
| `build-a-castle` | Instala localmente o MCP Coolify [Ingeniarius-Castellorum](https://github.com/BrunoMartino/Ingeniarius-Castellorum); no fim lista as vars do `.env` a preencher |
| `build-a-library` | Instala localmente o MCP [Michelangelo-Dev-Inks](https://github.com/BrunoMartino/Michelangelo-Dev-Inks) (RAG de documentação em SQLite/FTS5) e regista-o como `docs-mcp` para os modelos |
| `statera-quaderno` | Instala localmente o MCP [Statera-Quaderno-MCP](https://github.com/BrunoMartino/Statera-Quaderno-MCP) (conteúdo e cupons WordPress + WooCommerce), um servidor por loja; no fim lista as vars do `.env` a preencher |
| `build-a-chapel` | Troca o projeto deste kit generalista pelo kit de uma chapel (registo de chapels; Caporalli-Chapel é a única entrada hoje): copia as árvores `.claude/`, `.cursor/` e `.opencode/` da chapel e retira as rules e skills generalistas que ela substitui; retirar o quality gate exige confirmação explícita do utilizador |
| `build-a-workshop` | Instala um workshop — um layout da app desktop Herdr com o seu mod e tema (L'Officina / `officina-mod` é a única entrada hoje) — na máquina, ou actualiza-o no lugar; nada é escrito no projeto |

Cada skill vive numa pasta com `SKILL.md` (e, quando aplicável, `examples.md`).

### Amaterasu — creative UI (`.claude/skills/amaterasu/`, `.cursor/skills/amaterasu/` ou `.opencode/skills/amaterasu/`)

Port caveman (tokens mínimos) do plugin genjutsu, presente nos três kits. Invocação explícita; módulos internos em `_jutsu/` (não são slash skills).

| Skill | Função |
|-------|--------|
| `amaterasu-cast` | Motion / micro-interações: scan do stack, design brief (cores/fonts), tese de interação, implementação, audit rápido |
| `amaterasu-paint` | Universo visual completo: brainstorm, teses, `MASTER.md`, implementação página a página, audit completo |
| `amaterasu-sugoi` | Sites cinematográficos: hero em vídeo guiado pelo scroll (sequência de imagens em canvas com GSAP ScrollTrigger), secções com imagens fundidas no fundo, WhatsApp flutuante, formulário de contacto; detecta o stack e reaproveita assets, design tokens e handlers de formulário existentes |

Extras face ao upstream: Tailwind **e** Bootstrap; brief de primary/secondary/tertiary/success/danger/warning + fonts (self-host woff2 por defeito, CDN só a pedido); breakpoints do framework + container `max-width: 1920px` centrado; CLI Go em `_jutsu/ui-ux-pro-max/cli` (`search`, `design-system`, `audit`).

### Controspia — bloco de segurança (`.claude/skills/controspia/`, `.cursor/skills/controspia/` ou `.opencode/skills/controspia/`)

Skills de cibersegurança agrupadas num bloco próprio, com **README dedicado** ([PT](.claude/skills/controspia/README.md) · [EN](.claude/skills/controspia/README-ENG.md); o mesmo ficheiro nos três kits) que explica cada skill, quando usar e quando não usar:

| Skill | Função |
|-------|--------|
| `owasp-audit` | Auditoria de código pelo OWASP Top 10 (2021), A01–A10, com verificação de correcções em runtime |
| `api-audit` | OWASP API Security Top 10 (2023) endpoint a endpoint (REST, GraphQL, RPC): BOLA, BFLA, mass assignment, SSRF |
| `container-audit` | Dockerfile, Helm/Kustomize, manifests Kubernetes e runtime: privilégios, segredos, PSS, network policies, RBAC |
| `incident-triage` | Resposta a incidentes (NIST SP 800-61): classificação, contenção, preservação de prova, IOCs |
| `finding-triage` | Um finding → disposição defensável (Fixed / Deferred / Accepted Risk) com plano de mitigação ou risco aceite |
| `offensive/recon` | Enumeração de superfície de ataque (passiva e activa) em alvos autorizados |
| `offensive/osint-recon` | Inteligência de fontes abertas: infraestrutura, organização, e-mails, documentos, threat intel |
| `offensive/web-pentest` | Pentest web black-box / grey-box em 9 fases (Burp Suite / OWASP ZAP) |
| `offensive/red-legio` | Engajamento de red team autorizado: RoE, assumed breach, emulação ATT&CK, deconflicção, debrief |
| `report/security-comms` | Traduz trabalho de segurança para board, executivos, engenharia, clientes, legal |

As skills em `offensive/` **exigem autorização explícita do alvo** — `recon`, `web-pentest` e `red-legio` abrem com verificação de autorização e recusam alvos ambíguos; a `osint-recon` abre com uma verificação de ética. Origem: [briiirussell/cybersecurity-skills](https://github.com/briiirussell/cybersecurity-skills) (MIT), com selecção parcial e `red-team-engagement` renomeada para `red-legio`.

### Rules

Regras que orientam o comportamento do agente — oito sempre ativas e três condicionais (assinaladas abaixo), que só vinculam no alvo correspondente:

| Claude Code | Cursor | OpenCode |
|-------------|--------|----------|
| `.claude/rules/*.md` | `.cursor/rules/*.mdc` | `.opencode/rules/*.md` — as sempre ativas registadas em `.opencode/opencode.jsonc` (`instructions`), as condicionais lidas a pedido como o `AGENTS.md` prescreve |

- **`all-for-harness`** — os docs em `docs/harness/` são vinculativos: o agente lê-os antes de alterações de arquitetura, testes, deploy, domínio ou features, segue-os em caso de conflito com "best practices" genéricas e aplica o fluxo obrigatório docs → código → graphify. Gate de features: nenhuma feature nova sem `docs/harness/features/feature-{name}.md` com as 4 respostas do utilizador. É instalada junto com os docs pela skill `harness-create`.
- **`graphify-first`** — antes de inferir arquitectura/fluxos/dependências, consultar o Graphify (`graphify-out/`) primeiro; se indisponível, perguntar ao utilizador.
- **`persisted-tester`** — testes já existentes no repositório não podem ser removidos nem alterados pelo agente; cobrir mudanças com testes novos e avisar o utilizador dos obsoletos.
- **`babylon-gate`** — nenhum modelo, agente ou sub-agente tem autoridade para sobrescrever, contornar ou alterar o gate (`babylon-gardens`: `lefthook.yml`, hooks, `scripts/quality/*`, `quality-baseline.json`, configs das tools, `--no-verify`, supressões inline, thresholds). Só o utilizador, com pedido explícito; o pedido é registado como violação em `docs/harness/forbidden_patterns.md` (`## Babylon Gate violations`) e commitado antes de ser executado.
- **`less-talk`** — proíbe explicações não pedidas, extras de escopo e desperdício de tokens em modo Agent/Ask; modo Plan mantém profundidade.
- **`dont-write-env`** — nunca editar `.env`; apenas `.env.example`.
- **`python-uv-package-manager`** *(condicional — alvos Python)* — em projetos Python, usar sempre `uv` (`uv add` / `uv run` / `uv sync`); proíbe pip/poetry/conda.
- **`api-pydantic-schemas`** *(condicional — alvos Python)* — endpoints de API com schemas Pydantic explícitos de request/response; sem `dict`/`Any` crus.
- **`enforces-english`** — skills, harness docs, docs, agents, design docs e fases TDD (`especs/tdd/…`) escrevem-se em **inglês**, mesmo que o pedido esteja noutra língua (excepto quotes/identificadores verbatim).
- **`llm-payloads-toon`** — dados enviados a LLMs em formato TOON; sem excepção.
- **`nest-conventions`** *(condicional — alvos Nest)* — arquitectura Nest AI-First (DI explícita, feature-first, Import First); activa em alvos Nest; em conflito com MVC genérico no alvo Nest, esta rule vence. Referenciada por `nest-project` / `harness-create` / `legacy-explainer`.

### Harness docs — boilerplate (`docs/harness/`)

Templates para definir as regras do projeto. Copie cada ficheiro `*_template.md`, remova o sufixo `_template` e preencha para o seu contexto:

| Template | Documento final | Conteúdo |
|----------|-----------------|----------|
| `architeture_rules_template.md` | `architecture_rules.md` | Estilo arquitetural (MVC por defeito), módulos, padrões permitidos |
| `code_conventions/{stack}_template.md` | `code_conventions.md` | Um único ficheiro para o projeto todo, escolhido pela stack detectada no código (greenfield sem código: AskQuestion com os ficheiros da pasta), sempre com 7 pilares — Formatting, Naming, Errors, Structure, Interfaces, Tests, Quality and Static Analysis. Templates opinativos: `go_template.md` (Effective Go + Google Style) e `csharp_template.md` (convenções de código C# da Microsoft + design guidelines do .NET); `generic_template.md` como fallback para stacks sem template (TS, PHP e Python em breve) |
| `forbidden_patterns_template.md` | `forbidden_patterns.md` | Anti-padrões e arquiteturas proibidas por defeito |
| `testing_expectations_template.md` | `testing_expectation.md` | Expectativas de testes e cobertura |
| `deployment_rules_template.md` | `deployment_rules.md` | Regras de deploy e ambientes |
| `domain_invariants_template.md` | `domain_invariantes.md` | Invariantes e regras de negócio |
| `operational_constraints_template.md` | `operational_constraints.md` | Limites operacionais (SLA, quotas, etc.) |
| `features_template.md` | `features/feature-{name}.md` | Um ficheiro por feature: descrição, problema, solução + trade-offs, exemplo/contexto (4 respostas do utilizador); relações entre features |

Estes documentos são a **fonte de verdade** que skills como `tester` e `design-patterns-coder` referenciam antes de implementar. Toda a documentação gerada pela IA (design docs, `implementation.md`, TDD, waves, fases Red/Green, handoffs, reports) vive em `especs/` e deriva sempre de `docs/`; `docs/` fica só com o que o humano escreve. Código, banco, testes e restantes artefactos derivam de `docs/harness/` + `especs/`; o resto de `docs/` só é consultado quando a espec não chega ou o utilizador pede.

### Outros boilerplates

- **`especs/tdd/`** — criado pela skill `tester` durante Red: `fase{N}.md` (plano Green) e `fase{N}Task.md` (checklist).

## Como usar (Claude Code)

1. **Copie** para o repositório de destino:
   - `.claude/skills/`
   - `.claude/rules/`
   - `.claude/agents/` (opcional)
   - `docs/harness/*_template.md` e `docs/harness/code_conventions/*_template.md`

   **Alternativa (dev container / sem clone local):** invoque a skill `get-my-tools` no Claude Code para listar e instalar itens a partir do GitHub.

2. **Materialize os harness docs**: invoque `harness-create` (greenfield — faz perguntas e gera cada doc a partir dos templates, incluindo `features/`, instalando a rule `all-for-harness`), ou renomeie e preencha os templates manualmente.

3. **Ajuste** skills e rules ao stack do projeto (Jira, npm, Graphify, uv/Python, etc.) — muitas skills assumem integrações MCP (Atlassian, docs-mcp, etc.).

4. **Opcional — projeto legado**: invoque `legacy-explainer` para gerar documentação inicial a partir do código existente.

5. **Opcional — decisões de arquitectura**: invoque `design-docs-creator` antes de features significativas; use `coupling-analizer` para avaliar acoplamento; use `design-patterns-coder` na implementação Green quando houver padrões GoF.

6. **TDD**: peça explicitamente fase **Red** ou **Green** (ou ambas); o `scultore` executa-as por wave — Red com `tester`, Green com `design-patterns-coder`.

7. **Mantenha** `docs/harness/` e o grafo actualizados quando mudar código, arquitetura ou regras de domínio — invoque `legacy-explainer` após alterações relevantes; as rules `all-for-harness` e `graphify-first` dependem disso.

## Como usar (Cursor)

Mesmos passos, trocando `.claude/` por `.cursor/` e rules `.md` por `.mdc`. A skill `get-my-tools` do lado Cursor instala sob `.cursor/`.

## Como usar (OpenCode)

Mesmos passos, trocando `.claude/` por `.opencode/` e copiando mais dois ficheiros: `.opencode/opencode.jsonc` (regista as rules sempre ativas) e o `AGENTS.md` da raiz (ponto de entrada do OpenCode: o mapa de rules, harness, agents e skills). Inicie um agente pelo seletor de agentes ou com `opencode run --agent <nome>`. No OpenCode, a skill `get-my-tools` instala sob `.opencode/`.

## Estrutura do repositório

```
.
├── .claude/                 # Kit Claude Code
│   ├── agents/              # inventore, scultore, pittore, ingegnere
│   ├── rules/               # *.md
│   └── skills/
│       ├── amaterasu/       # cast/, paint/, sugoi/ + módulos _jutsu/
│       └── controspia/      # Bloco de segurança (+ offensive/, report/)
├── .cursor/                 # Kit Cursor (espelho)
│   ├── agents/
│   ├── rules/               # *.mdc
│   └── skills/
├── .opencode/               # Kit OpenCode (espelho)
│   ├── agents/              # os quatro agents + um ficheiro por sub-agente
│   ├── rules/               # *.md
│   ├── skills/
│   └── opencode.jsonc       # regista as rules sempre ativas
├── AGENTS.md                # Ponto de entrada do OpenCode
├── assets/                  # Imagem do README
├── docs/                    # Escrito pelo humano
│   └── harness/             # Templates (incl. code_conventions/ e features)
├── README.md                # Português
└── README-ENG.md            # Inglês
```

`especs/` (gerado pela IA: design docs, waves, fases, handoffs, reports) não faz parte deste repositório: as skills e os agents criam-na no projeto de destino.

A pasta `drafts/` contém rascunhos em elaboração e **não** faz parte do kit estável (está no `.gitignore`).

## Princípios

- **MVC simples por defeito** — sem DDD, Clean/Hexagonal ou CQRS global salvo pedido explícito (ver `forbidden_patterns`).
- **Documentação antes de mudanças estruturais** — o agente lê harness docs, não inventa regras; features exigem as 4 respostas do utilizador.
- **Padrões GoF só da doc do projecto** — via `design-patterns-coder` / docs-mcp, nunca da memória do modelo.
- **Skills com escopo fechado** — cada uma cobre um fluxo (TDD, padrões, auditoria, quality gate, Jira, …).
- **Boilerplate editável** — templates genéricos; o projeto concreto preenche os detalhes.
- **Paridade Claude / Cursor / OpenCode** — o mesmo kit nos três hosts; mantenha as três pastas alinhadas ao alterar skills, rules ou agents.

## Licença

Defina a licença adequada ao copiar este kit para os seus repositórios.
