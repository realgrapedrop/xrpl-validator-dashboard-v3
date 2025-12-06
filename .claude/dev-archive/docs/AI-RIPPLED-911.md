# AI-Powered Rippled Alert Triage System

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         YOUR LOCAL MACHINE                              │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  ┌──────────────────┐      ┌──────────────────┐      ┌───────────────┐  │
│  │   Rippled XRPL   │      │    Grafana +     │      │  DeepSeek 7B  │  │
│  │    Validator     │◄─────┤  VictoriaMetrics │      │  (via ollama/ │  │
│  │   (Docker)       │ logs │    + vmagent     │      │   llama.cpp)  │  │
│  └──────────────────┘      └──────────────────┘      └───────────────┘  │
│           ▲                         │                         ▲         │
│           │                         │                         │         │
│           │ rippled                 │ webhook                 │ API     │
│           │ CLI calls               │ POST                    │ calls   │
│           │                         ▼                         │         │
│           │                ┌──────────────────────────────────┴──────┐  │
│           │                │                                         │  │
│           │                │         MCP SERVER (Python)             │  │
│           │                │                                         │  │
│           │                │  ┌───────────────────────────────────┐  │  │
│           │                │  │   Webhook Receiver                │  │  │
│           │                │  │   - Parse Grafana alert payload   │  │  │
│           │                │  │   - Extract metric/severity       │  │  │
│           └────────────────┼──┤   - Trigger orchestration         │  │  │
│                            │  └──────────────┬────────────────────┘  │  │
│                            │                 │                       │  │
│                            │  ┌──────────────▼────────────────────┐  │  │
│                            │  │   Diagnostic Data Collector       │  │  │
│                            │  │   - rippled server_info           │  │  │
│                            │  │   - rippled peers                 │  │  │
│                            │  │   - rippled server_state          │  │  │
│                            │  │   - Docker logs (last 100 lines)  │  │  │
│                            │  │   - VictoriaMetrics queries       │  │  │
│                            │  │   - System metrics (CPU/mem/IO)   │  │  │
│                            │  └──────────────┬────────────────────┘  │  │
│                            │                 │                       │  │
│  ┌──────────────────┐      │  ┌──────────────▼────────────────────┐  │  │
│  │   RAG Vector DB  │◄─────┼──┤   Context Builder + RAG Lookup    │  │  │
│  │  (ChromaDB/FAISS)│      │  │   - Query relevant docs           │  │  │
│  │                  │      │  │   - Build structured prompt       │  │  │
│  │ • rippled docs   │      │  │   - Include alert + diagnostics   │  │  │
│  │ • Your configs   │      │  └──────────────┬────────────────────┘  │  │
│  │ • Past incidents │      │                 │                       │  │
│  │ • Troubleshooting│      │                 │ Prompt with           │  │
│  │   runbooks       │      │                 │ full context          │  │
│  └──────────────────┘      │                 │                       │  │
│                            │  ┌──────────────▼────────────────────┐  │  │
│                            │  │   DeepSeek Analysis Engine        │  │  │
│                            │  │   - Parse diagnostics             │  │  │
│                            │  │   - Identify root cause           │  │  │
│                            │  │   - Generate action steps         │  │  │
│                            │  │   - Format structured response    │  │  │
│                            │  └──────────────┬────────────────────┘  │  │
│                            │                 │                       │  │
│                            │  ┌──────────────▼────────────────────┐  │  │
│                            │  │   Report Generator                │  │  │
│                            │  │   - Format email HTML/text        │  │  │
│                            │  │   - Add structured sections       │  │  │
│                            │  │   - Include raw diagnostic data   │  │  │
│                            │  └──────────────┬────────────────────┘  │  │
│                            │                 │                       │  │
│                            │  ┌──────────────▼────────────────────┐  │  │
│                            │  │   Safety & Logging Layer          │  │  │
│                            │  │   - Validate read-only ops        │  │  │
│                            │  │   - Audit trail all actions       │  │  │
│                            │  │   - Rate limiting check           │  │  │
│                            │  └──────────────┬────────────────────┘  │  │
│                            └─────────────────┼───────────────────────┘  │
│                                              │                          │
└──────────────────────────────────────────────┼──────────────────────────┘
                                               │ SMTP
                                               ▼
                                    ┌──────────────────┐
                                    │   Email Client   │
                                    │                  │
                                    │  ┌────────────┐  │
                                    │  │ Subject:   │  │
                                    │  │ [ALERT]    │  │
                                    │  │ Validator  │  │
                                    │  │ Issue      │  │
                                    │  ├────────────┤  │
                                    │  │ • Alert    │  │
                                    │  │   Summary  │  │
                                    │  │ • Current  │  │
                                    │  │   State    │  │
                                    │  │ • Analysis │  │
                                    │  │ • Actions  │  │
                                    │  │ • Raw Data │  │
                                    │  └────────────┘  │
                                    └──────────────────┘
                                           ▲
                                           │
                                          You
                                    (Decision Maker)
```

## Alert Flow Sequence

1. Grafana detects metric threshold breach (e.g., peer count < 10)
2. Grafana fires webhook POST to MCP Server with alert metadata
3. MCP Server receives alert, logs event, starts orchestration
4. Data Collector gathers diagnostics from rippled + Docker + VictoriaMetrics
5. Context Builder queries RAG vector DB for relevant documentation
6. Structured prompt created: Alert + Diagnostics + RAG docs
7. DeepSeek 7B analyzes context, generates triage assessment
8. Report Generator formats analysis into readable email
9. Safety layer validates, logs, and approves send operation
10. Email sent to you with actionable intelligence
11. You review report and execute recommended actions

**TIME TO TRIAGE:** ~30-60 seconds from alert to email delivery
