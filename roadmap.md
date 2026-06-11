# SMCO Phase 1 — Execution Engine Roadmap

Build a single-symbol, single-timeframe automated execution engine for MT5. Phase 1 proves the pipeline works end-to-end with a **placeholder signal** (`SIGNAL_PLACEHOLDER`). Full SMC logic is Phase 2.

**You own testing.** Each week ends with one compile, then you verify on demo/backtester using the week's checklist.

---

## Phase 1 Definition of Done

The execution engine is **complete** when all of the following are true on a single chart (one symbol, chart TF only):

- [ ] New-bar evaluation fires the signal → risk → execution pipeline
- [ ] Placeholder signal (200 EMA cross on chart TF) can open market orders on the next bar open
- [ ] ATR-based SL with fixed-pip fallback; TP via fixed points or R:R multiplier
- [ ] Fixed-lot and %-risk position sizing both work
- [ ] Spread filter, slippage, max open trades, cooldown, buy/sell permissions enforced
- [ ] Daily 5% equity breaker and 3-loss consecutive pause halt new entries
- [ ] Netting account mode supported; invalid stops hard-rejected with log output
- [ ] State survives EA restart via Global Variables
- [ ] Debug panel and log levels operational
- [ ] No multi-TF reads, no session filters, no SMC structures

---

## Explicitly Out of Scope (Phase 1)

Do not build any of the following — document as Phase 2 backlog only:

| Category | Deferred |
|---|---|
| Strategy | BOS, order blocks, FVG, swing detection, engulfing/pin bar logic |
| Timeframes | `iClose` / indicator reads on H4, H1, 15m, or any TF other than chart |
| Filters | Session gates, killzones, news filters |
| Orders | Pending/limit/stop orders, partial close, trailing stop, breakeven |
| Portfolio | Multi-symbol scan, cross-chart communication, correlation |
| Intelligence | AI, adaptive optimisation, parameter auto-tuning |
| Account | Hedging mode (detect only; full support is a later flag) |
| Execution | Tick-level entry (new bar only in Phase 1) |

If a task does not directly serve **signal → risk → execute → track**, skip it.

---

## Architecture

Three engines plus thin wiring. No interfaces beyond structs — no factory patterns, no plugin loaders.

```
OnTick
  └─ NewBar? ─no─► return
       │
       yes
       ▼
  SignalEngine  →  SignalResult   (direction, optional SL/TP hints)
       ▼
  RiskEngine    →  RiskDecision    (go/no-go, final SL/TP, lot size)
       ▼
  ExecutionEngine → TradeRecord    (ticket, result, error code)
       ▼
  StateManager    (cooldown, loss streak, daily P&L baseline)
```

### Module responsibilities

| Module | Owns | Does not own |
|---|---|---|
| `SignalEngine` | Placeholder EMA cross; returns `SignalResult` | Lot size, spread checks, order send |
| `RiskEngine` | Sizing, SL/TP final values, spread/max-trades/cooldown/breakers, trade direction filter | Order construction, broker retry |
| `ExecutionEngine` | `CTrade` wrapper, `ValidateStops`, retry on requote, `TradeRecord` | Signal logic, position sizing math |
| `StateManager` | Global Variable read/write for cooldown and loss counters | Indicator handles |
| `Inputs.mqh` | All `input` declarations | Business logic |
| `Logger.mqh` | `LOG_DEBUG` / `LOG_INFO` / `LOG_TRADE` | — |
| `SymbolInfo.mqh` | Stops/freeze levels, price normalisation, spread in points | — |

### Folder structure

```
SMCO/
├── SMCO.mq5
├── SMCO.mqproj
├── core/
│   ├── Types.mqh           # SignalResult, RiskDecision, OrderRequest, TradeRecord
│   ├── SignalEngine.mqh
│   ├── RiskEngine.mqh
│   ├── ExecutionEngine.mqh
│   └── StateManager.mqh
├── config/
│   └── Inputs.mqh
└── utils/
    ├── Logger.mqh
    └── SymbolInfo.mqh
```

Register every `.mqh` in `SMCO.mqproj`. `SMCO.mq5` is the only file with `OnInit` / `OnTick` / `OnDeinit` — it wires modules and nothing else.

---

## Weekly Implementation Plan

