# C4 in Mermaid

How to apply the C4 rules when the diagram is written in Mermaid. Every rule in [c4-model.mini.md](c4-model.mini.md) still applies; this file covers only the Mermaid syntax and its gaps.

Draw C4 with Mermaid's native C4 diagrams: `C4Context` for a system context diagram, `C4Container` for a container diagram, `C4Component` for a component diagram. In arc42 docs these go in `03-context-and-scope.md` and `05-building-block-view.md`. Mermaid documents the syntax at https://mermaid.js.org/syntax/c4.html.

Element and relationship syntax (`?` marks optional arguments):

```
Person(alias, label, ?descr)
System(alias, label, ?descr)          System_Ext(...)   SystemDb(...)   SystemQueue(...)
Container(alias, label, ?techn, ?descr)   ContainerDb(...)   ContainerQueue(...)   Container_Ext(...)
System_Boundary(alias, label) { ... }
Container_Boundary(alias, label) { ... }
Rel(from, to, label, ?techn)
```

Two things Mermaid needs beyond the rules in [c4-model.mini.md](c4-model.mini.md):

- **A legend table directly under each diagram.** Mermaid's C4 diagrams have no legend, and C4 requires a key on every diagram. List the element types the diagram uses:

  ```md
  | Element | Meaning |
  |---------|---------|
  | Person | A human user role |
  | Software System | The system described here |
  | External system | A system outside our control (`_Ext` elements) |
  | Container | A separately deployable or runnable part |
  | Database | A container that stores data |
  | Arrow | Direction of the request or data flow, labelled with its purpose and protocol |
  ```

- **Layout follows statement order.** If a diagram is hard to read, reorder the statements or use `UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")` before adding anything else.

Example:

```mermaid
C4Container
  title Container diagram for Order Platform

  Person(customer, "Customer", "Places and tracks orders")
  System_Ext(stripe, "Stripe", "Card payment processing")

  System_Boundary(platform, "Order Platform") {
    Container(web, "Storefront", "Next.js", "Lets customers browse and place orders")
    Container(api, "Order API", "Go", "Accepts orders and runs the checkout flow")
    ContainerDb(db, "Order Store", "PostgreSQL", "Orders, line items, payment status")
  }

  Rel(customer, web, "Places orders using", "HTTPS")
  Rel(web, api, "Submits orders to", "HTTPS/JSON")
  Rel(api, db, "Reads and writes orders in", "SQL")
  Rel(api, stripe, "Charges cards through", "HTTPS")
```

| Element | Meaning |
|---------|---------|
| Person | A human user role |
| External system | A system outside our control |
| Container | A separately deployable or runnable part |
| Database | A container that stores data |
| Arrow | Direction of the request or data flow, labelled with its purpose and protocol |
