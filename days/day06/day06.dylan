Module: day06
Synopsis: Advent of Code 2026, day 6.


define class <node> (<object>)
  constant slot node-id :: <integer>, required-init-keyword: id:;
  constant slot node-neighbors :: limited(<stretchy-vector>, of: <node>)  = make(limited(<stretchy-vector>, of: <node>));
end class;

define class <graph> (<object-with-elements>)
  constant slot nodes :: limited(<table>, of: <node>) =
    make(limited(<table>, of: <node>));
end class;

define method element (graph :: <graph>, id :: <integer>, #key default = $unsupplied) => (node :: <node>)
  if (supplied?(default))
    element(graph.nodes, id, default: default)
  else
    graph.nodes[id]
  end
end method;

define function add-directional-edge! (graph :: <graph>, id :: <integer>, to-id :: <integer>) => (graph :: <graph>)
  
  let node = element(graph.nodes, id, default: #f)
    | (graph.nodes[id] := make(<node>, id: id));
    
  let neighbor = element(graph.nodes, to-id, default: #f)
    | (graph.nodes[to-id] := make(<node>, id: to-id));
  
  add!(node.node-neighbors, neighbor);
  
  graph
end function;

define function add-edge! (graph :: <graph>, id :: <integer>, to-id :: <integer>) => (graph :: <graph>)
  graph := add-directional-edge!(graph, id, to-id);
  graph := add-directional-edge!(graph, to-id, id)
end function;


define function add-edges! (graph :: <graph>, id :: <integer>, neighbor-ids :: <sequence>) => (graph :: <graph>)
  
  for(neighbor-id in neighbor-ids)
    graph := add-edge!(graph, id, neighbor-id);
  end for;

  graph
end;

define method size (graph :: <graph>) => (n :: <integer>)
  graph.nodes.size
end method;

define function part1 (text :: <string>) => (answer)
  let graph = make(<graph>);
  
  for (line in input-lines(text))
    let node-id-and-edges = split(line, '-');
    let node-id = string-to-integer(node-id-and-edges[0]);
    let edges = map(string-to-integer, split(node-id-and-edges[1], ','));
    
    graph := add-edges!(graph, node-id, edges);
  end for;
  
  
  let smallest-eccentricity :: <integer> = $maximum-integer;
  let smallest-eccentricity-node-id :: <integer> = 0;
  
  for(start-node in graph.nodes)
    block (break)
      let maximum-depth :: <integer> = 0;

      let seen-node-ids = make(<object-set>);
      let agenda = make(<deque>);
      push-last(agenda, pair(start-node, 0));
      add!(seen-node-ids, start-node.node-id);
      while(~empty?(agenda))
        let entry = pop(agenda);
        let node = head(entry);
        let path-depth = tail(entry);
        
        if(path-depth >= smallest-eccentricity)
          break();
        end if;

        let neighbors-to-visit = choose(
          method (n) ~member?(n.node-id, seen-node-ids) end,
          node.node-neighbors
        );
      
        if(neighbors-to-visit.size > 0)
          for(next-node in neighbors-to-visit)
            add!(seen-node-ids, next-node.node-id);
            push-last(agenda, pair(next-node, path-depth + 1));
          end for;
        else
          if(path-depth > maximum-depth)
            maximum-depth := path-depth;
          end if;
        end if;
      end while;
    
      assert(maximum-depth < smallest-eccentricity);
      smallest-eccentricity := maximum-depth;
      smallest-eccentricity-node-id := start-node.node-id;
    end block;
  end for;
  
  smallest-eccentricity-node-id
end function;

define function part2 (text :: <string>) => (answer)
  "TODO"
end function;

run-day(6, part1, part2);
