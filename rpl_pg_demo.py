"""Python analogy for RPL DODAG membership and parent routes.
Teaching model only; not an RPL or Wi-SUN protocol implementation.
Run: python rpl_pg_demo.py
"""
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Set, Tuple

Group = Tuple[str, int, str]


@dataclass(frozen=True)
class Node:
    name: str
    ipv6: str


@dataclass
class Dodag:
    instance_id: int
    dodag_id: str
    root: str
    parents: Dict[str, Optional[str]] = field(default_factory=dict)

    @property
    def group(self) -> Group:
        return ("rpl", self.instance_id, self.dodag_id)


class PgRegistry:
    """In-memory analogy for Erlang pg process-group membership."""

    def __init__(self) -> None:
        self._groups: Dict[Group, Set[str]] = {}

    def join(self, group: Group, member: str) -> None:
        self._groups.setdefault(group, set()).add(member)

    def members(self, group: Group) -> List[str]:
        return sorted(self._groups.get(group, set()))


@dataclass
class DemoState:
    nodes: Dict[str, Node]
    dodags: Dict[str, Dodag]
    pg: PgRegistry


def start_demo() -> DemoState:
    nodes = {
        "root1": Node("root1", "fd00::201:1:1:1"),
        "a": Node("a", "fd00::202:2:2:2"),
        "b": Node("b", "fd00::203:3:3:3"),
        "root2": Node("root2", "fd00::207:7:7:7"),
        "c": Node("c", "fd00::208:8:8:8"),
        "root3": Node("root3", "fd00::301:3:3:3"),
        "d": Node("d", "fd00::302:2:2:2"),
        "e": Node("e", "fd00::303:3:3:3"),
    }
    dodags = {
        "dag1": Dodag(1, nodes["root1"].ipv6, "root1",
                      {"root1": None, "a": "root1", "b": "a"}),
        "dag2": Dodag(1, nodes["root2"].ipv6, "root2",
                      {"root2": None, "a": "root2", "c": "a"}),
        "dag3": Dodag(2, nodes["root3"].ipv6, "root3",
                      {"root3": None, "d": "root3", "e": "d"}),
    }
    pg = PgRegistry()
    for dag in dodags.values():
        for member in dag.parents:
            pg.join(dag.group, member)
    return DemoState(nodes, dodags, pg)


def members(state: DemoState, dag_name: str) -> List[str]:
    return state.pg.members(state.dodags[dag_name].group)


def show(state: DemoState, dag_name: str) -> None:
    dag = state.dodags[dag_name]
    print(f"Instance {dag.instance_id}, DODAG ID {dag.dodag_id}, "
          f"root {dag.root}, Erlang-pg-style members {len(members(state, dag_name))}")


def route_to_root(state: DemoState, dag_name: str, node: str) -> List[str]:
    """Follow parent pointers from node to the DODAG root."""
    dag = state.dodags[dag_name]
    if node not in members(state, dag_name):
        raise ValueError(f"{node!r} is not a member of {dag_name}")
    route: List[str] = []
    seen: Set[str] = set()
    current: Optional[str] = node
    while current is not None:
        if current in seen:
            raise ValueError(f"parent loop detected in {dag_name} at {current}")
        seen.add(current)
        route.append(current)
        if current == dag.root:
            return route
        current = dag.parents.get(current)
    raise ValueError(f"{node!r} has no parent path to root {dag.root!r}")


def set_parent(state: DemoState, dag_name: str, child: str, parent: str) -> None:
    """Change a node's parent in this DODAG."""
    dag = state.dodags[dag_name]
    group_members = members(state, dag_name)
    if child not in group_members or parent not in group_members:
        raise ValueError("child and parent must both belong to this DODAG")
    if child == dag.root:
        raise ValueError("the DODAG root cannot have a parent")
    dag.parents[child] = parent


def run() -> None:
    state = start_demo()
    for name in ("dag1", "dag2", "dag3"):
        show(state, name)
    print("Route b -> root1:", route_to_root(state, "dag1", "b"))
    set_parent(state, "dag1", "b", "root1")
    print("After parent repair:", route_to_root(state, "dag1", "b"))


if __name__ == "__main__":
    run()