**Rule:** Implement all items for the week first. **Compile once** at the end. Then run your tests.

Use **demo account** and **minimum lot (0.01)** for all live-style checks.

---

### Week 1 — Scaffolding & Compile Shell

**Goal:** EA attaches to chart, logs, detects new bars. No trading.

| Day | Task |
|---|---|
| 1 | Create folder layout; add all `.mqh` stubs (empty structs/functions that compile); update `SMCO.mqproj` |
| 2 | `Types.mqh` — define `SignalResult`, `RiskDecision`, `OrderRequest`, `TradeRecord`, enums from concept |
| 3 | `Inputs.mqh` — all input groups (Signal, Risk, Execution, Debug); `SIGNAL_PLACEHOLDER` as default |
| 4 | `Logger.mqh` — three log levels; `SymbolInfo.mqh` — `NormalizePrice`, stub `ValidateStops` |
| 5 | `SMCO.mq5` — `OnInit` (log inputs, detect netting via `ACCOUNT_MARGIN_MODE`), `OnTick` new-bar gate, `OnDeinit` |

**End-of-week compile checklist:**
- [ ] Zero compile errors/warnings
- [ ] EA attaches; Experts tab shows init log with symbol, TF, account mode
- [ ] `LOG_DEBUG` prints once per new bar
- [ ] No orders sent

---

### Week 2 — Signal Engine & State Manager

**Goal:** Placeholder signal evaluates on new bar; state reads/writes work. Still no trading.

| Day | Task |
|---|---|
| 1 | `SignalEngine.mqh` — create/release 200 EMA handle on chart TF |
| 2 | Cross logic: close[1] vs EMA[1], cross on bar[2]→bar[1]; return `SignalResult` with direction |
| 3 | `StateManager.mqh` — Global Variable helpers (`SMCEA_CooldownEnd_<magic>`, `SMCEA_ConsecLoss_<magic>`, `SMCEA_DayStart_<magic>`) |
| 4 | Wire signal call in `SMCO.mq5`; pass `SignalResult` to stub `RiskEngine` that logs and returns no-go |
| 5 | `ShowDebugPanel` on-chart comment: last signal direction, bar time, cooldown flag |

**End-of-week compile checklist:**
- [ ] Compiles clean
- [ ] Debug panel updates on each new bar
- [ ] EMA cross produces BUY/SELL/NONE in log at `LOG_DEBUG`
- [ ] State GV keys created on init (visible in Tools → Global Variables)
- [ ] No orders sent

---

### Week 3 — Risk Engine (No Execution Yet)

**Goal:** Full risk gating and sizing math. Pipeline stops before `OrderSend`.

| Day | Task |
|---|---|
| 1 | Spread filter (`MaxSpreadPoints`), trade direction enum, max open trades (magic + symbol count) |
| 2 | SL: `SL_ATR` via `iATR(14)` on chart TF; `SL_FIXED` fallback; TP from fixed points or R:R × SL distance |
| 3 | Sizing: `SIZE_FIXED_LOT` and `SIZE_RISK_PCT` (balance × risk% ÷ SL money) with lot normalisation |
| 4 | Cooldown check via `StateManager`; daily 5% breaker (day-start equity snapshot); 3-loss pause |
| 5 | `RiskEngine.Evaluate(SignalResult)` → `RiskDecision`; wire in `SMCO.mq5`; debug panel shows go/no-go + reason |

**End-of-week compile checklist:**
- [ ] Compiles clean
- [ ] Panel shows blocked reasons: spread, cooldown, max trades, daily breaker, loss pause
- [ ] At `LOG_DEBUG`, approved decisions print computed lot, SL, TP
- [ ] `ValidateStops` rejects impossible levels and logs error (mock with tight SL input)
- [ ] No orders sent

---

### Week 4 — Execution Engine & Live Pipeline

**Goal:** First real trades. Full signal → risk → execute on new bar open.

| Day | Task |
|---|---|
| 1 | `ExecutionEngine.mqh` — `CTrade` setup (magic, slippage, filling mode from symbol) |
| 2 | Build `OrderRequest` from `RiskDecision`; call `ValidateStops` before send |
| 3 | Market buy/sell with SL/TP; retry up to `MaxRetries` (200 ms delay) on requote/off-quote; log `GetLastError()` |
| 4 | Netting: skip if opposite position exists; update `StateManager` on close (cooldown, consec loss) via `OnTradeTransaction` or tick check |
| 5 | Full pipeline wire in `SMCO.mq5`; entry on **open of bar following signal bar**; debug panel shows last `TradeRecord` |

