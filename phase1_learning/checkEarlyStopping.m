function stopNow = checkEarlyStopping(model, allowedPairs)
% checkEarlyStopping (FINAL VERSION)
% -----------------------------------------------------------
% Returns true if Phase 1 should stop early based on model confidence.
%
% Uses:
%   - Maximum sigma in each category
%   - Maximum pairwise uncertainty in each category
%   - Confidence on remaining pairs (|p_ij - 0.5|)
%
% Stopping rule:
%   stop when EITHER:
%       (max(sigma) < sigmaThreshold AND max(uncertainty) < Uthreshold)
%       OR remaining pairs are mostly confident.
% -----------------------------------------------------------

    categories = fieldnames(model);

    stopBySigmaU = true;
    stopByPairs = (nargin >= 2) && ~isempty(allowedPairs);

    for c = 1:numel(categories)
        cat = categories{c};
        hyperCat = model.(cat).hyper;

        sigmaThreshold = getHyperField(hyperCat, 'stopSigmaThreshold', 0.25);
        Uthreshold     = getHyperField(hyperCat, 'stopUthreshold', 0.15);
        pMargin        = getHyperField(hyperCat, 'stopMargin', 0.15);
        passFrac       = getHyperField(hyperCat, 'stopPassFrac', 0.85);
        minPairsForFrac = getHyperField(hyperCat, 'stopMinPairsForFrac', 6);
        maxPairsToCheck = getHyperField(hyperCat, 'stopMaxPairsToCheck', 30);

        % 1) sigma check
        smax = max(model.(cat).sigma);
        if smax > sigmaThreshold
            stopBySigmaU = false;
        end

        % 2) uncertainty matrix check
        Umat = computeUncertaintyMatrix(model.(cat));
        Umax = max(Umat(:));
        if Umax > Uthreshold
            stopBySigmaU = false;
        end

        % 3) remaining-pair confidence check
        if stopByPairs
            if ~isfield(allowedPairs, cat)
                stopByPairs = false;
                continue;
            end
            if isempty(allowedPairs.(cat))
                continue;
            end

            pairs = allowedPairs.(cat);
            nPairs = size(pairs, 1);
            if nPairs > maxPairsToCheck
                idx = randperm(nPairs, maxPairsToCheck);
                pairs = pairs(idx, :);
                nPairs = size(pairs, 1);
            end

            mu = model.(cat).mu(:);
            diffs = mu(pairs(:,1)) - mu(pairs(:,2));
            p = 1 ./ (1 + exp(-diffs));
            margins = abs(p - 0.5);

            if nPairs < minPairsForFrac
                pass = all(margins >= pMargin);
            else
                pass = mean(margins >= pMargin) >= passFrac;
            end

            if ~pass
                stopByPairs = false;
            end
        end
    end

    stopNow = stopBySigmaU || stopByPairs;
end

function val = getHyperField(hyper, fieldName, defaultVal)
    if isfield(hyper, fieldName) && ~isempty(hyper.(fieldName))
        val = hyper.(fieldName);
    else
        val = defaultVal;
    end
end
