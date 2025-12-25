function [iIdx, jIdx] = selectNextPair(model, allowedPairs)
% selectNextPair (EIG + Centrality + Transitive Suppression + Repetition Penalty)
% ------------------------------------------------------------------
% Inputs:
%   model.mu        : current utilities
%   model.sigma     : current uncertainties
%   model.pairCounts: frequency of shown pairs
%   model.graph     : (optional) transitive win/loss graph
%
%   allowedPairs    : Kx2 matrix of allowable pairs for Phase 1
%
% Output:
%   iIdx, jIdx      : selected pair indices
%
% Scoring rule:
%   score = EIG * centrality_weight * repetition_penalty * (1 - transitive_weight)
% ------------------------------------------------------------------

    mu    = model.mu(:);
    sigma = model.sigma(:);

    % pairCounts
    if isfield(model,'pairCounts')
        pairCounts = model.pairCounts;
    else
        pairCounts = zeros(numel(mu));
    end

    % repetition penalty
    if isfield(model,'hyper') && isfield(model.hyper,'alphaPairPenalty')
        alphaPenalty = model.hyper.alphaPairPenalty;
    else
        alphaPenalty = 0.5;
    end

    % centrality gain
    if isfield(model,'hyper') && isfield(model.hyper,'centralityGain')
        centralityGain = model.hyper.centralityGain;
    else
        centralityGain = 0.5;
    end

    % centrality proxy (mid-ranked items influence more unseen pairs)
    nItems = numel(mu);
    if nItems > 1
        [~, order] = sort(mu, 'descend');
        ranks = zeros(nItems,1);
        ranks(order) = 1:nItems;
        mid = (nItems + 1) / 2;
        centrality = 1 - abs(ranks - mid) / (nItems / 2);
        centrality = max(0, centrality);
    else
        centrality = ones(nItems,1);
    end

    nPairs = size(allowedPairs,1);
    scores = zeros(nPairs,1);

    % ---------------------------------------------------------
    % 2) score each pair
    % ---------------------------------------------------------
    for k = 1:nPairs
        i = allowedPairs(k,1);
        j = allowedPairs(k,2);

        % ---- Expected information gain proxy (Fisher info) ----
        diff = mu(i) - mu(j);
        p = 1 / (1 + exp(-diff));
        var_pair = sigma(i)^2 + sigma(j)^2;
        eig = p * (1 - p) * var_pair;

        % ---- centrality weight ----
        pairCentrality = 0.5 * (centrality(i) + centrality(j));
        centralWeight = 1 + centralityGain * (pairCentrality - 0.5);
        centralWeight = max(0, centralWeight);

        % ---- repetition penalty ----
        c     = pairCounts(i,j);
        penal = 1 / (1 + alphaPenalty * c);

        % ---------------------------------------------------------
        %  NEW: optional soft transitive suppression
        % ---------------------------------------------------------
        if isfield(model,'graph')
            w_trans = computeTransitiveSuppression(model.graph, i, j);
        else
            w_trans = 0; % disabled
        end

        % ---- final score ----
        scores(k) = eig * centralWeight * penal * (1 - w_trans);
    end

    % ---------------------------------------------------------
    % 3) choose best pair
    % ---------------------------------------------------------
    maxScore = max(scores);
    candIdx  = find(scores == maxScore);

    if numel(candIdx) > 1
        bestIdx = candIdx(randi(numel(candIdx)));
    else
        bestIdx = candIdx(1);
    end

    iIdx = allowedPairs(bestIdx,1);
    jIdx = allowedPairs(bestIdx,2);

end