**End-of-week compile checklist:**
- [ ] Compiles clean
- [ ] Demo: placeholder signal triggers market order with SL/TP attached
- [ ] Spread filter blocks when spread input set artificially low
- [ ] Cooldown blocks second trade within window
- [ ] Failed order logs error code; no silent failures

---

### Week 5 — Safety Rails, Persistence & Edge Cases

**Goal:** Production-grade safety and restart resilience. Engine feature-complete.

| Day | Task |
|---|---|
| 1 | Daily breaker: reset day-start equity at date roll; block all new entries after −5% |
| 2 | 3-loss pause: increment on loss close, reset on win, 2-hour halt; persist in GV |
| 3 | Equity/balance floor input (optional min equity to trade); refuse if below |
| 4 | `OnInit` restore all state from GV; `OnDeinit` leave GV intact; handle first-run defaults |
| 5 | Harden `SymbolInfo.mqh`: freeze level, min lot/step, stop-level distance; hard-reject invalid orders |

**End-of-week compile checklist:**
- [ ] Compiles clean
- [ ] Restart EA mid-cooldown — cooldown still enforced
- [ ] Simulated/real loss streak triggers pause
- [ ] Day-start equity resets at new calendar day
- [ ] All rejection paths write to log at `LOG_TRADE` or `LOG_INFO`

---

### Week 6 — Integration Polish & Phase 1 Sign-Off

**Goal:** Clean inputs, consistent logging, documentation inline. Ready for your full test pass.

| Day | Task |
|---|---|
| 1 | Input audit — defaults sensible for EURUSD demo (lot 0.01, spread 30 pts, cooldown 15 min) |
| 2 | Log level default `LOG_TRADE`; strip noisy `LOG_DEBUG` from hot paths |
| 3 | Code pass — remove dead stubs, ensure no Phase 2 code crept in (grep for `PERIOD_H4`, session, BOS, etc.) |
| 4 | `SMCO.mq5` final read-through: single responsibility, &lt;150 lines wiring |
| 5 | Update `SMCO.mqproj` file list; final compile; run Phase 1 Definition of Done checklist |

**End-of-week compile checklist:**
- [ ] Single final compile — zero errors
- [ ] All Phase 1 Definition of Done boxes checked by you
- [ ] `ENUM_SIGNAL_MODE` still reads `SIGNAL_PLACEHOLDER`; `SIGNAL_SMC` exists but routes to "not implemented" log
- [ ] Codebase ready for Phase 2 signal swap without touching `RiskEngine` or `ExecutionEngine`

---

## Anti-Overengineering Rules

1. **No abstract base classes** — concrete `.mqh` classes with `Init()` / `Evaluate()` / `Shutdown()` methods only.
2. **No event bus or message queue** — direct function calls in `SMCO.mq5`.
3. **No config files** — inputs in `Inputs.mqh` only.
4. **No custom collections** — MQL5 arrays and structs are enough.
5. **One indicator handle per indicator** — created in `OnInit`, released in `OnDeinit`.
6. **If it takes more than one file to explain, simplify it.**

---

## Phase 2 Preview (Do Not Build Now)

When Phase 1 is signed off, swap `SignalEngine` internals only:

- Add `SIGNAL_SMC` branch with H4/H1/1m cascade (per concept.md backlog spec)
- Tick-level entry option inside execution
- Session filter as a pre-risk gate
- Hedging mode flag

`RiskEngine`, `ExecutionEngine`, `StateManager`, and `Types.mqh` should require **zero or minimal changes**.

---

## Quick Reference — Compile-Once Workflow

```
Mon–Thu  →  write all code for the week (stubs OK early in week, complete by Thu)
Friday   →  single compile in MetaEditor (F7)
         →  run that week's end-of-week checklist
         →  fix compile errors only if needed (one fix pass, one recompile max)
```

Do not compile mid-week unless you are blocked on a syntax error you cannot spot by inspection. The weekly batches are sized so the EA is always in a testable state after Friday's compile.
