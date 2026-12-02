# Wi-SUN / RPL DODAG demo in Python

A dependency-free Python teaching analogy for the Erlang rpl_pg_demo example.

- RPL instance and DODAG ID identify each routing graph.
- PgRegistry membership is like Erlang pg: it lists the nodes in each DODAG.
- Parent pointers are stored separately and show a path toward the DODAG root.
- Node a belongs to two DODAG groups and has a different parent in each.

This is an in-memory analogy, not a Wi-SUN stack or an implementation of RPL.

## Run

Python 3.9 or newer; no packages to install.

Windows:
~~~powershell
py rpl_pg_demo.py
~~~

WSL2 / Linux:
~~~bash
python3 rpl_pg_demo.py
~~~

Expected output:
~~~text
Instance 1, DODAG ID fd00::201:1:1:1, root root1, Erlang-pg-style members 3
Instance 1, DODAG ID fd00::207:7:7:7, root root2, Erlang-pg-style members 3
Instance 2, DODAG ID fd00::301:3:3:3, root root3, Erlang-pg-style members 3
Route b -> root1: ['b', 'a', 'root1']
After parent repair: ['b', 'root1']
~~~

## Explore interactively

Start a Python prompt in this folder (py on Windows, python3 on WSL2/Linux), then:
~~~python
import rpl_pg_demo as demo
state = demo.start_demo()
demo.show(state, "dag1")
demo.members(state, "dag1")
demo.route_to_root(state, "dag1", "b")
demo.set_parent(state, "dag1", "b", "root1")
demo.route_to_root(state, "dag1", "b")
~~~

Route calls return Python lists of node names. Membership says who is in a DODAG; parent pointers show how a node reaches the root.
