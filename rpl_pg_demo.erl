-module(rpl_pg_demo).
-export([
    start_demo/0,
    show/1,
    members/1,
    route_to_root/2,
    set_parent/3,
    stop_demo/1,
    run/0
]).

-record(dodag, {
    instance_id,
    dodag_id,
    root,
    preferred_parent = [],
    pids = []
}).

%% This demo models Figure 1: three DODAGs across two RPL instances.
%% pg tracks Erlang process membership; preferred_parent models routes.
start_demo() ->
    ensure_pg(),

    Root1 = new_node(root1),
    A = new_node(a),
    B = new_node(b),
    Root2 = new_node(root2),
    C = new_node(c),
    D = new_node(d),
    Root3 = new_node(root3),
    E = new_node(e),

    D1 = #dodag{
        instance_id = 1,
        dodag_id = "fd00::201:1:1:1",
        root = root1,
        preferred_parent = [{a, root1}, {b, a}],
        pids = [Root1, A, B]
    },
    D2 = #dodag{
        instance_id = 1,
        dodag_id = "fd00::207:7:7:7",
        root = root2,
        preferred_parent = [{c, root2}, {d, c}],
        pids = [Root2, C, D]
    },
    D3 = #dodag{
        instance_id = 2,
        dodag_id = "fd00::301:3:3:3",
        root = root3,
        preferred_parent = [{a, root3}, {e, a}],
        pids = [Root3, A, E]
    },

    ok = pg:join(group(D1), D1#dodag.pids),
    ok = pg:join(group(D2), D2#dodag.pids),
    ok = pg:join(group(D3), D3#dodag.pids),
    [D1, D2, D3].

group(#dodag{instance_id = Instance, dodag_id = Id}) ->
    {rpl, Instance, Id}.

members(Dag) ->
    pg:get_members(group(Dag)).

show(Dags) ->
    lists:foreach(
        fun(Dag) ->
            io:format(
                "Instance ~p, DODAG ID ~s, root ~p, Erlang members ~p~n",
                [Dag#dodag.instance_id,
                 Dag#dodag.dodag_id,
                 Dag#dodag.root,
                 length(members(Dag))]
            )
        end,
        Dags
    ),
    ok.

route_to_root(Node, #dodag{root = Root, preferred_parent = Parents}) ->
    walk_to_root(Node, Root, Parents, []).

walk_to_root(Node, Root, _Parents, Seen) when Node =:= Root ->
    lists:reverse([Root | Seen]);
walk_to_root(Node, Root, Parents, Seen) ->
    case lists:member(Node, Seen) of
        true ->
            {error, loop};
        false ->
            case lists:keyfind(Node, 1, Parents) of
                false ->
                    {error, {no_parent, Node}};
                {Node, Parent} ->
                    walk_to_root(Parent, Root, Parents, [Node | Seen])
            end
    end.

%% Simulate a parent change / route repair.
set_parent(#dodag{preferred_parent = Parents} = Dag, Child, Parent) ->
    Updated = lists:keystore(Child, 1, Parents, {Child, Parent}),
    Dag#dodag{preferred_parent = Updated}.

stop_demo(Dags) ->
    Pids = lists:usort(lists:append([Dag#dodag.pids || Dag <- Dags])),
    lists:foreach(fun(Pid) -> Pid ! stop end, Pids),
    ok.

run() ->
    Dags = start_demo(),
    show(Dags),
    [D1 | _] = Dags,
    io:format("Route b -> root1: ~p~n", [route_to_root(b, D1)]),
    D1Repaired = set_parent(D1, b, root1),
    io:format("After parent repair: ~p~n", [route_to_root(b, D1Repaired)]),
    stop_demo(Dags),
    ok.

new_node(Name) ->
    spawn(fun() -> node_loop(Name) end).

node_loop(Name) ->
    receive
        {identify, From} ->
            From ! {node, Name, self()},
            node_loop(Name);
        stop ->
            ok;
        _Other ->
            node_loop(Name)
    end.

ensure_pg() ->
    case whereis(pg) of
        undefined ->
            case pg:start_link() of
                {ok, _Pid} -> ok;
                {error, {already_started, _Pid}} -> ok;
                {error, Reason} -> erlang:error({pg_start_failed, Reason})
            end;
        _Pid ->
            ok
    end.
