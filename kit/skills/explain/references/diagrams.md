# Diagrams

## Conventions

- One diagram per answer, at most 12 nodes. Collapse detail into "…".
- Node labels: screens as `"Title" (ViewType)`, code as `TypeName.member`, storage as `SQLite "orders"` or `SwiftData Order`, network as `GET /orders`, events as `App enters foreground`.
- Arrow labels say what moves or triggers it: the call, the property that changes, the user action.
- Solid arrows are traced in code. Dashed arrows (`- - ▶` in text, `-.->` in Mermaid) are unverified.
- Text diagrams stay under about 100 characters wide and use `──▶`, `◀──`, `│`, `▼`, `├─`, `└─`.
- In Mermaid, quote any label with punctuation: `A["Orders (OrdersView)"]`.

## Data flow: "where does X come from and where does it go?"

Left to right, from storage or network to screens; write-backs point back.

```
 GET /orders ──▶ SyncManager.pull() ──▶ SQLite "orders" ──▶ OrderStore.shared ──▶ OrdersModel ──▶ "Orders" (OrdersView)
                                              ▲   fetchAll()          .orders changes       │ swipe to delete
                                              └────────────── OrderStore.delete(_:) ◀────────┘
 App enters foreground - - ▶ SyncManager.pull()   (unverified: observer added by string name)
```

```mermaid
flowchart LR
  api[["GET /orders"]] -->|"SyncManager.pull()"| db[("SQLite: orders")]
  db -->|"fetchAll()"| store["OrderStore.shared"]
  store -->|".orders changes"| model["OrdersModel"]
  model --> screen["Orders (OrdersView)"]
  screen -->|"swipe to delete"| del["OrderStore.delete(_:)"] --> db
  fg(["App enters foreground"]) -.->|unverified| api
```

## Screen flow: "what can the user do from here?"

Top-down; branches are conditions, arrow labels are user actions.

```mermaid
flowchart TD
  start(["Launch"]) --> auth{"Signed in?"}
  auth -- no --> login["Sign In (LoginView)"]
  auth -- yes --> tabs["Tabs (RootTabView)"]
  tabs -->|"tap Orders"| orders["Orders (OrdersView)"]
  orders -->|"tap a row"| detail["Order (OrderDetailView)"]
```

## Launch sequence: "what happens when the app opens?"

A sequence, marking async work.

```mermaid
sequenceDiagram
  participant App as MyApp (@main)
  participant Deps as AppDependencies
  participant Auth as AuthService
  participant Root as RootView
  App->>Deps: init() registers services
  App->>Root: shows RootView
  Root->>Auth: .task { await restoreSession() }
  Auth-->>Root: signedIn
  Root->>Root: shows RootTabView
```

## View tree: "what is this screen made of?"

```
OrdersView                      reads OrdersModel.orders, .query
├─ SearchField                  writes .query
├─ List
│  └─ OrderRow ×n               reads Order.title, Order.total
└─ EmptyOrdersView              shown when orders.isEmpty
```

## Feature map: "what can people do, and when?"

| Feature | Where | Available when | Data |
|---|---|---|---|
| Reorder | Order (OrderDetailView) | signed in, order delivered | `Order`, `GET /orders/:id` |

## App map template (`docs/agents/app-map.md`)

```markdown
# App map
Updated <yyyy-mm-dd> at <commit>. Refresh with `/explain app`.

## Launch
<launch sequence diagram for each starting state, then 3–6 numbered steps with file:line>

## Screens
<screen flow diagram of the main screens, then one line per screen: title (ViewType), how to reach it>

## Features
<feature map table>

## Data
<data flow diagram of the main stores and models, then one line per store: what it holds, who reads, who writes>

## Not verified
<dashed arrows and what would confirm them>
```
