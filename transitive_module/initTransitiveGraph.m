function graph = initTransitiveGraph(nItems)
% initTransitiveGraph
% -------------------------------------------------------------
% Initializes a win/loss graph structure used for
% soft transitive reasoning.
%
% graph.wins{i}   = list of items beaten by i
% graph.losses{i} = list of items that beat i
% graph.count(i,j)= strength of transitive suppression weight
% -------------------------------------------------------------

    graph.wins   = cell(nItems,1);
    graph.losses = cell(nItems,1);

    % transitive suppression matrix (nItems x nItems)
    graph.count = zeros(nItems);

end
