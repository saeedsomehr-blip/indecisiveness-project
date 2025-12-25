function graph = applyTransitiveUpdate(graph, winnerIdx, loserIdx)
% applyTransitiveUpdate
% --------------------------------------------------------------
% Updates the transitive win/loss graph after each trial.
% Also increases soft suppression weights for transitive pairs.
%
% The logic:
%   A beats B → update:
%       wins{A} += B
%       losses{B} += A
%
%   And softly suppress pairs:
%       If A > B and B > C  →  A > C (soft)
%       If C > B and B > A  →  C > A (soft)
% --------------------------------------------------------------

    % 1) Direct update
    graph.wins{winnerIdx}(end+1) = loserIdx;
    graph.losses{loserIdx}(end+1) = winnerIdx;

    % 2) Soft transitive propagation of suppression
    %    Case 1: winner > loser and loser > x → winner > x
    for x = graph.wins{loserIdx}
        graph.count(winnerIdx, x) = graph.count(winnerIdx, x) + 1;
    end

    %    Case 2: y > winner and winner > loser → y > loser
    for y = graph.losses{winnerIdx}
        graph.count(y, loserIdx) = graph.count(y, loserIdx) + 1;
    end

    % 3) Normalize to avoid explosion
    graph.count = min(graph.count, 10);

end
