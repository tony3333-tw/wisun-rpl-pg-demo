# Wi-SUN / RPL analogy with Erlang `pg`

This small Erlang demo mirrors Figure 1 of the linked RPL paper: **three DODAGs across two RPL instances**.

It is a teaching analogy, not an RPL or Wi-SUN implementation.

## Mapping

- One Erlang process represents one mesh node.
- The `pg` group `{rpl, InstanceID, DODAGID}` represents membership in one DODAG.
- `#dodag{}` stores one DODAG's instance, ID, root, and preferred-parent edges.
- `route_to_root/2` follows those parent edges toward that DODAG's root.
- The same simulated process `a` belongs to DODAG 1 in instance 1 and DODAG 3 in instance 2.

`pg` tracks membership. The record models routes separately. This demo does not decode DIO/DAO packets or implement RPL parent selection.

## Requirements

Erlang/OTP 23 or later (for the modern `pg` API).

## Run in WSL2

From the directory containing the downloaded ZIP, run:

```sh
mkdir -p wisun-rpl-pg-demo
unzip wisun-rpl-pg-demo.zip -d wisun-rpl-pg-demo
cd wisun-rpl-pg-demo
erlc rpl_pg_demo.erl
erl -noshell -pa . -s rpl_pg_demo run -s init stop
```

Expected output is similar to:

```text
Instance 1, DODAG ID fd00::201:1:1:1, root root1, Erlang members 3
Instance 1, DODAG ID fd00::207:7:7:7, root root2, Erlang members 3
Instance 2, DODAG ID fd00::301:3:3:3, root root3, Erlang members 3
Route b -> root1: [b,a,root1]
After parent repair: [b,root1]
```

## Interactive meetup walkthrough

In this directory, start the Erlang shell:

```sh
erl
```

Then run:

```erlang
1> c(rpl_pg_demo).
2> Dags = rpl_pg_demo:start_demo().
3> rpl_pg_demo:show(Dags).
4> [D1 | _] = Dags.
5> rpl_pg_demo:members(D1).
6> rpl_pg_demo:route_to_root(b, D1).
7> D1b = rpl_pg_demo:set_parent(D1, b, root1).
8> rpl_pg_demo:route_to_root(b, D1b).
9> rpl_pg_demo:stop_demo(Dags).
```

The route output changes from `[b,a,root1]` to `[b,root1]`, illustrating a parent change/route repair.

## How to explain the boundaries

- **RPL instance**: a routing context. The example uses instance IDs `1` and `2`.
- **DODAG**: one root-oriented logical routing graph inside an instance.
- **DODAG ID**: the identifier for that graph, represented here by the root's IPv6 address.
- **`pg` membership**: which simulated Erlang processes are in the graph.
- **Parent edges**: how a node routes toward the root. `pg` does not calculate or store those edges.

The addresses and parent links are illustrative. A packet capture containing only IPv6 source, destination, and ICMPv6 type is not enough to reconstruct chosen parents; route data must come from decoded RPL state or the Wi-SUN stack's routing table.

References: [the RPL paper](https://www.diva-portal.org/smash/get/diva2:1042739/FULLTEXT01.pdf), [RFC 6550](https://www.rfc-editor.org/rfc/rfc6550.html), [Erlang `pg` documentation](https://www.erlang.org/doc/apps/kernel/pg.html).