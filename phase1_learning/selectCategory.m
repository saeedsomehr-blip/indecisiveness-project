function category = selectCategory(model, allowedPairs)
% selectCategory (Softmax-based category selection)
% ------------------------------------------------------------------
% Selects which category to sample from next based on mean uncertainty
% across remaining allowed pairs only, with top-K, fairness, and tunable
% temperature coming from each model's hyperparameters.
%
% Inputs:
%   model        : struct with fields .backpack, .notebook, each a model
%   allowedPairs : struct with fields .backpack, .notebook (Kx2 matrices)
%
% Output:
%   category     : selected category name
% ------------------------------------------------------------------

    categories = fieldnames(model);
    nCats = numel(categories);
    meanInfo = -Inf(nCats, 1);
    pairCounts = zeros(nCats, 1);

    for c = 1:nCats
        cat = categories{c};
        pairs = [];
        if isfield(allowedPairs, cat)
            pairs = allowedPairs.(cat);
        end
        pairCounts(c) = size(pairs, 1);
        if isempty(pairs)
            continue;
        end

        topK = getHyperField(model.(cat).hyper, 'categoryTopK', 5);
        meanInfo(c) = meanRemainingPairInfo(model.(cat), pairs, topK);
    end

    if all(isinf(meanInfo))
        % fallback when no pairs remain
        category = categories{randi(nCats)};
        return;
    end

    tau = getHyperField(model.(categories{1}).hyper, 'categorySoftmaxTau', 0.2);
    tau = max(tau, 1e-3);

    maxPairs = max(max(pairCounts), 1);
    scores = -Inf(nCats, 1);
    for c = 1:nCats
        if isinf(meanInfo(c))
            continue;
        end
        cat = categories{c};
        fairLambda = getHyperField(model.(cat).hyper, 'categoryFairLambda', 0.15);
        forceGap = getHyperField(model.(cat).hyper, 'categoryForceGap', 2);
        pairFrac = pairCounts(c) / maxPairs;
        fairnessBoost = fairLambda * forceGap * (1 - pairFrac);
        scores(c) = meanInfo(c) + fairnessBoost;
    end

    validIdx = find(~isinf(scores));
    if isempty(validIdx)
        category = categories{1};
        return;
    end

    scoreVals = scores(validIdx);
    scoreVals = scoreVals - max(scoreVals);
    expVals = exp(scoreVals ./ tau);
    probs = expVals ./ sum(expVals);

    r = rand;
    cum = cumsum(probs);
    selIdx = validIdx(find(cum >= r, 1, 'first'));
    if isempty(selIdx)
        selIdx = validIdx(end);
    end
    category = categories{selIdx};
end

function meanInfo = meanRemainingPairInfo(model, allowedPairs, topK)
    if isempty(allowedPairs)
        meanInfo = -Inf;
        return;
    end

    mu = model.mu(:);
    sigma = model.sigma(:);
    nPairs = size(allowedPairs, 1);
    infos = zeros(nPairs, 1);

    for k = 1:nPairs
        i = allowedPairs(k, 1);
        j = allowedPairs(k, 2);

        diff = mu(i) - mu(j);
        p = 1 / (1 + exp(-diff));
        var_pair = sigma(i)^2 + sigma(j)^2;
        infos(k) = p * (1 - p) * var_pair;
    end

    topK = max(1, min(topK, nPairs));
    infos = sort(infos, 'descend');
    meanInfo = mean(infos(1:topK));
end

function val = getHyperField(hyper, fieldName, defaultVal)
    if isfield(hyper, fieldName) && ~isempty(hyper.(fieldName))
        val = hyper.(fieldName);
    else
        val = defaultVal;
    end
end
