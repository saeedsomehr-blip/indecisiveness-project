function w = computeTransitiveSuppression(graph, i, j)
% computeTransitiveSuppression
% ------------------------------------------------------------------
% Returns a soft suppression weight (0..1) for pair (i,j)
%
% The more transitive evidence exists for (i > j) or (j > i),
% the more the pair is suppressed.
%
% graph.count stores how often transitive rules point to a one-sided order:
%   count(i,j) high → i > j is strongly supported transitively
%
% final suppression weight:
%       w = count(i,j) / (count(i,j) + 1)
%
% Meaning:
%   w=0   → no transitive evidence, no suppression
%   w→1   → strong evidence, strong suppression
% ------------------------------------------------------------------

    c = graph.count(i,j);

    % normalize to 0..1
    w = c / (c + 1);

end
